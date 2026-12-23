// Plays the scenarios as a client of Node, and writes down what it sees. `CwScenarioPlayer` does the
// same in Pharo. The steps are explained in `scenarios.mjs`.

import { isDeepStrictEqual } from "node:util";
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
// It also counts what the client asks for.
class PlainNames extends WebSocketTransport {
  sent = { push: 0, pull: 0 };

  send(message) {
    this.sent[JSON.parse(message)[0]]++;
    return super.send(message.replaceAll(HIDDEN, ""));
  }
}

// How many objects and promises an answer names. The client holds each of them from then on.
function namedIn(expression) {
  if (!(expression instanceof Array)) return expression && typeof expression === "object" ? namedIn(Object.values(expression)) : 0;
  const [kind, id] = expression;
  if (["export", "promise"].includes(kind) && Number.isInteger(id)) return 1;
  return expression.reduce((sum, each) => sum + namedIn(each), 0);
}

// The same as the transport of `newHttpBatchRpcSession`, which shows nobody its session. This one ends
// only when it is told to, so that the tables can be read once everything is released.
class WatchedBatch {
  // The main object, each call, and each object in an answer. No more than that may be in the table of
  // the server when it answers. A batch has no way to give a result back.
  held = 1;

  #messages = [];
  #answers;
  #end = Promise.withResolvers();

  constructor(url) { this.#answers = this.#exchange(url); }

  async #exchange(url) {
    await new Promise(resolve => setImmediate(resolve));
    const messages = this.#messages;
    this.#messages = undefined;
    const answer = await (await fetch(url, { method: "POST", body: messages.join("\n") })).text();
    const answers = answer ? answer.split("\n") : [];
    this.held += messages.filter(each => ["push", "pipe"].includes(JSON.parse(each)[0])).length + namedIn(answers.map(each => JSON.parse(each)));
    return answers;
  }

