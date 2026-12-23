// What the two implementations must do in the same way. Each scenario is played by a client of Node
// and by one of Pharo, against a server of Node and one of Pharo.
//
// A step is an array: its name, then its arguments. A path such as `user.friends.0` starts with a
// variable. `api` is the main object of the server.
//
//     connect name path       open a second session, and keep its main object in the variable. The path is
//                             `/api`, or `/strict` for a server with low limits and an `onSendError`
//     call name path ...      call the method at the path, and keep the promise
//     set name form           keep what the form stands for, such as a property that is not read yet
//     value name path         wait for the result, and keep it
//     wait name ...           ask for all these results at once, and write down each one, or its error
//     fails name ...         the same as `wait`, for errors whose text is not the same: write down the class
//     read path               write down all chunks of a stream, and the error at its end
//     end path                read all chunks of a stream, and write down only the last
//     next name path          keep the next chunk of a stream
//     heard log size          wait until so many things were written to the log, and write it down
//     release name ...        give the result back
//     dup name path           keep another reference
//     settled path log        write the result to the log when it is there, or the text of its error
//     sent kind               write down how many messages of that kind the client sent, such as `pull`
//     openGate name           let a `$gated` stream go on
//     onBroken path log name  write to the log when the object is lost, and release the variable, if any
//     defer name form ms      a promise made by the client, which gets its value later
//     pause ms                do nothing
//     drop                    cut all connections
//     status method           send an HTTP request without a body, and write down the status of the answer
//
// Some steps play a client by hand, to see and to send what no library would:
//
//     openRaw name path       open a WebSocket, and keep it apart from the variables
//     send name message ...   send messages: a string goes out as it is, anything else as JSON
//     receive name count      write down the next messages
//     closed name             write down the code and the reason with which the server closed the connection
//     refused name            write down the next message only as its kind, and the class of its error
//
// An argument is plain JSON, or an object whose first key starts with a dollar sign. The methods of
// `Player` in `client.mjs` with such a name say what it stands for.
//
// `over` says how the client reaches the server. A batch is one HTTP request, so it can wait only
// once. `ends` marks a scenario that ends the session. `keptByNode` marks one after which a client of
// Node still holds an object, by a mistake of the reference: `MapBuilder.pushCall()` copies the stub
// that a call uses, and nothing releases the copy. It says exactly which tables are left.

// The client still holds one object of the server.
const serverObjectKept = { client: [[2, 1]], server: [[1, 2]] };

const both = ["batch", "websocket"];
const socket = ["websocket"];
const wire = expression => ({ $wire: expression });
const ref = path => ({ $: path });

const push = (name, ...forms) => ["push", ["pipeline", 0, [name], forms]];
const nested = (count, inner, around) => ({ $nested: [count, inner, around] });

