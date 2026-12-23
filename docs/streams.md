# Streams and blobs

A stream carries any number of values, one after the other, without ever holding all of them in memory. A chunk is any value that a call can send.

## Send a stream

```smalltalk
api call: 'store' with: (CwReadableStream on: 'photo.jpg' asFileReference binaryReadStream).
api call: 'sum' with: (CwReadableStream chunks: (1 to: 1000)).
api call: 'sum' with: (CwReadableStream chunksFrom: (Generator on: [ :out | ... out nextPut: 1 ... ]))
```

`on:` reads bytes or characters from a Pharo stream, and closes it at the end. The elements of `chunks:` and `chunksFrom:` are the chunks. A process of its own reads the stream, as fast as the other side takes the chunks. A stream can be sent once, and belongs to the library from then on.

If a `Generator` fails, the error takes the place of the last chunk before it, because a generator is always one element ahead.

When the reader is gone, or the session ends, the library closes the stream. The block of a `Generator` then ends at an element, and its `ensure:` blocks run. If it computes for more than a second without one, it is stopped where it is.

## Read a stream

A `ReadableStream` that arrives is a `CwReadableStream`:

```smalltalk
sum: aStream
	<capnwebCall: 'sum'>
	| sum |
	sum := 0.
	aStream do: [ :each | sum := sum + each ].
	^ sum
```

`next` and `atEnd` wait for a chunk, and `bytes` reads everything. When the stream breaks, they signal its error. A reader who stops early says `cancel`. A stub in a chunk belongs to the reader, who releases it. If the reader never got the chunk, the library releases the stub.

A stream that came as an argument is released when the method returns, unless somebody started to read it. A block or method whose last value is the stream answers it, and so sends it back: answer `nil` instead.

## Let the other side write

```smalltalk
file := 'copy.jpg' asFileReference binaryWriteStream.
(api call: 'download' with: 'photo.jpg' with: (CwWritableStream on: file)) wait.

CwWritableStream
	do: [ :chunk | ... ]
	whenClosed: [ ... ]
	whenAborted: [ :error | ... ]
```

Exactly one of the last two blocks runs. The second one runs if the writer gave up, if the connection was lost, or if a chunk could not be written. A stub in a chunk is released when the block of `do:` ends, and `dup` keeps it.

A `WritableStream` that arrives is a `CwWritableStream` too:

```smalltalk
download: aName into: aStream
	<capnwebCall: 'download'>
	aStream nextPut: 'a chunk'; nextPut: #[ 1 2 3 ]; close
```

`nextPut:` waits only if too much is on its way. So an error over there is signalled by a later `nextPut:`, or by `close`, which waits until everything has arrived. `flush` waits too, and leaves the stream open. `abort:` ends it without the rest, and chunks that are still on their way may be lost: send `flush` first if they matter. A stream that the method did not close is aborted when it returns.

The number of bytes that may be on their way grows and shrinks with the speed of the connection, by the same rules as in the JavaScript library.

## Blobs

A `CwBlob` holds bytes and a media type. It is in memory as a whole, on both sides. Use a stream for more than that.

```smalltalk
CwBlob type: 'image/png' bytes: aByteArray
```

## Memory

Everything that a peer makes this side keep counts against `maxWaitingBytes`: chunks that nobody reads, messages that it does not take, blobs that are not complete, results that it does not give back. Beyond that limit the session ends. See [security](security.md#limits).

A result that holds a stream or a stub, and that you do not use, needs a `release` of its promise. Otherwise it waits until the end of the session.

In a session over one HTTP request there is no other side that could say "slower". Everything is written at once, and the request waits for the end of the streams.
