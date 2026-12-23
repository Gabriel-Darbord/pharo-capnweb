// Compares the list in `coverage-list.mjs` with the tests of the JavaScript library, as its test
// runner names them, and with the scenarios and the Pharo tests that it refers to.
//
//     node coverage.mjs            say what is wrong, also in `docs/coverage.md`
//     node coverage.mjs --write    write `docs/coverage.md`

import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { files } from "./coverage-list.mjs";
import { COMMIT, fetchReference } from "./reference.mjs";
import { scenarios } from "./scenarios.mjs";

const PAGE = join(import.meta.dirname, "../docs/coverage.md");
const TESTS = join(import.meta.dirname, "../src/CapnWeb-Tests");
const wrong = [];

function namesInReference() {
  const folder = mkdtempSync(join(tmpdir(), "capnweb-"));
  try {
    const output = join(folder, "tests.json");
    // Nothing runs, so no server is needed. The configuration wants an address all the same.
    execFileSync(process.execPath, ["node_modules/vitest/vitest.mjs", "list", "-t", ".", `--json=${output}`],
      { cwd: import.meta.dirname, env: { ...process.env, PHARO_SERVER: "127.0.0.1:9" }, stdio: ["ignore", "ignore", "inherit"] });
    return JSON.parse(readFileSync(output, "utf8")).map(test => `${basename(test.file)}: ${test.name}`);
  } finally {
    rmSync(folder, { recursive: true });
  }
}

// The groups of the list, each with its file. Two groups of the reference have the same name.
const groups = Object.entries(files).flatMap(([file, inFile]) =>
  Object.entries(inFile).map(([group, tests]) => ({ file, group, tests })));

function checkNames() {
  const sort = names => names.toSorted();
  const theirs = sort(namesInReference());
  const ours = sort(groups.flatMap(({ file, group, tests }) =>
    tests.map(test => `${file}: ${group && group.replace(/ \(\d\)$/, "") + " > "}${test.name}`)));
  const without = (names, others) => {
    const left = [...others];
    return names.filter(name => left.includes(name) ? (left.splice(left.indexOf(name), 1), false) : true);
  };
  wrong.push(...without(theirs, ours).map(name => `Not in the list: ${name}`));
  wrong.push(...without(ours, theirs).map(name => `Not in the reference: ${name}`));
}

const isPharoTest = cover => cover.includes(">>");

function checkCovers() {
  const known = new Set(scenarios.map(scenario => scenario.name));
  for (const cover of new Set(groups.flatMap(({ tests }) => tests.flatMap(test => test.covers ?? [])))) {
    if (isPharoTest(cover)) {
      const [className, selector] = cover.split(">>");
      const file = join(TESTS, `${className}.class.st`);
      if (!existsSync(file) || !readFileSync(file, "utf8").includes(`\n${className} >> ${selector} [`)) wrong.push(`No such Pharo test: ${cover}`);
    } else if (!known.has(cover)) wrong.push(`No such scenario: ${cover}`);
  }
}

function page() {
  const all = groups.flatMap(({ tests }) => tests);
  const covered = all.filter(test => test.covers);
  const fourWays = covered.filter(test => test.covers.some(cover => !isPharoTest(cover)));
  const link = `https://github.com/cloudflare/capnweb/blob/${COMMIT}/__tests__`;
  const show = cover => isPharoTest(cover) ? `\`${cover}\`` : cover;
  const escape = text => text.replaceAll("|", "\\|").replace(/<(?!=)/g, "&lt;");
  return `# What the tests of the reference cover here

\`interop/coverage.mjs --write\` writes this page from \`interop/coverage-list.mjs\`, and CI checks that it is up to date.

These are all the tests of [index.test.ts](${link}/index.test.ts), [limits.test.ts](${link}/limits.test.ts) and [flow-control.test.ts](${link}/flow-control.test.ts) of the JavaScript library, at the commit that this library is checked against. Of ${all.length} tests, ${covered.length} are covered and ${all.length - covered.length} are left out with a reason.

- **${fourWays.length} tests have a scenario.** A name in plain words is a scenario of [scenarios.mjs](../interop/scenarios.mjs). It runs with Node and Node, Node and Pharo, Pharo and Node, and Pharo and Pharo, and the outcomes must be the same.
- **${covered.length - fourWays.length} tests have only a test in Pharo.** They look at what a program on the other side cannot see, such as how the window of a stream grows, which messages a promise saves, or what happens inside while a session ends. Or the pinned npm package behaves differently from the commit.
- The groups "HTTP requests" and "WebSockets" also run unchanged against a server of Pharo.
${groups.map(({ file, group, tests }) => `
## ${group ? `${group.replace(/ \(\d\)$/, "")}` : "Outside of the groups"}${file === "index.test.ts" ? "" : ` (${file})`}

| Test of the reference | Here |
| --- | --- |
${tests.map(test => `| ${escape(test.name)} | ${test.covers ? test.covers.map(show).join("<br>") : `**Left out.** ${escape(test.reason)}`} |`).join("\n")}
`).join("")}`;
}

fetchReference();
checkNames();
checkCovers();
const text = page();
if (process.argv.includes("--write")) writeFileSync(PAGE, text);
else if (!existsSync(PAGE) || readFileSync(PAGE, "utf8") !== text) wrong.push("docs/coverage.md is not up to date: node coverage.mjs --write");
console.log(wrong.join("\n") || text.match(/^Of|Of \d+ tests.*$/m)[0]);
process.exit(wrong.length ? 1 : 0);
