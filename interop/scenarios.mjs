// What the two implementations must do in the same way. Each scenario is played by a client of Node
// and by one of Pharo, against a server of Node and one of Pharo.
//
// A step is an array: its name, then its arguments. A path such as `user.friends.0` starts with a
// variable. `api` is the main object of the server.
//
//     connect name            open a second session, and keep its main object in the variable
//     call name path ...      call the method at the path, and keep the promise
//     set name form           keep what the form stands for, such as a property that is not read yet
//     value name path         wait for the result, and keep it
//     wait name ...           ask for all these results at once, and write down each one, or its error
//     read path               write down all chunks of a stream, and the error at its end
//     end path                read all chunks of a stream, and write down only the last
//     next name path          keep the next chunk of a stream
//     heard log size          wait until so many things were written to the log, and write it down
//     release name ...        give the result back
//     dup name path           keep another reference
//     onBroken path log       write to the log when the object is lost
//     defer name form ms      a promise made by the client, which gets its value later
//     pause ms                do nothing
//     drop                    cut all connections
//
// An argument is plain JSON, or an object whose first key starts with a dollar sign. The methods of
// `Player` in `client.mjs` with such a name say what it stands for.
//
// `over` says how the client reaches the server. A batch is one HTTP request, so it can wait only
// once. `ends` marks a scenario that ends the session. `keptByNode` marks one after which a client of
// Node still holds an object, by a mistake of the reference: `MapBuilder.pushCall()` copies the stub
// that a call uses, and nothing releases the copy.

const both = ["batch", "websocket"];
const socket = ["websocket"];
const wire = expression => ({ $wire: expression });
const ref = path => ({ $: path });

