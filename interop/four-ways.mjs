// Plays the scenarios four ways, and compares the outcomes with those of Node with Node.
//
//     PHARO_SERVER=127.0.0.1:8080 node four-ways.mjs [part of a name]
//     PHARO_SERVER=127.0.0.1:8080 node four-ways.mjs --write scenarios.json
//
// `CwScenarioServer startOn: 8080` is the server of Pharo. `--write` keeps the scenarios and the
// outcomes of Node with Node in a file, from which `CwScenarios` is generated.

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

// The outcome that the others must reach. A client of Node may keep more than it should.
function expectedFrom(outcome, { keptByNode }) {
  if (!keptByNode) return outcome;
  const empty = tables => tables.map(() => [1, 1]);
  return { ...outcome, tables: { client: empty(outcome.tables.client), server: empty(outcome.tables.server) } };
}

const keepsNothing = ({ tables }) => Object.values(tables ?? {}).flat(2).every(each => each === 1);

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
  const outcomes = Object.fromEntries(Object.entries(truth).map(([name, each]) => [name, expectedFrom(each, scenario)]));
  recorded.push(JSON.stringify({ scenario, outcomes }));
  for (const [name, outcome] of Object.entries(truth)) {
    count++;
    if (outcome.failure || !(scenario.keptByNode || keepsNothing(outcome))) {
      wrong++;
      console.log(`Node calls Node: ${name}\n  got      ${JSON.stringify(outcome)}`);
    }
    for (const [pair, played] of Object.entries(others)) {
      check(pair, name, played[name], pair === "Node calls Pharo" ? outcome : outcomes[name]);
    }
  }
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
