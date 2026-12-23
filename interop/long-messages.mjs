// Sends long messages in both directions at the same time over one WebSocket.
// A socket that stops half way through a message shows only here: the tests in Pharo talk to themselves.
import assert from "node:assert/strict";
import { newWebSocketRpcSession } from "capnweb";

const address = process.env.PHARO_SERVER;
if (!address) throw new Error("Say where the server of Pharo listens: PHARO_SERVER=127.0.0.1:8080");

const sizes = [100, 200_000, 3_000_000, 1_000_000, 10_000_000, 5000];
const api = newWebSocketRpcSession(`ws://${address}/api`);
const timer = setTimeout(() => {
  console.error("The long messages did not arrive within a minute.");
  process.exit(1);
}, 60_000);

const answers = await Promise.all(sizes.map(async (size, index) => {
  const bytes = new Uint8Array(size).fill(index + 1);
  return { bytes, answer: await api.echo(bytes) };
}));
for (const { bytes, answer } of answers) assert.ok(Buffer.from(bytes).equals(Buffer.from(answer)));
clearTimeout(timer);
api[Symbol.dispose]();
console.log(`${sizes.length} long messages came back, up to ${Math.max(...sizes)} bytes.`);
