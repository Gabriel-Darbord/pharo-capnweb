# Differences from the JavaScript library

## The version

This library speaks the protocol of the npm package [`capnweb` 0.13.1](https://www.npmjs.com/package/capnweb/v/0.13.1), as [protocol.mdx](https://github.com/cloudflare/capnweb/blob/cf9c192b36bb9a09ce7bb7adb8919c74582c798c/packages/docs/src/content/docs/reference/protocol.mdx) describes it at commit `cf9c192`. The protocol is young and still grows, and a session does not say which version it speaks. So use a version of the JavaScript library near this one.

The package and that commit are not quite the same. Every source file is equal, except `src/rpc.ts`. There the commit has one more correction: the release of a stub also takes back its `onRpcBroken()` callbacks. The messages do not change. This library does the same as the commit.

## Left out

- **`MessagePort`**, which connects two windows or workers of one browser.
- **Types that exist only in Cloudflare Workers**, such as service stubs.
- **Encoding levels**, with which a transport of JavaScript carries values that are not text.
- **`Request` with a `signal`**, and the settings of a request that mean something only to a browser. They are kept, and Zinc does not use them.
- **Finalization.** A stub that is garbage is not released. The end of the session releases it.
- **`OPTIONS` requests** of the browser, see [sessions](sessions.md#the-server).

## Not the same

### Calls

- A stub takes `call:with:`, `/` and `value:`, and not the name of a remote method. [Objects](objects.md#call-stubs) says why.
- An argument that cannot be sent is an error where the call is made, also when the stub is for an object of the same image.
- `CwStub on:` copies a value. A stub inside it keeps its own reference. In JavaScript the new stub takes it over.
- A blob in a set, or as the key of a map, is refused for a local stub too. JavaScript accepts it there, and refuses it when it is sent.
- The JavaScript library sends the index in `stub.list[0]` as the text `"0"`, and no server takes a text as an index: the result is `undefined`, also between two programs of Node. Use `map()` in a page, or a method that answers one element. In Pharo, `stub / 'list' / 0` sends a number, which works with both.
- A wrong count in `release` and an unknown number end the session.
- If the session ends, calls that wait for their turn are dropped, and are not made any more. The end of an HTTP request drops none, unless they take longer than `batchTimeout`.
- [Limits](security.md#limits) that the JavaScript library does not have end a session, or a call. One of them is the number of values in one message.

### Batches

- In a batch, a server that waits for the client gets an error at once. Between two programs of Node such a batch never answers.
- Streams and blobs go through a batch, in both directions. Between two programs of Node, a blob as an argument never arrives there, and one in a result is an error.

### `map`

- After a `map` with a captured stub, a client of the JavaScript library keeps one reference too many until the session ends. This library does not.

### Streams

- If a chunk cannot be written, `whenAborted:` runs. JavaScript does not call `abort()` after a failed `write()`.
- A stub in a chunk that comes to the block of `CwWritableStream do:` is released when the block ends.
- A `WritableStream` that a method got and did not close is aborted when the method returns.

### Values

- Names such as `toString` and `constructor` stay in dictionaries and in the properties of an error. An error with an unknown class keeps its name. JavaScript drops the former, and turns the latter into `Error`.
- The half of a character, which a string of JavaScript can hold, becomes U+FFFD where the text is written as bytes: in a stream, in a body, and in the reason of a closed WebSocket. JavaScript does the same.
- The settings of a request must be plain JSON. This library refuses anything else in them where the call is made. JavaScript sends what `JSON.stringify` makes of them.
- [Values](values.md#choices) has the rest.
