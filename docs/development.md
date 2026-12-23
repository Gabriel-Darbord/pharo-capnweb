# Development

## The Pharo tests

```smalltalk
Metacello new
	baseline: 'CapnWeb';
	repository: 'tonel:///path/to/pharo-capnweb/src';
	load: 'all'.
```

The tests are in the package `CapnWeb-Tests`. They need no Node and no network beyond this machine. The group `default` of the baseline loads only the library, `tests` adds the tests, and `all` is everything.

## The checks against the JavaScript library

The folder `interop/` holds all the JavaScript, and is not needed to use the library. It takes the npm package `capnweb` at a fixed version, and fetches the tests of the reference at a fixed commit. Nothing of the reference is copied into this repository, except the lines of one table, see below.

Start the two servers in an image with the tests:

```smalltalk
CwScenarioServer startOn: 8080.
CwExample startOn: 8081.
```

Then, with a current version of Node:

```sh
cd interop
npm ci
export PHARO_SERVER=127.0.0.1:8080 PHARO_EXAMPLE=127.0.0.1:8081
npm run check
```

`./with-pharo.sh path/to/pharo path/to/Pharo.image` does the same with an image that it starts and stops itself. This is what the CI does.

The check runs:

- **`vectors.mjs --check`**. The table `SERIALIZE_TEST_CASES` of the reference has one line for each form of a value. The script reads the table from the source, and compares it with `CwReferenceVectors`. A Pharo test reads and writes each line, and must get the same text. No line is left out.
- **`vitest run`**. The tests of the reference that need a real server run unchanged, against a server of Pharo.
- **`four-ways.mjs`**. The scenarios of `scenarios.mjs` run with Node and Node, Node and Pharo, Pharo and Node, and Pharo and Pharo. The values, the errors, the number of HTTP requests, and what is left in the tables at the end must be the same. At the end of a session, each table holds only the main object. A batch is watched on both sides: the client must have given everything back, and the server must hold exactly what the batch named. When the batch is over, the library of Pharo has emptied its tables, and the reference has not. After one scenario the reference keeps an object by a mistake: `scenarios.mjs` says exactly which one, and Pharo must not keep it.
- **`coverage.mjs`**. [Every test of the reference](coverage.md) has a scenario, or a Pharo test and a reason why no scenario can show it, or a reason why it is left out.
- **`long-messages.mjs`**. Messages of up to ten megabytes go in both directions of one WebSocket at the same time. A socket that stops half way shows only with another program at the other end.
- **`page.mjs`**. The script of the page in the README runs, with Node in place of a browser.

## Add a scenario

1. Write it in `interop/scenarios.mjs`. The steps are explained there. A new step needs a method in `client.mjs` and one in `CwScenarioPlayer`. A new method of the server goes into `target.mjs` and `CwScenarioTarget`.
2. Write the outcomes of Node with Node to a file: `node four-ways.mjs --write scenarios.json`.
3. Generate `CwScenarios` from it, so that the Pharo tests know them without Node: `CwScenarios generateFrom: 'scenarios.json' asFileReference`.
4. If it covers a test of the reference, name it there in `coverage-list.mjs`, and run `node coverage.mjs --write`.

## Hostile peers

`CwAttack` is a list of attacks, with the answer that each must get: names of inherited methods, paths into variables, numbers that do not exist, wrong counts, keys with the same hash, deep nesting, endless streams. After each one, another session must still work. `CwRandomTest` sends random messages, valid ones and damaged ones, and checks that no session, process or object is left.

## Move to a newer version of the reference

1. Change the version of `capnweb` in `interop/package.json`, and the commit in `interop/reference.mjs`.
2. Run `node vectors.mjs > vectors.json`, and `CwReferenceVectors generateFrom: 'vectors.json' asFileReference`.
3. Run the checks. `coverage.mjs` names the tests that are new.
4. Change the address in `CwExample class >> page`, in the README, and in the documentation.

## CI

GitHub Actions runs the Pharo tests on Linux, and then the checks against the JavaScript library with the same image. Pharo 13 and 14 are in `ci.yml`, and a pull request needs them. Pharo 15 is still in development and can break by itself, so it is in `optional.yml`: look at its job, because a failure there blocks nothing. A change that touches only documentation skips the tests, except for the pages that they read.
