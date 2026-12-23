// Plays the scenarios as a client of Node, and writes down what it sees. `CwScenarioPlayer` does the
// same in Pharo. The steps are explained in `scenarios.mjs`.

import { deserialize, newHttpBatchRpcSession, RpcPromise, RpcSession, RpcStub, serialize, WebSocketTransport } from "capnweb";
import { Counter } from "./target.mjs";

const PATIENCE = 1000;
const HIDDEN = "$remove$";
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

async function until(condition) {
  const end = Date.now() + PATIENCE;
  while (!(await condition()) && Date.now() < end) await sleep(3);
}

const withLimit = promise => Promise.race([
  promise,
  sleep(3 * PATIENCE).then(() => { throw new Error("The scenario did not end"); }),
]);

const isStub = value => value instanceof RpcStub || (typeof value === "function" && !!value[Symbol.dispose]);

// A form of a value that can be compared, made of plain JSON.
async function describe(value) {
  if (value === null || ["string", "boolean"].includes(typeof value)) return value;
  if (isStub(value)) return ["stub"];
  if (value instanceof Array) return [await Promise.all(value.map(describe))];
  if (value instanceof Set) return ["set", await Promise.all([...value].map(describe))];
  if (value instanceof Map) return ["map", await Promise.all([...value].map(entry => Promise.all(entry.map(describe))))];
  if (value instanceof ReadableStream) return ["readable"];
  if (value instanceof Blob) return ["blob", value.type, Buffer.from(await value.arrayBuffer()).toString("base64")];
  if (value instanceof Request) return ["request", value.url, value.method, [...value.headers], await value.text()];
  if (value instanceof Response) return ["response", value.status, value.statusText, [...value.headers], await value.text()];
  if (value instanceof Error) return describeError(value);
  if (value && Object.getPrototypeOf(value) === Object.prototype) {
    const entries = Object.entries(value).map(async ([key, each]) => [key, await describe(each)]);
    return Object.fromEntries(await Promise.all(entries));
  }
  return JSON.parse(serialize(value));
}

async function describeError(error) {
  const properties = Object.fromEntries(Object.getOwnPropertyNames(error)
    .filter(key => !["name", "message", "stack"].includes(key)).map(key => [key, error[key]]));
  return ["error", error.name, error.message, await describe(properties)];
}

// A stub answers names such as `toString` itself, so that they never reach the server. The path of a
// scenario marks them, and this transport takes the mark away, as the tests of the reference do.
class PlainNames extends WebSocketTransport {
  send(message) { return super.send(message.replaceAll(HIDDEN, "")); }
}

const keyOf = name => (/^\d+$/.test(name) ? Number(name) : name in RpcPromise.prototype ? HIDDEN + name : name);

class Player {
  constructor(address, over) {
    this.address = address;
    this.over = over;
    this.variables = new Map();
    this.values = new Map();
    this.logs = new Map();
    this.records = [];
    this.sessions = [];
  }

  open(name) {
    if (this.over === "batch") {
      this.variables.set(name, newHttpBatchRpcSession(`http://${this.address}/api`));
      return;
    }
    const session = new RpcSession(new PlainNames(new WebSocket(`ws://${this.address}/api`)));
    this.sessions.push(session);
    this.variables.set(name, session.getRemoteMain());
  }

  log(name) {
    if (!this.logs.has(name)) this.logs.set(name, []);
    return this.logs.get(name);
  }

  // What a path such as `user.friends.0` leads to.
  at(path) {
    const [name, ...rest] = path.split(".");
    if (!this.variables.has(name)) throw new Error(`There is no variable ${name}`);
    return rest.reduce((value, key) => value[keyOf(key)], this.variables.get(name));
  }

  build(form) {
    if (form instanceof Array) return form.map(each => this.build(each));
    if (form === null || typeof form !== "object") return form;
    const [key] = Object.keys(form);
    if (!key?.startsWith("$")) {
      return Object.fromEntries(Object.entries(form).map(([name, each]) => [name, this.build(each)]));
    }
    return this[key](form[key], form);
  }

  $(path) { return this.at(path); }
  $dup(path) { return this.at(path).dup(); }
  $wire(expression) { return deserialize(JSON.stringify(expression)); }
  $set(elements) { return new Set(elements.map(each => this.build(each))); }
  $map(entries) { return new Map(entries.map(entry => entry.map(each => this.build(each)))); }
  $blob(text, { type }) { return new Blob([text], { type }); }
  $bigBlob(size) { return new Blob([new Uint8Array(size).map((_, index) => index)], { type: "application/octet-stream" }); }
  $call([path, ...forms]) { return this.at(path)(...forms.map(each => this.build(each))); }
  $counter(count, { log }) { return new Counter(count, () => this.log(log ?? "counter").push("released")); }
  $increment() { return number => number + 1; }
  $throw(message) { return () => { throw new TypeError(message); }; }
  $forward(path) { return value => this.at(path)(value); }

  $log(name, { answer }) {
    return value => {
      this.log(name).push(value);
      return this.build(answer);
    };
  }