  send(message) { this.#messages?.push(message); }
  end() { this.#end.resolve(); }

  async receive() {
    const answers = await this.#answers;
    if (answers.length) return answers.shift();
    await this.#end.promise;
    throw new Error("Batch RPC request ended.");
  }
}

const keyOf = name => (/^\d+$/.test(name) ? Number(name) : name in RpcPromise.prototype ? HIDDEN + name : name);

// A value that no message can carry, and that is no RpcTarget either.
class Unsendable {
  secret = 1;
}

// A connection for messages that the scenario writes itself.
class RawConnection {
  received = [];

  constructor(url) {
    this.socket = new WebSocket(url);
    this.socket.addEventListener("close", ({ code, reason }) => { this.end = [code, reason]; });
    this.socket.addEventListener("message", ({ data }) => this.received.push(JSON.parse(data)));
    this.opened = new Promise((resolve, reject) => {
      this.socket.addEventListener("open", resolve);
      this.socket.addEventListener("error", reject);
    });
  }

  async next(count) {
    await until(() => this.received.length >= count);
    return this.received.splice(0, count);
  }
}

class Player {
  constructor(address, over) {
    this.address = address;
    this.over = over;
    this.variables = new Map();
    this.values = new Map();
    this.logs = new Map();
    this.records = [];
    this.sessions = [];
    this.raw = new Map();
    this.gates = new Set();
  }

  openSession(name, path = "/api") {
    if (this.over === "batch") {
      this.variables.set(name, newHttpBatchRpcSession(`http://${this.address}/api`));
      return;
    }
    this.transport = this.over === "watched batch"
      ? new WatchedBatch(`http://${this.address}/watched`)
      : new PlainNames(new WebSocket(`ws://${this.address}${path}`));
    const session = new RpcSession(this.transport);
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
  $unsendable() { return new Unsendable(); }
  $stub(form) { return new RpcStub(this.build(form)); }
  $reject(message) { throw new Error(message); }
  $repeat([text, count]) { return text.repeat(count); }

  $cycle() {
    const cycle = {};
    cycle.self = cycle;
    return cycle;
  }

  // The message of a form that is so many times inside of another one, whose `$` it takes.
  $nested([count, inner, around]) {
    let value = inner;
    for (let each = 0; each < count; each++) value = around.map(function fill(part) {
      return part === "$" ? value : part instanceof Array ? part.map(fill) : part;
    });
    return value;
  }

  $bytes(size) { return new Uint8Array(size).map((_, index) => index); }
  $adopt(path) { return new RpcPromise(this.at(path)); }

  $slow(milliseconds) {
    return async number => {
      await sleep(milliseconds);
      return number * 2;
    };
  }

  $increment() { return number => number + 1; }
  $same() { return value => describe(value); }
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

  $gated(name, { gate, failAt }) {
    let count = 0;
    return new WritableStream({
      write: async () => {
        await until(() => this.gates.has(gate));
        if (++count === failAt) throw new Error("Write failed");
      },
      close: () => { this.log(name).push(count); },
    });
  }

  // Each chunk holds a counter, which belongs to the one who reads it.
  $taking(name, { failAt }) {
    const log = this.log(name);
    return new WritableStream({
      async write([counter]) {
        const count = await counter.increment(1);
        counter[Symbol.dispose]();
        if (count === failAt) throw new Error("Write failed");
        log.push(count);
      },
      close() { log.push("closed"); },
    });
  }

  $writable(name, { failAt, slow }) {
    const log = this.log(name);
    return new WritableStream({
      async write(chunk) {
        if (chunk === failAt) throw new Error("Write failed");
        if (slow) await sleep(slow);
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

  connect(name, path) { this.openSession(name, path); }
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

  onBroken(path, name, other) {
    this.at(path).onRpcBroken(error => {
      this.log(name).push(error.message);
      if (other) this.at(other)[Symbol.dispose]();
    });
  }

  settled(path, name) {
    const promise = this.at(path);
    promise.then(value => { this.log(name).push(value); }, () => {});
    promise.catch(error => { this.log(name).push(error.message); });
  }

  sent(kind) { this.records.push(this.transport.sent[kind]); }
  openGate(gate) { this.gates.add(gate); }

  async closed(name) {
    const raw = this.raw.get(name);
    await until(() => raw.end);
    this.records.push(raw.end);
  }

  async status(method) {
    this.records.push((await fetch(`http://${this.address}/api`, { method })).status);
  }

  async openRaw(name, path = "/api") {
    this.raw.set(name, new RawConnection(`ws://${this.address}${path}`));
    await this.raw.get(name).opened;
  }

  send(name, ...messages) {
    for (const each of messages) {
      const message = this.build(each);
      this.raw.get(name).socket.send(typeof message === "string" ? message : JSON.stringify(message));
    }
  }

  async receive(name, count) { this.records.push(await this.raw.get(name).next(count)); }

  async refused(name) {
    const [[kind, reason]] = await this.raw.get(name).next(1);
    this.records.push([kind, reason[1]]);
  }

  async fails(...names) {
    for (const { value, error } of await Promise.all(names.map(name => this.outcomeOf(this.at(name))))) {
      this.records.push(error ? ["fails", error.name] : ["succeeds", await describe(value)]);
    }
  }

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

  async playSteps(scenario) {
    this.openSession("api");
    for (const [step, ...forms] of scenario.steps) {
      const done = this[step](...forms);
      // Without a promise there is no turn of the event loop, in which a batch would go out.
      if (done) await done;
    }
  }

  // Once with the client of the library, and once more where both sides show their tables.
  async playBatch(scenario) {
    const before = (await this.stats()).requests;
    await this.playSteps(scenario);
    const requests = (await this.stats()).requests - before;
    const watched = new Player(this.address, "watched batch");
    await watched.playSteps(scenario);
    if (!isDeepStrictEqual(watched.records, this.records)) {
      throw new Error(`The watched batch is not the same: ${JSON.stringify(watched.records)}`);
    }
    const client = watched.tablesOfClient();
    watched.transport.end();
    const { server, ended } = await this.batchOfServer();
    if (!isDeepStrictEqual(server, [[1, watched.transport.held]])) {
      throw new Error(`The server holds ${JSON.stringify(server)}, but the batch explains ${watched.transport.held}`);
    }
    return { records: this.records, requests, tables: { client, server, ended } };
  }

  // The tables of a session that is over: when its answer went out, and at the end.
  async batchOfServer() {
    await until(async () => (await this.stats()).sessions.length === 0);
    const batches = await (await fetch(`http://${this.address}/batches`)).json();
    return { server: batches.map(each => each.answered), ended: batches.map(each => each.ended) };
  }

  tablesOfClient() {
    return this.sessions.map(each => each.getStats()).map(each => [each.imports, each.exports]);
  }

  async play(scenario) {
    if (this.over === "batch") return this.playBatch(scenario);
    const before = (await this.stats()).requests;
    await this.playSteps(scenario);
    for (const { socket } of this.raw.values()) socket.close();
    const tables = async () => ({
      client: this.tablesOfClient(),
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
