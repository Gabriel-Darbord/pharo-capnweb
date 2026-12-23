// Plays the scenarios four ways, and compares the outcomes with those of Node with Node.
//
//     PHARO_SERVER=127.0.0.1:8080 node four-ways.mjs [part of a name]
//     PHARO_SERVER=127.0.0.1:8080 node four-ways.mjs --write scenarios.json
//
// `CwScenarioServer startOn: 8080` is the server of Pharo. `--write` keeps the scenarios and the
// outcomes of Node with Node in a file, from which `CwScenarios` is generated. The tables in it are
// those that Pharo with Pharo must have.

import { writeFileSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";
import { play } from "./client.mjs";
import { scenarios } from "./scenarios.mjs";
import { startServer } from "./server.mjs";

const pharo = process.env.PHARO_SERVER;
if (!pharo) throw new Error("Say where the server of Pharo listens: PHARO_SERVER=127.0.0.1:8080");

const [argument, file] = process.argv.slice(2);
const isWriting = argument === "--write";
const chosen = isWriting || !argument ? scenarios : scenarios.filter(each => each.name.includes(argument));

async function playInPharo(address, scenario) {
  const response = await fetch(`http://${pharo}/run`, { method: "POST", body: JSON.stringify({ address, scenarios: [scenario] }) });
  if (!response.ok) throw new Error(`Pharo answered ${response.status}: ${await response.text()}`);
  return response.json();
}

// The tables that Node with Node must have left. A table with [1, 1] holds only the main objects.
//
// - The scenario ended the session: nobody asks what the dead one counts. The server may have others.
// - A batch: the client gave everything back. The server never hears of it, so it holds what the batch
//   named, and `client.mjs` checks that it is no more than that. Nothing in the reference ends that
//   session, so it holds the same for as long as it lives.
// - `keptByNode` names the exact tables after a known mistake of the reference.
function tablesOfNode({ tables }, { ends, keptByNode }) {
  if (ends) return { server: tables.server.map(() => [1, 1]) };
  if (tables.ended) return { client: [[1, 1]], server: tables.server, ended: tables.server };
  if (keptByNode) return keptByNode;
  const sessions = Math.max(1, tables.client.length);
  return { client: Array(sessions).fill([1, 1]), server: Array(sessions).fill([1, 1]) };
}

// The outcome that a pair must reach. The library of Pharo does not make the mistake, and empties both
// sides of a batch when it is over.
function expectedFrom(outcome, { keptByNode }, client, server) {
  const tables = { ...outcome.tables };
  if (tables.ended && client === "Pharo") tables.client = [[0, 0]];
  if (tables.ended && server === "Pharo") tables.ended = [[0, 0]];
  if (keptByNode && client === "Pharo") Object.assign(tables, { client: [[1, 1]], server: [[1, 1]] });
  return { ...outcome, tables };
}

// Two mistakes of the reference with values that cannot be sent: it throws a second time while it
// cleans up, where nobody can catch it.
const knownMistakes = ["Maximum call stack size exceeded", "Not all rpcTargets were accounted for in disposeImpl()?"];
process.on("unhandledRejection", error => {
  if (!knownMistakes.includes(error?.message)) throw error;
});

const node = await startServer();
const recorded = [];
let count = 0;
let wrong = 0;

function check(pair, name, outcome, expected) {
  count++;
  if (isDeepStrictEqual(outcome, expected)) return;
  wrong++;
  console.log(`${pair}: ${name}\n  expected ${JSON.stringify(expected)}\n  got      ${JSON.stringify(outcome)}`);
}

for (const scenario of chosen) {
  const truth = await play(node.address, [scenario]);
  const others = {
    "Node calls Pharo": await play(pharo, [scenario]),
    "Pharo calls Node": await playInPharo(node.address, scenario),
    "Pharo calls Pharo": await playInPharo(pharo, scenario),
  };
  const outcomes = {};
  for (const [name, outcome] of Object.entries(truth)) {
    check("Node calls Node", name, outcome, outcome.failure ? "no failure" : { ...outcome, tables: tablesOfNode(outcome, scenario) });
    for (const [pair, played] of Object.entries(others)) {
      const [client, server] = pair.split(" calls ");
      check(pair, name, played[name], expectedFrom(outcome, scenario, client, server));
    }
    outcomes[name] = expectedFrom(outcome, scenario, "Pharo", "Pharo");
  }
  recorded.push(JSON.stringify({ scenario, outcomes }));
}
node.stop();

if (isWriting) {
  writeFileSync(file, JSON.stringify(recorded, null, 1) + "\n");
} else if (!argument && !isDeepStrictEqual(await (await fetch(`http://${pharo}/scenarios`)).json(), recorded)) {
  wrong++;
  console.log("CwScenarios is not up to date. Write the scenarios to a file, and generate it from there.");
}
console.log(`${count - wrong} of ${count} outcomes are right, for ${chosen.length} scenarios.`);
process.exit(wrong ? 1 : 0);
