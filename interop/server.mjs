// A server of Node for the scenarios. `CwScenarioServer` is the same in Pharo.
//
//     node server.mjs 8081
//
//     /api    a new ScenarioTarget for each session, over HTTP and over WebSocket
//     /stats  how many requests /api got, and the tables of its open WebSocket sessions
//     /drop   ends every WebSocket without a word, as when a cable is pulled out

import http from "node:http";
import { fileURLToPath } from "node:url";
import { nodeHttpBatchRpcResponse, RpcSession, WebSocketTransport } from "capnweb";
import { WebSocketServer } from "ws";
import { ScenarioTarget } from "./target.mjs";

export async function startServer(port = 0) {
  const open = new Map();
  let requests = 0;

  const server = http.createServer((request, response) => {
    if (request.url === "/api") {
      requests++;
      nodeHttpBatchRpcResponse(request, response, new ScenarioTarget());
    } else if (request.url === "/stats") {
      const sessions = [...open.values()].map(each => each.getStats()).map(each => [each.imports, each.exports]);
      response.setHeader("Content-Type", "application/json");
      response.end(JSON.stringify({ requests, sessions }));
    } else if (request.url === "/drop") {
      for (const socket of open.keys()) socket.terminate();
      response.end();
    } else {
      response.writeHead(404).end();
    }
  });

  new WebSocketServer({ server, path: "/api" }).on("connection", socket => {
    open.set(socket, new RpcSession(new WebSocketTransport(socket), new ScenarioTarget()));
    socket.on("close", () => open.delete(socket));
  });

  await new Promise(resolve => server.listen(port, "127.0.0.1", resolve));
  return { address: `127.0.0.1:${server.address().port}`, stop: () => (server.close(), server.closeAllConnections()) };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log((await startServer(Number(process.argv[2] ?? 8081))).address);
}
