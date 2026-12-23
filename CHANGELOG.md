# Changelog

## Unreleased

The first version. It speaks the protocol of the npm package `capnweb` 0.13.1.

### Added

- **Values**: every expression of the protocol that has a meaning in Pharo, read and written. A value that cannot be sent is an error that names its class.
- **Sessions in both directions**, with stubs, promises, and calls on results that have not arrived yet.
- **Exposed methods**, chosen one by one with the pragmas `capnwebCall:`, `capnwebProperty:` and `capnwebRelease`.
- **HTTP in one exchange**: `CapnWeb batch:do:` for the client, `CwServerDelegate` for a server of Zinc.
- **WebSocket**: `CapnWeb connect:` for the client, and the same `CwServerDelegate` for the server.
- **`map:`**: a block that the other side repeats for each element of a result.
- **Streams and blobs**: `CwReadableStream`, `CwWritableStream` and `CwBlob`.
- **Limits** on messages, references, calls, work, memory and time, in `CwLimits`.
- **`CwExample`**: a small server with a page, and examples of a client.