  $mapped([path, name, form]) {
    return this.at(path).map(element => {
      this.variables.set(name, element);
      return this.build(form);
    });
  }

  $readable(chunks, { error }) {
    const left = this.build(chunks);
    return new ReadableStream({
      pull: controller => {
        if (left.length) controller.enqueue(left.shift());
        else if (error) controller.error(new Error(error));
        else controller.close();
      },
    }, { highWaterMark: 0 });
  }

  $writable(name, { failAt }) {
    const log = this.log(name);
    return new WritableStream({
      write(chunk) {
        if (chunk === failAt) throw new Error("Write failed");
        log.push(chunk);
      },
      close() { log.push("closed"); },
      abort(reason) { log.push(`aborted: ${reason.message}`); },
    });
  }

  $request(url, { method, headers, body }) { return new Request(url, { method, headers, body }); }
  $response(status, { statusText, headers, body }) { return new Response(body ?? null, { status, statusText, headers }); }

  async outcomeOf(promise) {
    try {
      return { value: await promise };
    } catch (error) {
      return { error };
    }
  }

  async record({ value, error }) {
    this.records.push(error ? await describeError(error) : await describe(value));
  }

  // The steps

  connect(name) { this.open(name); }
  set(name, form) { this.variables.set(name, this.build(form)); }

  call(name, path, ...forms) {
    try {
      this.variables.set(name, this.$call([path, ...forms]));
    } catch (error) {
      // The library refuses some arguments at once, others later.
      this.variables.set(name, new RpcPromise(Promise.reject(error)));
    }
  }

  defer(name, form, milliseconds) {
    this.variables.set(name, new RpcPromise(sleep(milliseconds).then(() => this.build(form))));
  }

  pause(milliseconds) { return sleep(milliseconds); }
  dup(name, path) { this.variables.set(name, this.at(path).dup()); }
  onBroken(path, name) { this.at(path).onRpcBroken(error => this.log(name).push(error.message)); }

  async wait(...names) {
    // Ask for all of them before anything else happens: a batch goes out only once.
    const outcomes = await Promise.all(names.map(name => this.outcomeOf(this.at(name))));
    for (const [index, outcome] of outcomes.entries()) {
      this.values.set(names[index], outcome.value);
      await this.record(outcome);
    }
  }

  async value(name, path) {
    const value = await this.at(path);
    this.values.set(path, value);
    this.variables.set(name, value);
  }

  async read(path) { this.records.push(await this.chunksOf(path)); }
  async end(path) { this.records.push((await this.chunksOf(path)).at(-1)); }

  async chunksOf(path) {
    const chunks = [];
    try {
      for await (const chunk of this.at(path)) chunks.push(await describe(chunk));
    } catch (error) {
      chunks.push(await describeError(error));
    }
    return chunks;
  }

  async next(name, path) {
    const reader = this.at(path).getReader();
    const { value } = await reader.read();
    reader.releaseLock();
    this.variables.set(name, value);
  }

  release(...names) {
    for (const name of names) {
      const value = this.values.get(name);
      if (value && typeof value === "object" && !isStub(value)) value[Symbol.dispose]?.();
      else if (isStub(value)) value[Symbol.dispose]();
      this.at(name)[Symbol.dispose]();
    }
  }

  async heard(name, size) {
    await until(() => this.log(name).length >= size);
    this.records.push(await Promise.all(this.log(name).map(describe)));
  }

  async drop() {
    await fetch(`http://${this.address}/drop`);
  }

  async stats() {
    return (await fetch(`http://${this.address}/stats`)).json();
  }

  async play(scenario) {
    const before = (await this.stats()).requests;
    this.open("api");
    for (const [step, ...forms] of scenario.steps) {
      const done = this[step](...forms);
      // Without a promise there is no turn of the event loop, in which a batch would go out.
      if (done) await done;
    }
    const tables = async () => ({
      client: this.sessions.map(each => each.getStats()).map(each => [each.imports, each.exports]),
      server: (await this.stats()).sessions,
    });
    const isEmpty = ({ client, server }) =>
      client.length === server.length && [...client, ...server].flat().every(each => each === 1);
    if (scenario.ends) await sleep(30);
    else await until(async () => isEmpty(await tables()));
    const outcome = { records: this.records, requests: (await this.stats()).requests - before, tables: await tables() };
    // What a dead session still counts is nobody's business.
    if (scenario.ends) delete outcome.tables.client;
    for (const session of this.sessions) session.getRemoteMain()[Symbol.dispose]();
    await until(async () => (await this.stats()).sessions.length === 0);
    return outcome;
  }
}

// Answers an object with the outcome of each scenario, under its name and the way it went.
export async function play(address, scenarios) {
  const outcomes = {};
  for (const scenario of scenarios) {
    for (const over of scenario.over) {
      const name = `${scenario.name} (${over})`;
      const player = new Player(address, over);
      try {
        outcomes[name] = await withLimit(player.play(scenario));
      } catch (error) {
        outcomes[name] = { failure: String(error.message ?? error) };
        // Leave nothing for the next scenario to find.
        await player.drop();
      }
    }
  }
  return outcomes;
}
