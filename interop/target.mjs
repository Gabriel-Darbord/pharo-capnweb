// The object that the scenarios call. `CwScenarioTarget` is the same in Pharo: a change here needs
// one there. Every session gets an object of its own.

import { RpcStub, RpcTarget } from "capnweb";

export class Counter extends RpcTarget {
  #count;
  #whenReleased;

  constructor(count, whenReleased = () => {}) {
    super();
    this.#count = count;
    this.#whenReleased = whenReleased;
  }

  increment(amount = 1) {
    return (this.#count += amount);
  }

  get value() {
    return this.#count;
  }

  [Symbol.dispose]() {
    this.#whenReleased();
  }
}

// A value that no message can carry.
class Unsendable {
  secret = 1;
}

// Holds a stub of its own.
class Keeper extends RpcTarget {
  #counter;
  #whenReleased;

  constructor(counter, whenReleased) {
    super();
    this.#counter = new RpcStub(counter);
    this.#whenReleased = whenReleased;
  }

  get counter() { return this.#counter; }
  [Symbol.dispose]() { this.#whenReleased(); }
}

function cycle() {
  const result = {};
  result.self = result;
  return result;
}

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const bytesOf = text => new TextEncoder().encode(text);

function streamOf(chunks, error) {
  return new ReadableStream({
    start(controller) {
      for (const chunk of chunks) controller.enqueue(chunk);
      if (!error) controller.close();
    },
    pull(controller) {
      if (error) controller.error(error);
    },
  });
}

async function readAll(stream) {
  const chunks = [];
  for await (const chunk of stream) chunks.push(chunk);
  return chunks;
}

export class ScenarioTarget extends RpcTarget {
  // Not for the other side.
  secret = "swordfish";

  #made = 0;
  #released = 0;
  #written = 0;
  #list = [];
  #held;

  #hidden() { return this.secret; }

  // Values and errors

  echo(value) { return value; }
  square(number) { return number * number; }
  returnNull() { return null; }
  returnUndefined() {}
  count(...values) { return values.filter(each => each != null).length; }

  throwError() { throw new RangeError("test error"); }

  throwWithProperties() {
    throw Object.assign(new Error("not allowed"), {
      code: "E_DENIED",
      status: 403,
      details: { user: "ada", tags: ["a", "b"] },
      since: new Date(1234),
    });
  }

  throwWithCause() { throw new Error("outer", { cause: new TypeError("inner") }); }

  // Properties of every kind that a message can carry.
  throwWithValues() {
    throw Object.assign(new Error("heavy"), {
      cause: "a text", bytes: new Uint8Array([1, 2, 3]), since: new Date(1234567), big: 123456789012345678901234567890n, headers: new Headers({ "x-reason": "test" }),
    });
  }

  throwMany() { throw new AggregateError([new TypeError("one"), new RangeError("two")], "many"); }

  // What cannot go with an error is left out.
  throwWithOddities() {
    throw Object.assign(new Error("odd"), { code: "E_ODD", counter: new Counter(1), bad: new Unsendable(), cycle: cycle(), mixed: [new Counter(1), new Unsendable()] });
  }

  throwOnlyOddities() { throw Object.assign(new Error("odd"), { bad: new Unsendable(), cycle: cycle() }); }
  oddErrorInObject() { return { wrapped: Object.assign(new Error("odd"), { mixed: [new Counter(1), new Unsendable()], code: "E_ODD" }) }; }

  fail(message) { throw Object.assign(new Error(message), { code: "E_ORIGINAL", secret: "swordfish", stack: "here" }); }
  unsendable() { return { it: new Unsendable() }; }
  cycle() { return cycle(); }
  typedNumbers() { return new Uint16Array([1, 513, 65535]); }

  get settings() { return { color: "blue", sizes: [10, 20, 30] }; }
  get listener() { return new Counter(100); }

  // Objects

  makeCounter(count) {
    this.#made++;
    return new Counter(count, () => this.#released++);
  }

  makeKeeper() { return new Keeper(this.makeCounter(1), () => this.#list.push("the keeper is gone")); }
  counterInObject() { return { counter: this.makeCounter(1) }; }

  // The same object twice in one result.
  makeTwins() {
    const counter = this.makeCounter(1);
    return { one: counter, other: counter };
  }

  released() { return this.#released; }

  // How many counters somebody still holds, once nothing changes any more.
  async left() {
    await sleep(30);
    return this.#made - this.#released;
  }
  incrementCounter(counter, amount = 1) { return counter.increment(amount); }
  callSquare(self, number) { return { result: self.square(number) }; }
  async callFunction(callback, value) { return { result: await callback(value) }; }

  async callTimes(callback, times) {
    const results = [];
    for (let each = 1; each <= times; each++) results.push(await callback(each));
    return results;
  }

  async tryFunction(callback) {
    try {
      return { result: await callback() };
    } catch (error) {
      return { name: error.name, message: error.message };
    }
  }

  giveBack(stub) { return { it: stub.dup() }; }
  setOfCounters() { return new Set([this.makeCounter(5)]); }

  countersAsKeys() { return new Map([[this.makeCounter(5), 1]]); }
  blobAsKey() { return new Map([[this.blob("no", ""), 1]]); }

  async incrementSet(set) {
    const results = [];
    for (const counter of set) results.push(await counter.increment(1));
    return { isSet: set instanceof Set, results };
  }

  async incrementKeys(map) {
    const results = [];
    for (const [counter, amount] of map) results.push(await counter.increment(amount));
    return { isMap: map instanceof Map, results };
  }

  hold(stub) { this.#held = stub.dup(); }
  callHeld(value) { return this.#held(value); }
  callMethodHeld(value) { return this.#held.increment(value); }

  letGo() {
    this.#held[Symbol.dispose]();
    this.#held = undefined;
  }

  // Order

  append(value) { return this.#list.push(value); }
  appended() { return this.#list; }

  async later(value, milliseconds) {
    await sleep(milliseconds);
    return value;
  }

  async counterLater(count, milliseconds) {
    await sleep(milliseconds);
    return this.makeCounter(count);
  }

  // Lists for map()

  numbers(size) { return Array.from({ length: size }, (_, index) => index); }
  users() { return [1, 2, 3].map(id => this.user(id)); }
  user(id) { return { id, name: ["Ada", "Alan", "Grace"][id - 1], friends: [1, 2, 3].filter(each => each !== id) }; }

  // Streams

  readAll(stream) { return readAll(stream); }

  // How many chunks come before the error is a matter of time.
  async errorOf(stream) {
    try {
      await readAll(stream);
      return "no error";
    } catch (error) {
      return error.message;
    }
  }

  async readFirst(stream) {
    const reader = stream.getReader();
    const { value } = await reader.read();
    await reader.cancel();
    return value;
  }

  ignore(_stream) { return "ignored"; }
  readNested(data) { return readAll(data.stream); }

  async incrementAll(stream) {
    const results = [];
    for await (const counter of stream) {
      results.push(await counter.increment(1));
      counter[Symbol.dispose]();
    }
    return results;
  }

  stream(size) { return streamOf(this.numbers(size)); }
  streamInObject() { return { label: "nested", stream: streamOf(["a", "b"]) }; }
  brokenStream() { return streamOf(["ok", "fine"], new Error("Stream failed")); }
  streamForHolder(size) { return streamOf(Array(size).fill("x")); }
  streamOfCounters() { return streamOf([this.makeCounter(10), this.makeCounter(20)]); }

  async writeTo(stream, chunks) {
    const writer = stream.getWriter();
    for (const chunk of chunks) await writer.write(chunk);
    await writer.close();
    return "written";
  }

  // Gives all chunks to the stream before the first one is written.
  async writeAtOnce(stream, chunks) {
    const writer = stream.getWriter();
    await Promise.all(chunks.map(chunk => writer.write(chunk)));
    await writer.close();
    return "written";
  }

  async writeMuch(stream, size, count) {
    const writer = stream.getWriter();
    const chunk = "x".repeat(size);
    this.#written = 0;
    for (let each = 0; each < count; each++) {
      this.#written++;
      await writer.write(chunk);
    }
    await writer.close();
    return "written";
  }

  // How many chunks `writeMuch` has begun, once it has to wait.
  async written() {
    let before;
    do {
      before = this.#written;
      await sleep(50);
    } while (before !== this.#written);
    return before;
  }

  async writeCounters(stream, count) {
    const writer = stream.getWriter();
    try {
      for (let each = 1; each <= count; each++) await writer.write([this.makeCounter(each)]);
      await writer.close();
      return "written";
    } catch (error) {
      return error.message;
    }
  }

  async writeUnsendable(stream) {
    try {
      await stream.getWriter().write([this.makeCounter(1), new Unsendable()]);
      return "no error";
    } catch (error) {
      return error.name;
    }
  }

  makeWritable() { return new WritableStream(); }

  // Writes one chunk, and is not done in the time of a scenario.
  async writeAndWait(stream) {
    await stream.getWriter().write("first");
    await sleep(500);
  }

  async writeNested(data) { return this.writeTo(data.stream, ["nested"]); }

  async abort(stream, reason) {
    const writer = stream.getWriter();
    await writer.write("first");
    await writer.abort(new Error(reason));
    return "aborted";
  }

  async writeUntilError(stream) {
    const writer = stream.getWriter();
    try {
      for (let each = 1; each <= 100; each++) await writer.write(each);
      await writer.close();
      return "no error";
    } catch (error) {
      return error.message;
    }
  }

  async copy(from, to) {
    const writer = to.getWriter();
    for await (const chunk of from) await writer.write(`copy of ${chunk}`);
    await writer.close();
    return "copied";
  }

  // Blobs and the types of the Fetch API

  blob(text, type) { return new Blob([bytesOf(text)], { type }); }
  blobs() { return ["first", "second", "third"].map(text => this.blob(text, "text/plain")); }
  blobInObject() { return { name: "test.txt", blob: this.blob("file content", "text/plain"), size: 12 }; }
  blobInSet() { return new Set([this.blob("no", "")]); }
  async textOfBlobs(one, other) { return `${await one.text()}|${await other.text()}`; }
  async sizeOfBlob(blob) { return [blob.type, (await blob.arrayBuffer()).byteLength]; }
  sizeOfBytes(bytes) { return [bytes.length, bytes.at(-1)]; }
  headerOf(headers, name) { return headers.get(name); }

  async textOfRequest(request) {
    return [request.url, request.method, request.headers.get("x-custom"), await request.text()];
  }

  async textOfResponse(response) {
    return [response.status, response.statusText, response.headers.get("x-custom"), await response.text()];
  }

  request() {
    return new Request("http://example.com/api", { method: "POST", headers: { "X-Custom": "from server" }, body: "server body" });
  }

  response() {
    return new Response("hello from server", { status: 201, statusText: "Created", headers: { "X-Custom": "from server" } });
  }
}
