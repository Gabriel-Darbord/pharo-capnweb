// Fetches the sources and the tests of the JavaScript library, at the commit that this
// repository is checked against, into the folder `.reference`. Nothing of it is copied into this
// repository. It is under the MIT license, see `.reference/LICENSE.txt`.
//
//     node reference.mjs

import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";

export const COMMIT = "cf9c192b36bb9a09ce7bb7adb8919c74582c798c";
export const FOLDER = fileURLToPath(new URL(".reference/", import.meta.url));

export function fetchReference() {
  const git = (...args) => execFileSync("git", ["-C", FOLDER, ...args], { encoding: "utf8" }).trim();
  if (!existsSync(FOLDER + ".git")) {
    mkdirSync(FOLDER, { recursive: true });
    git("init", "--quiet");
    git("remote", "add", "origin", "https://github.com/cloudflare/capnweb");
  }
  try {
    git("cat-file", "-e", COMMIT);
  } catch {
    git("fetch", "--quiet", "--depth", "1", "origin", COMMIT);
  }
  // The name of a commit is the hash of its content, so this is all the checking it needs.
  git("checkout", "--quiet", "--force", COMMIT);
  return FOLDER;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log(fetchReference());
}
