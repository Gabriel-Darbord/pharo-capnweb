# Sessions

A session is one conversation between two programs. It is either one HTTP request, or a WebSocket.

## One HTTP request

```smalltalk
CapnWeb batch: 'http://localhost:8080/api' do: [ :api |
	| user |
	user := api call: 'getUser' with: 1.
	{ user / 'profile' / 'name'. user / 'friends' } ]
```

The calls of the block are collected, and go out in one POST request. The value of `batch:do:` is the value of the block, with each promise in it replaced by its result.

- The request goes out at the end of the block, or when the block waits for a result. After that, nothing can be called any more: a batch has one exchange.
- A result that nobody asked for is not sent. Ask with `fetch` if the block does not answer it. The call itself is made in any case. The answer does not wait until it is at its end, only until it had its turn.
- A block that makes no call sends no request. Neither does a block that fails before it waits.
- When the HTTP request itself fails, this is an error in any case.
- The server can call an object of the client only without waiting for the answer. If it waits, this is an error at once, because no second exchange will come.
- A stream or a blob is sent whole, in the one request or in its answer.

## WebSocket

```smalltalk
api := CapnWeb connect: 'ws://localhost:8080/api'.
(api call: 'countTo' with: 3 with: [ :number | number traceCr ]) wait.
api release
```

The session stays open, and both sides can call each other. The end of the block of `connect:do:`, or the release of the main object, closes it.

`CapnWeb connect:main:options:` also offers an object of the client, which the server can call. The server gets it with `whenConnected:`.

When the connection breaks, every promise that still waits fails, `onBroken:` runs, and both sides forget the objects of the other one. The library does not connect again by itself: the objects of the old session are gone, and only the application knows how to get new ones.

A silent connection is tested with a ping. `maxSilence` of [the limits](security.md#limits) says when.

## The server

`CwServerDelegate` is a delegate for a server of Zinc. It answers both kinds of sessions at the same address:

```smalltalk
"The same object for everybody"
(ZnServer startOn: 8080) delegate: (CwServerDelegate main: Calculator new).

"An object for each session, made from the request that opens it"
CwServerDelegate mainFrom: [ :request | self accountOf: request ].

"Next to pages"
delegate := ZnDefaultServerDelegate new.
delegate map: 'api' to: (CwServerDelegate main: Calculator new).
```

With `mainFrom:` an object that depends on who asks needs no check in each method: who has the object may use it.

- `options:` takes a `CwOptions`, with the limits and what happens with errors.
- `allowOrigin:` lets the pages of another site call. See [security](security.md#pages-of-other-sites).
- `sessions` answers the open sessions, and `close` ends them. The session of an HTTP request stays open after the answer if a call still runs whose result nobody asked for, but not longer than `batchTimeout`. `ZnServer stop` does not end a WebSocket that is open, so send `close` too.

Two settings of `ZnServer` matter for a public server. `maximumEntitySize` limits the size of an HTTP request. `maximumNumberOfConcurrentConnections` limits the connections, and each open WebSocket takes one.

A request with the content type of a form gets status 415, because Zinc takes a form apart before the delegate sees it. To try the server with `curl`, add `-H 'Content-Type: text/plain'`.

The delegate does not answer `OPTIONS` requests. The POST request of the JavaScript library needs none, unless the page adds headers of its own.

## Processes

The calls of one session run one at a time, and different sessions run at the same time. So an object that several sessions share needs the same care as any object that several processes use.

A call that takes longer than `callTimeout` is ended. `ensure:` blocks run.
