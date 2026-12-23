# Cap'n Web for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-capnweb/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-capnweb/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

[Cap'n Web](https://github.com/cloudflare/capnweb) lets programs call each other's objects over HTTP and WebSocket. This is Cap'n Web for Pharo, client and server. A web page or a Node program calls the methods of Pharo objects, and Pharo calls theirs.

- **Objects go by reference, in both directions.** An argument or a result can be an object or a function that stays where it is. The other side gets a stub, and calls it.
- **A call can use a result that has not arrived yet.** So several calls that depend on each other take one HTTP request.
- **Nothing is reachable unless its class says so**, method by method. Limits protect the image from a hostile peer.

It speaks the protocol of the npm package `capnweb` 0.13.1, and [is checked against it](docs/development.md).

## Load

```smalltalk
Metacello new
	baseline: 'CapnWeb';
	repository: 'github://Gabriel-Darbord/pharo-capnweb:main/src';
	load.
```

This also loads the WebSocket package of [Zinc](https://github.com/svenvc/zinc), at a fixed commit. Pharo has the rest of Zinc already. Nothing here needs Node.

## A page that calls Pharo

The package has a small address book to try. This starts its server, for this machine only:

```smalltalk
server := CwExample startOn: 8080.
```

Now open <http://localhost:8080/page>. The page has this script:

```js
import { newHttpBatchRpcSession, newWebSocketRpcSession }
  from "https://cdn.jsdelivr.net/npm/capnweb@0.13.1/dist/index.js";

const show = (id, text) => document.getElementById(id).textContent = text;

// Each call needs a result of the one before, and still there is one HTTP request.
const batch = newHttpBatchRpcSession("/api");
const ada = batch.getUser(1);
const friends = ada.friends.map(id => batch.getUser(id).profile.name);
const [name, names] = await Promise.all([ada.profile.name, friends]);
show("name", name);
show("friends", `knows ${names.join(" and ")}`);

// Pharo calls a function of this page.
const api = newWebSocketRpcSession(`ws://${location.host}/api`);
await api.countTo(10, number => show("count", `Pharo counts: ${number}`));
```

In Pharo, a pragma gives a method to the other side, under the name of your choice:

```smalltalk
CwExample >> getUser: anInteger
	<capnwebCall: 'getUser'>
	^ users detect: [ :each | (each at: 'id') = anInteger ]

CwExample >> countTo: anInteger with: aStub
	<capnwebCall: 'countTo'>
	1 to: (anInteger min: 100) do: [ :each | (aStub value: each) wait ].
	^ 'done'
```

Your own object needs one line for its server:

```smalltalk
(ZnServer startOn: 8081) delegate: (CwServerDelegate main: MyObject new).
```

## Pharo as the client

The server can be Pharo, Node, or any other that speaks the protocol. `getUser(1).profile.name` looks like this:

```smalltalk
"One HTTP request, although the second call needs the first."
CapnWeb batch: 'http://localhost:8080/api' do: [ :api |
	| ada friend |
	ada := api call: 'getUser' with: 1.
	friend := api call: 'getUser' with: ada / 'friends' / 0.
	{ ada / 'profile' / 'name'. friend / 'profile' / 'name' } ].
"#('Ada' 'Alan')"

"A WebSocket that stays open until the end of the block."
CapnWeb connect: 'ws://localhost:8080/api' do: [ :api |
	(api call: 'makeCounter') releaseAfter: [ :counter |
		(counter call: 'increment' with: 5) wait ] ].
"5"
```

`wait` waits for a result. `onSuccessDo:` and `onFailureDo:` take blocks instead. There are more examples on the class side of `CwExample`.

## What it does not cover

- **`MessagePort` is out of scope.** It connects two windows or workers of one browser. The types that exist only in Cloudflare Workers are out of scope too.
- **Memory is released by hand**, or at the end of a block or of the session. Pharo does not tell the other side when a stub is garbage.
- **Only text messages.** The encoding levels of the JavaScript library are for its own transports.
- **HTTPS and logins** are the work of the server around it: `CwServerDelegate mainFrom:` gets the request, with its headers and cookies.

[Differences](docs/differences.md) has the full list, with the behaviours that are not the same as in JavaScript.

## Documentation

- [Values](docs/values.md): what each type becomes on the other side.
- [Objects](docs/objects.md): expose methods, call stubs and promises, release them, `map:`, errors.
- [Sessions](docs/sessions.md): HTTP in one exchange, WebSocket, the server in Zinc.
- [Streams and blobs](docs/streams.md).
- [Security](docs/security.md): what a peer can reach, and the limits.
- [Differences](docs/differences.md): the version, what is left out, and what is not the same.
- [Development](docs/development.md): the tests, and the checks against the JavaScript library.
- [Changelog](CHANGELOG.md).

## Other projects

**A plain JSON-RPC call is often enough.** If every call takes plain values and answers plain values, and no call needs the result of another, use [JRPC](https://github.com/Evref-BL/JRPC). Many languages and tools speak JSON-RPC. Cap'n Web is worth its extra concepts when objects, callbacks or streams cross the network, or when many small calls that depend on each other would take many round trips.

| Project | What it is good for |
| --- | --- |
| [JRPC](https://github.com/Evref-BL/JRPC) | JSON-RPC in Pharo: calls with plain values, without references to objects. |
| [PharoLink](https://github.com/feenkcom/PharoLink), [JSLink](https://github.com/feenkcom/JSLink) | Drive a whole runtime that you trust, by evaluating code in its language. |
| [Seamless](https://github.com/pharo-ide/Seamless) | Work with the objects of another Pharo image, as TelePharo does. |
| [RemoteServiceReplication](https://github.com/GemTalk/RemoteServiceReplication) | Connect Smalltalk systems with each other, and replicate objects between them. |

Cap'n Web in other languages: [TypeScript](https://github.com/cloudflare/capnweb), the reference, and [Go](https://github.com/flaticols/capnweb-go), [Python](https://github.com/abilian/py-capnweb), [Rust](https://github.com/currentspace/capn-rs) and [C++](https://github.com/nnevatie/capnwebcpp).

## License

[MIT](LICENSE). The protocol and the test table `SERIALIZE_TEST_CASES` come from [cloudflare/capnweb](https://github.com/cloudflare/capnweb), which is under the MIT license too.
