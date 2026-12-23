// A server of Node for the scenarios. `CwScenarioServer` is the same in Pharo.
//
//     node server.mjs 8081
//
//     /api    a new ScenarioTarget for each session, over HTTP and over WebSocket
//     /strict the same, over WebSocket only, with low limits and with an `onSendError`
//     /stats  how many POST requests /api got, and the tables of its open WebSocket sessions
//     /drop   ends every WebSocket without a word, as when a cable is pulled out

import http from "node:http";
import { fileURLToPath } from "node:url";
import { nodeHttpBatchRpcResponse, RpcSession, WebSocketTransport } from "capnweb";
import { WebSocketServer } from "ws";
import { ScenarioTarget } from "./target.mjs";

// The options of `/strict`. `CwScenarioServer>>strictOptions` is the same in Pharo.
const strict = {
  limits: { maxBigIntDigits: 4, maxDepth: 8, maxMessageSize: 300 },
  onSendError(error) {
    if (error.message === "as it is") return error;
    if (error.message === "to replace") return Object.assign(new TypeError("replaced"), { code: "E_REPLACED", stack: undefined });
    delete error.secret;
  },
};

export async function startServer(port = 0) {
  const open = new Map();
  let requests = 0;

  const server = http.createServer((request, response) => {
    if (request.url === "/api") {
      if (request.method === "POST") requests++;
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

  new WebSocketServer({ server }).on("connection", (socket, { url }) => {
    open.set(socket, new RpcSession(new WebSocketTransport(socket), new ScenarioTarget(), url === "/strict" ? strict : {}));
    socket.on("close", () => open.delete(socket));
  });

  await new Promise(resolve => server.listen(port, "127.0.0.1", resolve));
  return { address: `127.0.0.1:${server.address().port}`, stop: () => (server.close(), server.closeAllConnections()) };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log((await startServer(Number(process.argv[2] ?? 8081))).address);
}
