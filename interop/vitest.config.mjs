// Runs the unchanged tests of the JavaScript library that need a server, against a server of Pharo.
//
//     PHARO_SERVER=127.0.0.1:8080 npm run reference-tests

import { defineConfig } from "vitest/config";

export default defineConfig({
  esbuild: { target: "es2022" },
  test: {
    root: import.meta.dirname,
    globalSetup: ["pharo-address.mjs"],
    include: ["index", "limits", "flow-control"].map(name => `.reference/__tests__/${name}.test.ts`),
    exclude: [],
    testNamePattern: /^(HTTP requests|WebSockets) /,
  },
});