export const scenarios = [
  {
    name: "calls",
    over: both,
    steps: [["call", "nine", "api.square", 3], ["call", "none", "api.count"], ["call", "two", "api.count", 1, null, "x"], ["call", "more", "api.square", 4, "too many"], ["wait", "nine", "none", "two", "more"], ["release", "nine", "none", "two", "more"]],
  },
  {
    name: "values",
    over: both,
    steps: [
      ...[
        null, true, 0, -1.5, 1e300, "", "text é 😀", [], [[1], []], {}, { a: { b: [null] } },
        wire(["undefined"]), wire(["inf"]), wire(["-inf"]), wire(["nan"]), wire(["bigint", "123456789012345678901234567890"]),
        wire(["date", 1234.5]), wire(["date", null]), wire(["bytes", "aGVsbG8h"]), wire(["bytes", "AAECAw", "ArrayBuffer"]),
        wire(["bytes", "AACAPw", "Float32Array"]), wire(["url", "https://example.com/path?q=1"]), wire(["regexp", "foo\\d+", "gi"]),
        wire(["headers", [["a", "1"], ["b", "2"]]]), wire(["set", [1, "two", [[3]]]]), wire(["map", [[1, "one"], [[[2]], { three: 3 }]]]),
        wire(["error", "TypeError", "the message"]), wire(["error", "Error", "the message", null, { code: 7 }]),
      ].map((form, index) => ["call", `v${index}`, "api.echo", form]),
      ["wait", ...Array.from({ length: 28 }, (_, index) => `v${index}`)],
      ["release", ...Array.from({ length: 28 }, (_, index) => `v${index}`)],
    ],
  },
  {
    name: "null and undefined",
    over: both,
    steps: [["call", "a", "api.returnNull"], ["call", "b", "api.returnUndefined"], ["wait", "a", "b"], ["release", "a", "b"]],
  },
  {
    name: "errors",
    over: both,
    steps: [["call", "a", "api.throwError"], ["call", "b", "api.throwWithProperties"], ["call", "c", "api.square", 2], ["call", "d", "api.throwWithCause"], ["wait", "a", "b", "c", "d"], ["release", "a", "b", "c", "d"]],
  },
  {
    name: "unknown names",
    over: both,
    steps: [
      ["call", "a", "api.noSuchMethod"], ["call", "b", "api.settings"], ["call", "c", "api.settings.color"], ["call", "d", "api.settings.nothing"], ["set", "e", ref("api.noSuchProperty")],
      ["wait", "a", "b", "c", "d", "e"], ["release", "a", "b", "c", "d"],
    ],
  },
  {
    name: "inherited names",
    over: socket,
    steps: [
      ...["toString", "hasOwnProperty", "constructor", "__proto__", "settings.toString", "settings.sizes.length", "settings.sizes.join"]
        .flatMap((name, index) => [["set", `p${index}`, ref(`api.${name}`)], ["call", `m${index}`, `api.${name}`], ["wait", `p${index}`, `m${index}`], ["release", `m${index}`]]),
    ],
  },
  {
    name: "properties",
    over: both,
    steps: [
      ["set", "all", ref("api.settings")], ["set", "color", ref("api.settings.color")], ["set", "size", ref("api.settings.sizes.1")],
      ["set", "far", ref("api.settings.sizes.9")], ["set", "deep", ref("api.settings.nothing.more")], ["wait", "all", "color", "size", "far", "deep"],
    ],
  },
  {
    name: "an object of the server",
    over: both,
    steps: [
      ["call", "counter", "api.makeCounter", 4], ["call", "a", "counter.increment"], ["call", "b", "counter.increment", 5], ["set", "value", ref("counter.value")],
      ["wait", "a", "b", "value"], ["release", "a", "b", "counter"],
    ],
  },
  {
    name: "an object that the client waits for",
    over: socket,
    steps: [
      ["call", "counter", "api.makeCounter", 4], ["wait", "counter"], ["call", "a", "counter.increment", 1], ["wait", "a"], ["set", "value", ref("counter.value")], ["wait", "value"],
      ["release", "a", "counter"],
    ],
  },
  {
    name: "an object behind a property",
    over: both,
    steps: [["call", "a", "api.listener.increment", 1], ["call", "b", "api.listener.increment", 1], ["wait", "a", "b"], ["release", "a", "b"]],
  },
  {
    name: "a stub that goes back to its owner",
    over: both,
    steps: [
      ["call", "counter", "api.makeCounter", 4], ["call", "a", "api.incrementCounter", ref("counter"), 3], ["wait", "a"], ["release", "a", "counter"],
    ],
  },
  {
    name: "the main object as an argument",
    over: both,
    steps: [["call", "a", "api.callSquare", ref("api"), 7], ["set", "result", ref("a.result")], ["wait", "result"], ["release", "a"]],
  },
  {
    name: "a function of the client",
    over: socket,
    steps: [["call", "a", "api.callFunction", { $increment: true }, 3], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "a function of the client that is called often",
    over: socket,
    steps: [["call", "a", "api.callTimes", { $log: "calls", answer: "heard" }, 5], ["wait", "a"], ["heard", "calls", 5], ["release", "a"]],
  },
  {
    name: "a function of the client that fails",
    over: socket,
    steps: [["call", "a", "api.tryFunction", { $throw: "client error" }], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "an object of the client",
    over: socket,
    steps: [["call", "a", "api.incrementCounter", { $counter: 4, log: "counter" }, 9], ["wait", "a"], ["heard", "counter", 1], ["release", "a"]],
  },
  {
    name: "an object of the client that comes back",
    over: socket,
    steps: [["call", "a", "api.giveBack", { $counter: 4, log: "counter" }], ["value", "v", "a"], ["call", "b", "v.it.increment", 1], ["wait", "b"], ["release", "b", "a"], ["heard", "counter", 1]],
  },
  {
    name: "an object of the client that the server keeps",
    over: socket,
    steps: [
      ["call", "a", "api.hold", { $counter: 4, log: "counter" }], ["wait", "a"], ["call", "b", "api.callMethodHeld", 1], ["call", "c", "api.callMethodHeld", 1], ["wait", "b", "c"],
      ["heard", "counter", 0], ["call", "d", "api.letGo"], ["wait", "d"], ["heard", "counter", 1], ["release", "a", "b", "c", "d"],
    ],
  },
  {
    name: "three parties",
    over: socket,
    steps: [
      ["connect", "other"], ["call", "counter", "other.makeCounter", 4], ["call", "a", "api.incrementCounter", ref("counter"), 3], ["wait", "a"], ["call", "b", "counter.increment", 1], ["wait", "b"],
      ["release", "a", "b", "counter"],
    ],
  },
  {
    name: "an object of another server that comes back",
    over: socket,
    steps: [
      ["connect", "other"], ["call", "counter", "other.makeCounter", 4], ["call", "a", "api.giveBack", ref("counter")], ["call", "b", "a.it.increment", 1], ["wait", "b"], ["value", "v", "a"],
      ["call", "c", "v.it.increment", 1], ["wait", "c"], ["release", "b", "c", "a", "counter"], ["pause", 50], ["call", "after", "other.released"], ["wait", "after"], ["release", "after"],
    ],
  },
  {
    name: "a function that calls another server",
    over: socket,
    steps: [["connect", "other"], ["call", "a", "api.callFunction", { $forward: "other.square" }, 6], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "a stub of another server that this one keeps",
    over: socket,
    steps: [
      ["connect", "other"], ["call", "counter", "other.makeCounter", 4], ["call", "a", "api.hold", ref("counter")], ["wait", "a"], ["release", "counter"], ["call", "b", "api.callMethodHeld", 1], ["wait", "b"],
      ["call", "before", "other.released"], ["wait", "before"], ["call", "c", "api.letGo"], ["wait", "c"], ["pause", 50], ["call", "after", "other.released"], ["wait", "after"],
      ["release", "a", "b", "c", "before", "after"],
    ],
  },
  {
    name: "a property of another server as an argument",
    over: socket,
    steps: [["connect", "other"], ["call", "a", "api.echo", [ref("other.settings.color"), ref("other.settings.sizes")]], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "a result as an argument",
    over: both,
    steps: [
      ["call", "nine", "api.square", 3], ["call", "a", "api.square", ref("nine")], ["call", "b", "api.echo", { deep: [ref("nine"), ref("a")] }], ["wait", "a", "b"], ["release", "a", "b", "nine"],
    ],
  },
  {
    name: "a call on a result",
    over: both,
    steps: [["call", "a", "api.giveBack", ref("api")], ["call", "b", "a.it.square", 5], ["wait", "b"], ["release", "b", "a"]],
  },
  {
    name: "errors reach the calls that depend on them",
    over: both,
    steps: [
      ["call", "bad", "api.throwError"], ["call", "a", "bad.anything", 1], ["set", "b", ref("bad.property")], ["call", "c", "api.square", ref("bad")], ["call", "d", "api.echo", { deep: [ref("bad.property")] }],
      ["wait", "a", "b", "c", "d"], ["release", "a", "c", "d", "bad"],
    ],
  },
  {
    name: "a result that nobody waits for",
    over: socket,
    steps: [["call", "bad", "api.throwError"], ["release", "bad"], ["call", "good", "api.makeCounter", 1], ["release", "good"], ["call", "a", "api.square", 2], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "a result that arrived is used again",
    over: socket,
    steps: [
      ["call", "a", "api.square", 7], ["wait", "a"], ["call", "b", "api.square", ref("a")], ["wait", "b"], ["call", "c", "api.callSquare", ref("api"), 7], ["wait", "c"],
      ["call", "d", "api.square", ref("c.result")], ["wait", "d"], ["release", "a", "b", "c", "d"],
    ],
  },
  {
    name: "calls in order",
    over: both,
    steps: [
      ["call", "a", "api.append", "a"], ["call", "b", "api.append", "b"], ["call", "c", "api.append", "c"], ["call", "d", "api.append", "d"], ["call", "all", "api.appended"], ["wait", "all"],
      ["release", "a", "b", "c", "d", "all"],
    ],
  },
  {
    name: "calls in order on a result that comes late",
    over: both,
    steps: [
      ["call", "counter", "api.counterLater", 0, 30], ["call", "a", "counter.increment", 1], ["call", "b", "counter.increment", 1], ["call", "c", "counter.increment", 1], ["wait", "c", "b", "a"],
      ["release", "a", "b", "c", "counter"],
    ],
  },
  {
    name: "a slow call does not hold up the others",
    over: socket,
    steps: [["call", "slow", "api.later", "slow", 60], ["call", "fast", "api.append", "fast"], ["wait", "fast"], ["wait", "slow"], ["release", "slow", "fast"]],
  },
  {
    name: "release an object of the server",
    over: socket,
    steps: [
      ["call", "counter", "api.makeCounter", 1], ["wait", "counter"], ["call", "before", "api.released"], ["wait", "before"], ["release", "counter"], ["call", "after", "api.released"], ["wait", "after"],
      ["release", "before", "after"],
    ],
  },
  {
    name: "release an object that is twice in a result",
    over: socket,
    steps: [["call", "twins", "api.makeTwins"], ["value", "v", "twins"], ["call", "a", "v.one.increment", 1], ["call", "b", "v.other.increment", 1], ["wait", "a", "b"], ["release", "a", "b", "twins"], ["call", "after", "api.released"], ["wait", "after"], ["release", "after"]],
  },
  {
    name: "release every reference",
    over: socket,
    steps: [
      ["call", "one", "api.makeCounter", 1], ["dup", "two", "one"], ["release", "one", "one"], ["call", "a", "two.increment", 1], ["call", "before", "api.released"], ["wait", "a", "before"],
      ["release", "two", "two"], ["call", "after", "api.released"], ["wait", "after"], ["release", "a", "before", "after"],
    ],
  },
  {
    name: "use a stub after its release",
    over: socket,
    steps: [["call", "counter", "api.makeCounter", 1], ["release", "counter"], ["call", "a", "counter.increment", 1], ["wait", "a"]],
  },
  {
    name: "the connection breaks",
    over: socket,
    ends: true,
    steps: [
      ["call", "counter", "api.makeCounter", 1], ["wait", "counter"], ["onBroken", "counter", "broken"], ["onBroken", "api", "broken"], ["call", "never", "api.later", "x", 500], ["pause", 20], ["drop"], ["wait", "never"],
      ["heard", "broken", 2], ["call", "after", "api.square", 1], ["wait", "after"],
    ],
  },
  {
    name: "the client leaves",
    over: socket,
    ends: true,
    steps: [["onBroken", "api", "broken"], ["call", "a", "api.square", 1], ["wait", "a"], ["release", "a", "api"], ["pause", 20], ["call", "after", "api.square", 1], ["wait", "after"]],
  },
  {
    name: "map over an array",
    over: both,
    steps: [
      ["call", "users", "api.users"], ["set", "names", { $mapped: ["users", "each", ref("each.name")] }], ["call", "numbers", "api.numbers", 4],
      ["set", "squares", { $mapped: ["numbers", "each", { $call: ["api.square", ref("each")] }] }],
      ["set", "objects", { $mapped: ["numbers", "each", { it: ref("each"), fixed: ["x", 1], square: { $call: ["api.square", ref("each")] } }] }],
      ["wait", "names", "squares", "objects"], ["release", "names", "squares", "objects", "users", "numbers"],
    ],
  },
  {
    name: "map over something else",
    over: both,
    steps: [
      ["call", "nothing", "api.returnNull"], ["set", "a", { $mapped: ["nothing", "each", { $call: ["api.square", ref("each")] }] }], ["call", "missing", "api.returnUndefined"],
      ["set", "b", { $mapped: ["missing", "each", { $call: ["api.square", ref("each")] }] }], ["call", "five", "api.square", 5], ["set", "c", { $mapped: ["five", "each", { $call: ["api.square", ref("each")] }] }],
      ["call", "none", "api.numbers", 0], ["set", "d", { $mapped: ["none", "each", "x"] }], ["wait", "a", "b", "c", "d"], ["release", "a", "b", "c", "d", "nothing", "missing", "five", "none"],
    ],
  },
  {
    name: "map inside of map",
    over: both,
    steps: [
      ["call", "users", "api.users"],
      ["set", "friends", { $mapped: ["users", "user", { of: ref("user.name"), friends: { $mapped: ["user.friends", "id", { $call: ["api.user", ref("id")] }] } }] }],
      ["wait", "friends"], ["release", "friends", "users"],
    ],
  },
  {
    name: "map with a captured object",
    over: socket,
    keptByNode: true,
    steps: [
      ["call", "numbers", "api.numbers", 3], ["call", "counter", "api.makeCounter", 0], ["set", "sums", { $mapped: ["numbers", "each", { $call: ["counter.increment", ref("each")] }] }], ["wait", "sums"],
      ["release", "sums", "numbers", "counter"],
    ],
  },
  {
    name: "map with a call that fails",
    over: both,
    steps: [["call", "numbers", "api.numbers", 3], ["set", "a", { $mapped: ["numbers", "each", { $call: ["api.throwError"] }] }], ["wait", "a"], ["release", "a", "numbers"]],
  },
  {
    name: "sets and maps",
    over: socket,
    steps: [
      ["call", "nine", "api.square", 3], ["call", "a", "api.echo", { $map: [["key", ref("nine")], [[1, 2], [ref("nine")]]] }], ["wait", "a"],
      ["call", "b", "api.echo", { $set: [ref("nine")] }], ["wait", "b"], ["call", "c", "api.echo", { $map: [[ref("nine"), 1]] }], ["wait", "c"], ["call", "d", "api.echo", { $set: [[ref("nine")]] }], ["wait", "d"],
      ["call", "counter", "api.makeCounter", 5], ["wait", "counter"], ["value", "stub", "counter"],
      ["call", "e", "api.incrementSet", { $set: [ref("stub")] }], ["wait", "e"], ["call", "f", "api.incrementSet", { $set: [{ $counter: 1, log: "set" }] }], ["wait", "f"], ["heard", "set", 1],
      ["call", "g", "api.incrementKeys", { $map: [[ref("stub"), 7]] }], ["wait", "g"], ["call", "l", "api.setOfCounters"], ["value", "v", "l"], ["call", "m", "api.incrementSet", ref("v")], ["wait", "m"],
      ["call", "h", "api.echo", { $set: [{ $blob: "x", type: "" }] }], ["wait", "h"], ["call", "i", "api.echo", { $map: [[{ $blob: "x", type: "" }, 1]] }], ["wait", "i"], ["call", "j", "api.echo", { $map: [[1, { $blob: "x", type: "" }]] }], ["wait", "j"],
      ["call", "k", "api.blobInSet"], ["wait", "k"],
      ["release", "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "counter", "nine"],
    ],
  },
  {
    name: "a promise that the client makes",
    over: socket,
    steps: [
      ["defer", "later", { $dup: "api" }, 30], ["call", "a", "later.append", "a"], ["call", "b", "later.append", "b"], ["set", "color", ref("later.settings.color")], ["call", "all", "later.appended"], ["wait", "all", "a", "b", "color"],
      ["call", "stream", "later.readAll", { $readable: [1, 2] }], ["wait", "stream"], ["release", "a", "b", "all", "stream", "later"],
    ],
  },
  {
    name: "a promise that the client makes as an argument",
    over: socket,
    steps: [["defer", "later", 3, 30], ["call", "a", "api.square", ref("later")], ["wait", "a"], ["release", "a", "later"]],
  },
  {
    name: "a stream of the client",
    over: both,
    steps: [["call", "a", "api.readAll", { $readable: ["hello", "world"] }], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "streams of the client in other places",
    over: socket,
    steps: [
      ["call", "a", "api.readNested", { label: "x", stream: { $readable: ["nested"] } }], ["call", "b", "api.readFirst", { $readable: ["first", "second"] }], ["call", "c", "api.ignore", { $readable: ["never"] }],
      ["wait", "a", "b", "c"], ["release", "a", "b", "c"],
    ],
  },
  {
    name: "chunks of every kind",
    over: socket,
    steps: [
      ["call", "a", "api.readAll", { $readable: [1, null, [[1, 2]], { a: 1 }, wire(["date", 1234]), wire(["bytes", "aGVsbG8h"]), wire(["undefined"]), "end"] }], ["wait", "a"], ["release", "a"],
    ],
  },
  {
    name: "a stream of the client that fails",
    over: socket,
    steps: [["call", "a", "api.errorOf", { $readable: ["ok"], error: "Stream failed" }], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "many chunks",
    over: socket,
    steps: [["call", "a", "api.readAll", { $readable: Array.from({ length: 300 }, (_, index) => index) }], ["wait", "a"], ["release", "a"], ["call", "b", "api.stream", 300], ["value", "v", "b"], ["read", "v"], ["release", "b"]],
  },
  {
    name: "a stream of the server",
    over: socket,
    steps: [["call", "a", "api.stream", 3], ["value", "v", "a"], ["read", "v"], ["release", "a"], ["call", "b", "api.streamInObject"], ["value", "w", "b"], ["read", "w.stream"], ["release", "b"]],
  },
  {
    name: "a stream of the server that nobody reads",
    over: socket,
    steps: [["call", "a", "api.stream", 300], ["value", "v", "a"], ["release", "a"], ["call", "b", "api.square", 2], ["wait", "b"], ["release", "b"]],
  },
  {
    name: "a stream of the server that fails",
    over: socket,
    steps: [["call", "a", "api.brokenStream"], ["value", "v", "a"], ["end", "v"], ["release", "a"]],
  },
  {
    name: "a stream of objects",
    over: socket,
    steps: [
      ["call", "a", "api.incrementAll", { $readable: [{ $counter: 0, log: "x" }, { $counter: 1, log: "x" }, { $counter: 2, log: "x" }] }], ["wait", "a"], ["heard", "x", 3], ["release", "a"],
      ["call", "b", "api.streamOfCounters"], ["value", "v", "b"], ["next", "one", "v"], ["next", "two", "v"], ["call", "c", "one.increment", 1], ["call", "d", "two.increment", 2], ["wait", "c", "d"], ["read", "v"],
      ["release", "one", "two", "c", "d", "b"],
    ],
  },
  {
    name: "a stream to another server",
    over: socket,
    steps: [["connect", "other"], ["call", "a", "api.hold", ref("other.readAll")], ["wait", "a"], ["call", "b", "api.callHeld", { $readable: ["far", "away"] }], ["wait", "b"], ["call", "c", "api.letGo"], ["wait", "c"], ["release", "a", "b", "c"]],
  },
  {
    name: "a stream from another server",
    over: socket,
    steps: [["connect", "other"], ["call", "a", "api.hold", ref("other.streamForHolder")], ["wait", "a"], ["call", "b", "api.callHeld", 3], ["value", "v", "b"], ["read", "v"], ["call", "c", "api.letGo"], ["wait", "c"], ["release", "a", "b", "c"]],
  },
  {
    name: "the server writes",
    over: socket,
    steps: [
      ["call", "a", "api.writeTo", { $writable: "a" }, ["one", 2, { three: 3 }]], ["wait", "a"], ["heard", "a", 4], ["call", "b", "api.writeNested", { stream: { $writable: "b" } }], ["wait", "b"], ["heard", "b", 2],
      ["release", "a", "b"],
    ],
  },
  {
    name: "the server stops writing",
    over: socket,
    steps: [["call", "a", "api.abort", { $writable: "a" }, "I give up"], ["wait", "a"], ["heard", "a", 2], ["release", "a"], ["call", "b", "api.ignore", { $writable: "b" }], ["wait", "b"], ["heard", "b", 1], ["release", "b"]],
  },
  {
    name: "a chunk that cannot be written",
    over: socket,
    steps: [["call", "a", "api.writeUntilError", { $writable: "a", failAt: 3 }], ["wait", "a"], ["release", "a"]],
  },
  {
    name: "the server reads and writes",
    over: socket,
    steps: [["call", "a", "api.copy", { $readable: ["x", "y"] }, { $writable: "out" }], ["wait", "a"], ["heard", "out", 3], ["release", "a"]],
  },
  {
    name: "blobs",
    over: socket,
    steps: [
      ["call", "a", "api.echo", { $blob: "hello from blob", type: "application/octet-stream" }], ["call", "b", "api.echo", { $blob: "<h1>é</h1>", type: "text/html; charset=utf-8" }], ["call", "c", "api.echo", { $blob: "", type: "text/plain" }],
      ["call", "d", "api.echo", { $blob: "untyped", type: "" }], ["call", "e", "api.textOfBlobs", { $blob: "hello", type: "" }, { $blob: "world", type: "" }], ["wait", "a", "b", "c", "d", "e"],
      ["call", "f", "api.blobInObject"], ["call", "g", "api.blobs"], ["wait", "f", "g"], ["call", "h", "api.echo", { $bigBlob: 256 }], ["wait", "h"], ["call", "i", "api.sizeOfBlob", { $bigBlob: 1048576 }], ["wait", "i"],
      ["release", "a", "b", "c", "d", "e", "f", "g", "h", "i"],
    ],
  },
  {
    name: "a blob that nobody waits for",
    over: socket,
    steps: [["call", "a", "api.blob", "unread", "text/plain"], ["release", "a"], ["call", "b", "api.square", 2], ["wait", "b"], ["release", "b"]],
  },
  {
    name: "requests and responses",
    over: socket,
    steps: [
      ["call", "a", "api.textOfRequest", { $request: "http://test.com/path", method: "PUT", headers: { "X-Custom": "hello" }, body: "request body" }], ["call", "b", "api.textOfRequest", { $request: "http://example.com/", method: "GET" }],
      ["call", "c", "api.textOfResponse", { $response: 404, statusText: "Not Found", headers: { "X-Custom": "value" }, body: "response body" }], ["call", "d", "api.textOfResponse", { $response: 204 }],
      ["call", "e", "api.headerOf", wire(["headers", [["authorization", "Bearer abc"]]]), "authorization"], ["wait", "a", "b", "c", "d", "e"], ["call", "f", "api.request"], ["wait", "f"], ["call", "g", "api.response"], ["wait", "g"],
      ["release", "a", "b", "c", "d", "e", "f", "g"],
    ],
  },
  {
    name: "a request through a promise of the client",
    over: socket,
    steps: [["defer", "later", { $dup: "api" }, 20], ["call", "a", "later.textOfRequest", { $request: "http://test.com/path", method: "PUT", headers: {}, body: "late" }], ["wait", "a"], ["release", "a", "later"]],
  },
  {
    name: "a stream is delivered only once",
    over: socket,
    steps: [["call", "a", "api.streamInObject"], ["value", "v", "a"], ["set", "again", ref("a.stream")], ["wait", "again"], ["read", "v.stream"], ["release", "a"]],
  },
];
