// Prints the texts of the table SERIALIZE_TEST_CASES of the JavaScript library, as a JSON array.
// The Pharo tests keep them in `CwReferenceVectors class>>#texts`, which this output generates.
//
//     node vectors.mjs > vectors.json

import { readFileSync } from "node:fs";
import { fetchReference } from "./reference.mjs";

const source = readFileSync(fetchReference() + "__tests__/index.test.ts", "utf8");
const table = source.match(/let SERIALIZE_TEST_CASES: Record<string, unknown> = (\{\n.*?\n\});/s);
if (!table) throw new Error("The table SERIALIZE_TEST_CASES was not found.");

// The table is an expression of JavaScript, except for the types that TypeScript adds.
const cases = new Function("return " + table[1].replaceAll("<unknown, unknown>", ""))();
console.log(JSON.stringify(Object.keys(cases), null, 1));
