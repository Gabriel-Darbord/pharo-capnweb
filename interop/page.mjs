// Runs the script of the page of `CwExample` without a browser, and checks what the page would show.
// The library comes from the pinned npm package, not from the address in the page.
//
//     PHARO_EXAMPLE=127.0.0.1:8081 node page.mjs
//
// `CwExample startOn: 8081` serves the page. The README shows the same one, and this is checked too.

import { readFileSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";

const host = process.env.PHARO_EXAMPLE;
if (!host) throw new Error("Say where the example of Pharo listens: PHARO_EXAMPLE=127.0.0.1:8081");
const origin = `http://${host}`;
const { version } = JSON.parse(readFileSync(new URL("node_modules/capnweb/package.json", import.meta.url), "utf8"));
const cdn = `https://cdn.jsdelivr.net/npm/capnweb@${version}/dist/index.js`;

// Pharo may end its lines with a carriage return.
const page = (await (await fetch(`${origin}/page`)).text()).replaceAll(/\r\n?/g, "\n");
const script = page.match(/<script type="module">\n(.*?)<\/script>/s)[1];
if (!script.includes(cdn)) throw new Error(`The page does not load ${cdn}`);
const readme = readFileSync(new URL("../README.md", import.meta.url), "utf8");
if (!readme.includes(script)) throw new Error("The README shows another script than the page of CwExample.");

// What the script needs of a browser.
const shown = {};
const plainFetch = globalThis.fetch;
let requests = 0;
globalThis.document = { getElementById: id => ({ set textContent(text) { shown[id] = text; } }) };
globalThis.location = { host };
globalThis.fetch = (url, options) => {
  requests++;
  return plainFetch(new URL(url, origin), { ...options, headers: { ...options?.headers, Origin: origin } });
};

await import("data:text/javascript," + encodeURIComponent(script.replace(cdn, import.meta.resolve("capnweb"))));

const expected = { name: "Ada", friends: "knows Alan and Grace", count: "Pharo counts: 10" };
if (!isDeepStrictEqual(shown, expected) || requests !== 1) {
  throw new Error(`The page shows ${JSON.stringify(shown)} after ${requests} requests, not ${JSON.stringify(expected)} after one.`);
}
console.log(`The page shows ${Object.values(shown).join(", ")}, with one HTTP request and one WebSocket.`);
process.exit(0);
