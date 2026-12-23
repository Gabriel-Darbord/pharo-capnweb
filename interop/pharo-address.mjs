// Takes the place of `__tests__/test-server.ts` of the JavaScript library, which starts a server of
// Node. Here the server is one of Pharo, and it runs already.

import { fetchReference } from "./reference.mjs";

export function setup(project) {
  const address = process.env.PHARO_SERVER;
  if (!address) throw new Error("Say where the server of Pharo listens: PHARO_SERVER=127.0.0.1:8080");
  fetchReference();
  project.provide("testServerHost", address);
}
