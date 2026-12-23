// Prints the texts of the table SERIALIZE_TEST_CASES of the JavaScript library, as a JSON array.
// The Pharo tests keep them in `CwReferenceVectors class>>#texts`, which this output generates.
//
//     node vectors.mjs > vectors.json
//     PHARO_SERVER=127.0.0.1:8080 node vectors.mjs --check

import { readFileSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";
import { fetchReference } from "./reference.mjs";

const source = readFileSync(fetchReference() + "__tests__/index.test.ts", "utf8");
const table = source.match(/let SERIALIZE_TEST_CASES: Record<string, unknown> = (\{\n.*?\n\});/s);
if (!table) throw new Error("The table SERIALIZE_TEST_CASES was not found.");

// The table is an expression of JavaScript, except for the types that TypeScript adds.
const cases = new Function("return " + table[1].replaceAll("<unknown, unknown>", ""))();
const texts = Object.keys(cases);

if (process.argv[2] === "--check") {
  const known = await (await fetch(`http://${process.env.PHARO_SERVER}/vectors`)).json();
  if (!isDeepStrictEqual(known, texts)) throw new Error("CwReferenceVectors is not up to date.");
  console.log(`CwReferenceVectors has the ${texts.length} lines of the table.`);
} else {
  console.log(JSON.stringify(texts, null, 1));
}