// What a raw client sends to a session of its own, and the kind of answer.
const refused = messages => messages.flatMap((message, index) => [["openRaw", `r${index}`], ["send", `r${index}`, message], ["refused", `r${index}`]]);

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
    name: "many bytes",
    over: both,
    steps: [["call", "a", "api.echo", { $bytes: 200000 }], ["call", "b", "api.sizeOfBytes", ref("a")], ["wait", "b"], ["release", "a", "b"]],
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
    name: "what an object keeps for itself",
    over: both,
    steps: [["call", "a", "api.secret"], ["call", "b", "api.#hidden"], ["set", "c", ref("api.#hidden")], ["fails", "a", "b", "c"], ["release", "a", "b"]],
  },
  {
    name: "blocks for a result",
    over: socket,
    steps: [["call", "a", "api.square", 3], ["settled", "a", "good"], ["heard", "good", 1], ["call", "b", "api.throwError"], ["settled", "b", "bad"], ["heard", "bad", 1], ["release", "a", "b"]],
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
    name: "a function of the client that takes its time",
    over: socket,
    steps: [
      ["call", "a", "api.callFunction", { $slow: 20 }, 3], ["wait", "a"], ["set", "slow", { $stub: { $slow: 20 } }], ["call", "b", "slow", 4], ["set", "object", { $stub: { deep: { slow: { $slow: 5 } } } }],
      ["call", "c", "object.deep.slow", 5], ["wait", "b", "c"], ["release", "a", "b", "c", "slow", "object"],
    ],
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
    name: "release an object that holds another one",
    over: socket,
    steps: [
      ["call", "keeper", "api.makeKeeper"], ["call", "a", "keeper.counter.increment", 1], ["set", "value", ref("keeper.counter.value")], ["call", "d", "keeper.counter.increment", 1], ["wait", "a", "value", "d", "keeper"], ["release", "a", "d", "keeper"], ["call", "b", "api.appended"], ["call", "c", "api.released"], ["wait", "b", "c"],
      ["release", "b", "c"],
    ],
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
    keptByNode: serverObjectKept,
    steps: [
      ["call", "numbers", "api.numbers", 3], ["call", "counter", "api.makeCounter", 0], ["set", "sums", { $mapped: ["numbers", "each", { $call: ["counter.increment", ref("each")] }] }], ["wait", "sums"],
      ["release", "sums", "numbers", "counter"],
    ],
  },
  {
    name: "map that passes an object on",
    over: socket,
    steps: [
      ["set", "sink", { $stub: { $log: "taken", answer: "thanks" } }], ["call", "entry", "api.counterInObject"], ["set", "a", { $mapped: ["entry", "each", { $call: ["sink", ref("each.counter")] }] }], ["wait", "a"],
      ["heard", "taken", 1], ["release", "a", "entry", "sink"], ["call", "b", "api.left"], ["wait", "b"], ["release", "b"],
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
    name: "only the last result is asked for",
    over: socket,
    steps: [
      ["defer", "later", { $dup: "api" }, 20], ["call", "counter", "later.makeCounter", 1], ["call", "a", "counter.increment", 2], ["wait", "a"], ["sent", "push"], ["sent", "pull"],
      ["set", "value", { $adopt: "counter.value" }], ["pause", 10], ["sent", "push"], ["wait", "value"], ["set", "again", ref("counter.value")], ["wait", "again"], ["sent", "push"], ["sent", "pull"],
      ["defer", "deferred", { $dup: "counter" }, 20], ["call", "b", "deferred.increment", 3], ["wait", "b"], ["sent", "pull"], ["set", "adopted", { $adopt: "counter" }], ["call", "c", "adopted.increment", 4], ["wait", "c"], ["sent", "pull"],
      ["release", "a", "b", "c", "adopted", "deferred", "later"],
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
    name: "the server writes faster than the client reads",
    over: socket,
    steps: [
      ["call", "a", "api.writeAtOnce", { $writable: "a", slow: 10 }, [0, 1, 2, 3, 4]], ["wait", "a"], ["heard", "a", 6], ["call", "b", "api.writeMuch", { $gated: "b", gate: "b" }, 40000, 20], ["call", "c", "api.written"], ["wait", "c"], ["heard", "b", 0],
      ["openGate", "b"], ["wait", "b"], ["heard", "b", 1], ["call", "d", "api.written"], ["wait", "d"], ["release", "a", "b", "c", "d"],
    ],
  },
  {
    name: "an error frees a writer that waits",
    over: socket,
    steps: [
      ["call", "a", "api.writeMuch", { $gated: "a", gate: "a", failAt: 2 }, 100000, 20], ["call", "b", "api.written"], ["wait", "b"], ["openGate", "a"], ["wait", "a"], ["call", "c", "api.written"], ["wait", "c"], ["release", "a", "b", "c"],
    ],
  },
  {
    name: "the server writes objects",
    over: socket,
    steps: [
      ["call", "a", "api.writeCounters", { $taking: "a" }, 2], ["wait", "a"], ["heard", "a", 3], ["call", "b", "api.left"], ["wait", "b"], ["call", "c", "api.writeCounters", { $taking: "c", failAt: 3 }, 100], ["wait", "c"], ["heard", "c", 2],
      ["call", "d", "api.left"], ["wait", "d"], ["call", "e", "api.writeUnsendable", { $writable: "e" }], ["wait", "e"], ["call", "f", "api.left"], ["wait", "f"], ["release", "a", "b", "c", "d", "e", "f"],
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
    name: "a blob for a function of the client",
    over: socket,
    steps: [["set", "same", { $stub: { $same: true } }], ["call", "a", "same", { $blob: "loopback content", type: "text/plain" }], ["wait", "a"], ["release", "a", "same"]],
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
  {
    name: "errors with values",
    over: both,
    steps: [
      ["call", "a", "api.throwWithValues"], ["call", "b", "api.throwMany"], ["call", "c", "api.throwWithOddities"], ["call", "d", "api.throwOnlyOddities"], ["call", "e", "api.oddErrorInObject"],
      ["wait", "a", "b", "c", "d", "e"], ["release", "a", "b", "c", "d", "e"],
    ],
  },
  {
    name: "errors that the server changes",
    over: socket,
    steps: [
      ["connect", "strict", "/strict"], ["call", "a", "strict.fail", "to replace"], ["call", "b", "strict.fail", "with a secret"], ["wait", "a", "b"], ["release", "a", "b"],
      ["openRaw", "raw", "/strict"], ["send", "raw", push("fail", "as it is"), ["pull", 1]], ["receive", "raw", 1], ["send", "raw", push("fail", "with a secret"), ["pull", 2]], ["receive", "raw", 1],
    ],
  },
  {
    name: "what cannot be sent",
    over: socket,
    steps: [
      ["call", "a", "api.unsendable"], ["call", "b", "api.cycle"], ["fails", "a", "b"], ["call", "c", "api.echo", { $unsendable: true }], ["call", "d", "api.echo", { $cycle: true }], ["fails", "c", "d"],
      ["call", "e", "api.count", { $counter: 1, log: "given back" }, { $unsendable: true }], ["fails", "e"], ["heard", "given back", 1], ["release", "a", "b", "c", "d", "e"],
    ],
  },
  {
    name: "a stub for something of the client",
    over: socket,
    steps: [
      ["set", "counter", { $stub: { $counter: 1, log: "x" } }], ["call", "a", "counter.increment", 2], ["set", "value", ref("counter.value")], ["set", "function", { $stub: { $increment: true } }], ["call", "b", "function", 3],
      ["set", "object", { $stub: { value: 42, list: [1, 2], counter: { $counter: 10, log: "x" }, function: { $increment: true }, stub: ref("api") } }],
      ["set", "c", ref("object.value")], ["set", "d", ref("object.list.1")], ["call", "e", "object.counter.increment", 1], ["call", "f", "object.function", 5], ["call", "g", "object.stub.square", 3], ["set", "h", ref("object.nothing")],
      ["set", "i", ref("object.nothing.more")], ["set", "j", { $mapped: ["object.list", "each", { it: ref("each") }] }], ["wait", "a", "value", "b", "c", "d", "e", "f", "g", "h", "i", "j"],
      ["release", "a", "b", "e", "f", "g", "j", "counter", "function"], ["heard", "x", 1],
    ],
  },
  {
    name: "a stub for something of the client is released",
    over: socket,
    steps: [
      ["set", "counter", { $stub: { $counter: 1, log: "x" } }], ["dup", "one", "counter"], ["dup", "two", "counter"], ["release", "counter", "one", "one"], ["pause", 10], ["heard", "x", 0], ["call", "a", "two.increment", 1], ["wait", "a"],
      ["release", "a", "two"], ["heard", "x", 1], ["set", "object", { $stub: { counter: { $counter: 1, log: "y" }, value: 42 } }], ["release", "object"], ["heard", "y", 1],
    ],
  },
  {
    name: "sets and maps for something of the client",
    over: socket,
    steps: [
      ["set", "first", { $stub: { $increment: true } }], ["call", "nine", "api.square", 3], ["call", "a", "first", { $set: [ref("nine")] }], ["call", "b", "first", { $map: [[ref("nine"), 1]] }], ["fails", "a", "b"],
      ["set", "same", { $stub: { $same: true } }], ["call", "c", "same", { $map: [["key", ref("nine")]] }], ["wait", "c"], ["set", "counter", { $stub: { $counter: 1, log: "x" } }],
      ["call", "d", "same", { $set: [ref("counter")] }], ["wait", "d"], ["call", "e", "same", { $map: [[ref("counter"), 1]] }], ["wait", "e"], ["release", "a", "b", "c", "d", "e", "nine", "counter", "first", "same"], ["heard", "x", 1],
    ],
  },
  {
    name: "an object as a key in a result",
    over: socket,
    steps: [["call", "a", "api.countersAsKeys"], ["wait", "a"], ["release", "a"], ["call", "b", "api.blobAsKey"], ["wait", "b"], ["release", "b"], ["call", "after", "api.released"], ["wait", "after"], ["release", "after"]],
  },
  {
    name: "a promise of the client that fails",
    over: socket,
    steps: [
      ["defer", "later", { $reject: "nope" }, 20], ["onBroken", "later", "broken"], ["call", "a", "later.increment", { $counter: 1, log: "x" }], ["call", "unused", "later.increment"], ["release", "unused"],
      ["set", "mapped", { $mapped: ["later", "each", { it: ref("each") }] }], ["release", "mapped"], ["call", "counter", "api.makeCounter", 1], ["set", "captured", { $mapped: ["later", "each", { $call: ["counter.increment", 1] }] }],
      ["wait", "a", "later", "captured"], ["heard", "broken", 1], ["heard", "x", 1], ["release", "a", "later", "captured", "counter"], ["call", "after", "api.released"], ["wait", "after"], ["release", "after"],
    ],
  },
  {
    name: "arguments of a call that fails here",
    over: socket,
    steps: [
      ["set", "fails", { $stub: { $throw: "no luck" } }], ["call", "a", "fails", { $counter: 1, log: "x" }], ["wait", "a"], ["set", "object", { $stub: { value: 5 } }], ["set", "given", { $stub: { $counter: 1, log: "y" } }],
      ["call", "b", "object.nothing", ref("given")], ["wait", "b"], ["heard", "x", 1], ["release", "a", "b", "given", "fails", "object"], ["heard", "y", 1],
    ],
  },
  {
    name: "a promise of the client for every kind of value",
    over: socket,
    steps: [
      ["defer", "counter", { $counter: 1, log: "x" }, 5], ["call", "a", "counter.increment", 2], ["defer", "stub", { $dup: "api" }, 5], ["call", "b", "stub.square", 3], ["defer", "plain", { list: [123] }, 5], ["set", "c", ref("plain.list.0")],
      ["wait", "a", "b", "c", "plain"], ["value", "v", "stub"], ["call", "d", "v.square", 4], ["call", "e", "stub.incrementCounter", { $counter: 1, log: "x" }, 2], ["wait", "d", "e"], ["release", "a", "b", "d", "e", "stub", "plain", "counter"], ["heard", "x", 2],
    ],
  },
  {
    name: "a promise of the client that is released early",
    over: socket,
    steps: [
      ["defer", "unused", { $counter: 1, log: "x" }, 10], ["release", "unused"], ["heard", "x", 1], ["defer", "later", { $counter: 1, log: "y" }, 10], ["call", "a", "later.increment", 2], ["release", "later"], ["wait", "a"], ["release", "a"], ["heard", "y", 1],
    ],
  },
  {
    name: "promises through a program in the middle",
    over: socket,
    steps: [
      ["connect", "other"], ["call", "middle", "api.giveBack", ref("other")], ["call", "nine", "api.square", 3], ["call", "a", "middle.it.square", ref("nine")], ["wait", "a"],
      ["defer", "later", { $counter: 4, log: "x" }, 30], ["call", "b", "middle.it.incrementCounter", ref("later"), 2], ["wait", "b"], ["release", "later"], ["heard", "x", 1],
      ["call", "slow", "api.later", 4, 40], ["call", "c", "middle.it.square", ref("slow")], ["release", "slow"], ["wait", "c"], ["call", "counter", "other.makeCounter", 4], ["call", "d", "middle.it.incrementCounter", ref("counter"), 2], ["wait", "d"],
      ["release", "a", "b", "c", "d", "nine", "counter", "middle"],
    ],
  },
  {
    name: "who hears that the connection breaks",
    over: socket,
    ends: true,
    steps: [
      ["call", "one", "api.makeCounter", 1], ["wait", "one"], ["onBroken", "one", "dup"], ["dup", "two", "one"], ["release", "one"],
      ["call", "last", "api.makeCounter", 1], ["wait", "last"], ["onBroken", "api", "main", "last"], ["onBroken", "last", "last"], ["drop"], ["heard", "main", 1], ["heard", "last", 1], ["heard", "dup", 1], ["onBroken", "two", "after"], ["heard", "after", 1],
    ],
  },
  {
    name: "arguments of calls after the connection broke",
    over: socket,
    ends: true,
    steps: [
      ["call", "first", "api.square", 1], ["wait", "first"],
      ["defer", "later", { $dup: "api" }, 60], ["call", "a", "later.echo", { $counter: 1, log: "a" }], ["onBroken", "api", "broken"], ["drop"], ["heard", "broken", 1], ["wait", "a"],
      ["heard", "a", 1], ["set", "given", { $stub: { $counter: 1, log: "b" } }], ["set", "b", { $mapped: ["later.settings", "each", { $call: ["given.increment", 1] }] }], ["wait", "b"], ["release", "b", "given"], ["heard", "b", 1],
    ],
  },
  {
    name: "the server writes, and the connection breaks",
    over: socket,
    ends: true,
    steps: [["call", "a", "api.writeAndWait", { $writable: "a" }], ["heard", "a", 1], ["drop"], ["heard", "a", 2], ["wait", "a"]],
  },
  {
    name: "the server ends the session",
    over: socket,
    ends: true,
    steps: [["connect", "strict", "/strict"], ["onBroken", "strict", "broken"], ["call", "a", "strict.echo", wire(["bigint", "12345"])], ["wait", "a"], ["heard", "broken", 1], ["call", "b", "api.square", 2], ["wait", "b"]],
  },
  {
    name: "messages of a call",
    over: socket,
    steps: [
      ["openRaw", "raw"], ["send", "raw", push("square", 3), ["pull", 1]], ["receive", "raw", 1], ["send", "raw", push("throwError"), ["pull", 2]], ["receive", "raw", 1], ["send", "raw", push("throwWithProperties"), ["pull", 3]], ["receive", "raw", 1],
      ["send", "raw", push("typedNumbers"), ["pull", 4]], ["receive", "raw", 1], ["send", "raw", push("echo", ["bytes", "SGVsbG89"]), ["pull", 5]], ["receive", "raw", 1], ["send", "raw", push("echo", ["bytes", "AQIDBAU="]), ["pull", 6]], ["receive", "raw", 1],
      ["send", "raw", push("echo", [[["error", "TypeError", "three"], ["error", "TypeError", "four", "a stack"], ["error", "Error", "odd", null, { name: "x", message: "y", code: 2 }]]]), ["pull", 7]], ["receive", "raw", 1],
      ["send", "raw", push("makeCounter", 1), ["pull", 8]], ["receive", "raw", 1], ["send", "raw", ["release", 8, 1], ["release", -1, 1], push("released"), ["pull", 9]], ["receive", "raw", 1],
      ["send", "raw", ["push", ["bigint", "0"]], ["pull", 10]], ["receive", "raw", 1],
    ],
  },
  {
    name: "the reason of a close frame",
    over: socket,
    steps: [
      ["openRaw", "short"], ["send", "short", ["abort", ["error", "Error", "enough"]]], ["closed", "short"], ["openRaw", "long"], ["send", "long", ["abort", ["error", "Error", { $repeat: ["é", 100] }]]], ["closed", "long"],
    ],
  },
  {
    name: "messages of a stream",
    over: socket,
    steps: [
      ["openRaw", "raw"], ["send", "raw", push("writeTo", ["writable", -1], [["x"]]), ["pull", 1]], ["receive", "raw", 1], ["send", "raw", ["resolve", 1, null]], ["receive", "raw", 1], ["send", "raw", ["resolve", 2, null]], ["receive", "raw", 2],
      ["openRaw", "odd"], ["send", "odd", push("makeWritable"), ["pull", 1]], ["receive", "odd", 1], ["send", "odd", ["push", ["pipeline", -1, ["not", "a", "method"], [["export", -1]]]], ["pull", 2]], ["receive", "odd", 2],
      ["openRaw", "blob"], ["send", "blob", push("blob", "hello", "text/plain"), ["pull", 1]], ["receive", "blob", 2],
    ],
  },
  {
    name: "damaged messages",
    over: socket,
    steps: refused([
      '{"unclosed": ', '["push",["unknown_type","param"]]', '["push",["date"]]', '["push",["error"]]', '["push",["map",[[1]]]]', '["push",["map",[1]]]', '["push",["bytes","AA","Int16Array"]]', '["push",["bytes","AAAA","Float32Array"]]',
      '["push",["bytes","SGVsbG8","invalidUint8Array"]]', '["push",["bytes","SGVsbG8",123]]', '["push",["blob"]]', '["push",["blob","text/plain"]]', '["push",["blob",123,["readable",0]]]', '["push",["blob","text/plain",["readable",0],"extra"]]',
      '["push",["error","Error","msg",null,"text"]]', '["push",["error","Error","msg",null,[1,2]]]', '["push",["error","Error","msg",null,null]]', push("echo", ["set", [["pipeline", 0, ["settings"]]]]), push("echo", ["map", [[["pipeline", 0, ["settings"]], 1]]]),
    ]),
  },
  {
    name: "limits of every session",
    over: socket,
    steps: [
      ["openRaw", "fine"], ["send", "fine", push("count", ["bigint", { $repeat: ["9", 16384] }]), ["pull", 1]], ["receive", "fine", 1], ["send", "fine", push("count", nested(254, 1, [["$"]])), ["pull", 2]], ["receive", "fine", 1],
      ["send", "fine", ["push", nested(64, 1, ["pipeline", 0, ["count"], ["$"]])], ["pull", 3]], ["receive", "fine", 1],
      ["openRaw", "digits"], ["send", "digits", ["push", ["bigint", { $repeat: ["9", 16385] }]]], ["receive", "digits", 1], ["openRaw", "deep"], ["send", "deep", ["push", nested(256, 1, [["$"]])]], ["receive", "deep", 1],
      ["openRaw", "argument"], ["send", "argument", push("count", nested(255, 1, [["$"]]))], ["receive", "argument", 1],
    ],
  },
  {
    name: "limits of one session",
    over: socket,
    steps: [
      ["openRaw", "fine", "/strict"], ["send", "fine", push("echo", ["bigint", "1234"]), ["pull", 1]], ["receive", "fine", 1], ["send", "fine", push("echo", ["bigint", "-123"]), ["pull", 2]], ["receive", "fine", 1],
      ["openRaw", "digits", "/strict"], ["send", "digits", ["push", ["bigint", "12345"]]], ["receive", "digits", 1], ["openRaw", "minus", "/strict"], ["send", "minus", ["push", ["bigint", "-1234"]]], ["receive", "minus", 1],
      ["openRaw", "deep", "/strict"], ["send", "deep", ["push", nested(10, 1, [["$"]])]], ["receive", "deep", 1], ["openRaw", "calls", "/strict"], ["send", "calls", ["push", nested(8, 1, ["pipeline", 0, ["count"], ["$"]])]], ["receive", "calls", 1],
      ["openRaw", "long", "/strict"], ["send", "long", ["push", { $repeat: ["a", 300] }]], ["receive", "long", 1],
    ],
  },
  {
    name: "only POST",
    over: socket,
    steps: [["status", "GET"], ["status", "PUT"], ["status", "DELETE"]],
  },
];
