# What the tests of the reference cover here

`interop/coverage.mjs --write` writes this page from `interop/coverage-list.mjs`, and CI checks that it is up to date.

These are all the tests of [index.test.ts](https://github.com/cloudflare/capnweb/blob/cf9c192b36bb9a09ce7bb7adb8919c74582c798c/__tests__/index.test.ts), [limits.test.ts](https://github.com/cloudflare/capnweb/blob/cf9c192b36bb9a09ce7bb7adb8919c74582c798c/__tests__/limits.test.ts) and [flow-control.test.ts](https://github.com/cloudflare/capnweb/blob/cf9c192b36bb9a09ce7bb7adb8919c74582c798c/__tests__/flow-control.test.ts) of the JavaScript library, at the commit that this library is checked against. Of 269 tests, 242 are covered and 27 are left out with a reason.

- **108 tests have a scenario.** A name in plain words is a scenario of [scenarios.mjs](../interop/scenarios.mjs). It runs with Node and Node, Node and Pharo, Pharo and Node, and Pharo and Pharo, and the outcomes must be the same.
- **134 tests have only a test in Pharo.** They look at what a program on the other side cannot see: the messages, a stub for a local object, the order of callbacks. Or they need a damaged message, or a network that stops at the right moment.
- The groups "HTTP requests" and "WebSockets" also run unchanged against a server of Pharo.

## simple serialization

| Test of the reference | Here |
| --- | --- |
| can serialize | `CwReferenceVectorsTest>>testReadAndWriteAgain`<br>`CwReferenceVectorsTest>>testCount`<br>values |
| can deserialize | `CwReferenceVectorsTest>>testReadAndWriteAgain`<br>values |
| throws an error if the value can't be serialized | `CwValueTest>>testRefuseWhatPharoCannotSay` |
| throws an error for circular references | `CwValueTest>>testCycleIsAnError` |
| can serialize complex nested structures | `CwValueTest>>testSequences`<br>`CwValueTest>>testDictionaries`<br>values |
| throws errors for malformed deserialization data | `CwValueTest>>testUnknownInstructions`<br>`CwJsonTest>>testRefuseInvalidText` |
| can serialize large Uint8Array without stack overflow | `CwValueTest>>testLargeBytes` |
| correctly serializes Uint8Array with trailing byte value 61 | `CwValueTest>>testLargeBytes` |
| strips base64 padding from serialized bytes | `CwValueTest>>testBytes` |
| can serialize Uint8Array as legacy bytes without a type marker | `CwValueTest>>testBytes`<br>values |
| can serialize Node.js Buffer as bytes | **Left out.** `Buffer` is a class of Node. In Pharo there is only `ByteArray`. |
| can serialize ArrayBuffer as bytes with an ArrayBuffer marker | `CwValueTest>>testTypedArrays`<br>values |
| can serialize typed array views as bytes with type markers | `CwValueTest>>testTypedArrayElements`<br>values |
| serializes multi-byte numbers in little-endian wire order | `CwValueTest>>testTypedArrayElements` |
| can swap each multi-byte element's byte order | **Left out.** It tests a helper for machines that keep the high byte first. `CwTypedArray` reads the bytes in the order of the protocol on every machine. |
| rejects byte lengths that are misaligned for typed arrays | `CwValueTest>>testWrongTypedArrays` |
| throws for unknown bytes type markers | `CwValueTest>>testWrongTypedArrays` |
| preserves Invalid Date values through serialization | `CwValueTest>>testDates`<br>values |

## blob serialization

| Test of the reference | Here |
| --- | --- |
| rejects malformed blob wire values | `CwValueTest>>testBlobNeedsASession` |
| throws when serializing Blob without an RPC session | `CwValueTest>>testBlobNeedsASession` |

## error serialization

| Test of the reference | Here |
| --- | --- |
| preserves dynamically-attached own properties | `CwErrorSendingTest>>testPropertiesArrive`<br>errors |
| preserves class-field properties on Error subclasses | `CwErrorSendingTest>>testPropertiesArrive`<br>errors |
| preserves built-in subclass identity when extras are present | `CwErrorSendingTest>>testPropertiesArrive`<br>errors |
| emits the legacy 3-element form when there are no extras | `CwValueTest>>testErrors` |
| emits 5 elements with null stack when extras are present but stack is absent | `CwValueTest>>testErrorKeepsItsProperties` |
| round-trips nested supported types inside props | `CwErrorSendingTest>>testPropertiesOfEveryKind`<br>errors |
| is decodable by a legacy 4-element decoder (new sender -> old receiver) | `CwValueTest>>testErrorKeepsItsProperties` |
| decodes legacy 3- and 4-element forms (old sender -> new receiver) | `CwValueTest>>testErrorsOfOlderPeers` |
| throws when decoding an error with a malformed props bag | `CwValueTest>>testMalformedErrors` |
| round-trips Error.cause | `CwErrorSendingTest>>testPropertiesArrive`<br>errors |
| round-trips a primitive cause | `CwValueTest>>testErrorWithErrors` |
| round-trips AggregateError.errors with inner subclass identity | `CwValueTest>>testErrorWithErrors` |
| silently drops properties whose values cannot be serialized | `CwValueTest>>testErrorKeepsItsProperties` |
| silently drops cyclic property values | `CwErrorSendingTest>>testPropertiesOfEveryKind` |
| never throws even when every extra property is unsupported | `CwErrorSendingTest>>testPropertyWithAnObjectIsLeftOut`<br>`CwErrorSendingTest>>testPropertiesOfEveryKind` |

## Outside of the groups

| Test of the reference | Here |
| --- | --- |
| propagates async send failures from string transports | `CwBatchTest>>testCallAfterTheRequestFails`<br>`CwWebSocketTest>>testConnectionBreaks` |
| propagates synchronous send failures from string transports | **Left out.** A transport of Pharo writes in a process of its own, so `send:` itself cannot fail. The loss of the connection is reported later, and that is covered. |
| propagates synchronous send failures from custom-encoding transports | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |

## local stub

| Test of the reference | Here |
| --- | --- |
| supports wrapping an RpcTarget | `CwContainerTest>>testLocalStub` |
| supports wrapping a function | `CwLocalStubTest>>testBlock` |
| supports wrapping an async function | `CwLocalStubTest>>testBlock` |
| supports wrapping an arbitrary object | `CwLocalStubTest>>testDictionary` |
| supports wrapping an object with nested stubs | `CwLocalStubTest>>testDictionary` |
| supports wrapping an object with nested RpcTargets | `CwLocalStubTest>>testDictionary` |
| supports wrapping an object with nested functions | `CwLocalStubTest>>testDictionary` |
| supports wrapping an object with nested async functions | `CwLocalStubTest>>testDictionary` |
| supports wrapping an RpcTarget with nested stubs | an object behind a property |
| supports wrapping an RpcTarget with nested RpcTargets | an object behind a property |
| returns undefined when accessing nonexistent properties | `CwLocalStubTest>>testNothingAtAName`<br>unknown names<br>properties |
| exposes only prototype properties for RpcTarget, not instance properties | `CwInterfaceTest>>testNothingOfAnOrdinaryClass`<br>`CwAttackTest>>testAttacks` |
| does not expose private methods starting with # | `CwInterfaceTest>>testNothingOfAnOrdinaryClass`<br>`CwAttackTest>>testAttacks` |
| supports map() on nulls | `CwMapTest>>testNullAndUndefined`<br>map over something else |
| supports map() on arrays | `CwMapTest>>testLocalValue` |
| supports nested map() | `CwMapTest>>testNested`<br>map inside of map |
| overrides toString() to at least specify the type | `CwLocalStubTest>>testPrintString` |

## stub disposal

| Test of the reference | Here |
| --- | --- |
| disposes nested stubs and RpcTargets when wrapping an object | `CwLocalStubTest>>testReleaseOfADictionary` |
| only calls RpcTarget disposer when wrapping an RpcTarget with nested stubs | `CwLocalStubTest>>testReleaseOfAnObjectLeavesItsStubs` |
| only disposes RpcTarget when all dups are disposed | `CwLocalStubTest>>testReleaseOfDups` |
| makes disposal idempotent - duplicate dispose calls don't affect refcount | `CwLocalStubTest>>testReleaseOfDups` |

## basic rpc

| Test of the reference | Here |
| --- | --- |
| supports calls | calls |
| supports throwing errors | errors |
| preserves own properties on thrown errors over RPC | errors |
| preserves Error.cause on thrown errors over RPC | errors |
| round-trips heavyweight-but-supported types attached to errors | `CwErrorSendingTest>>testPropertiesOfEveryKind` |
| silently drops stub-valued error properties without leaking capabilities | `CwErrorSendingTest>>testPropertyWithAnObjectIsLeftOut` |
| drops the whole error property when a stub is nested inside an unserializable value | `CwErrorSendingTest>>testPropertyIsLeftOutAsAWhole` |
| supports .then(), .catch(), and .finally() on RPC promises | `CwCallTest>>testOnSuccessAndOnFailure` |
| throws error when trying to send non-serializable argument | `CwCallTest>>testArgumentThatCannotBeSent` |
| throws error when trying to return non-serializable result | `CwCallTest>>testResultThatCannotBeSent` |
| does not expose common Object properties on RpcTarget | inherited names<br>`CwAttackTest>>testAttacks` |
| does not expose common Object properties on RpcTarget | inherited names |
| supports passing async functions | a function of the client |

## capability-passing

| Test of the reference | Here |
| --- | --- |
| supports returning an RpcTarget | an object that the client waits for |
| supports passing a stub back over the connection | a stub that goes back to its owner<br>the main object as an argument |
| supports three-party capability passing | three parties<br>an object of another server that comes back |
| supports proxying | a stub of another server that this one keeps<br>a function that calls another server<br>`CwPassingTest>>testMainObjectThatIsAStubOfAnotherSession` |

## promise pipelining

| Test of the reference | Here |
| --- | --- |
| supports passing a promise in arguments | a result as an argument |
| supports calling a promise | an object of the server<br>a call on a result |
| supports returning a promise | the main object as an argument |
| propagates errors to pipelined calls | errors reach the calls that depend on them |
| propagates errors to argument-pipelined calls | errors reach the calls that depend on them |
| doesn't create spurious unhandled rejections | a result that nobody waits for<br>`CwWebSocketTest>>testNobodyListens` |
| doesn't create an unhandled rejection when a call taking a promise fails | `CwLocalStubTest>>testArgumentsOfACallThatFails`<br>a promise that the client makes as an argument |

## promises and Blobs inside a Set

| Test of the reference | Here |
| --- | --- |
| rejects a promise sent inside a Set | sets and maps<br>`CwContainerTest>>testPromiseInASet` |
| rejects a promise in a Set passed to a local stub | `CwContainerTest>>testPromiseInASetForALocalStub` |
| rejects a Blob sent inside a Set | sets and maps<br>`CwContainerTest>>testBlobInASet` |
| rejects a Blob in a Set returned to the caller | sets and maps |
| rejects a Set containing a Blob in plain serialize() | `CwContainerTest>>testBlobInASetForALocalStub` |
| accepts a Blob in a Set passed to a local stub | **Left out.** Here a call on an object of the same image keeps the rules of a call that is sent, and gives the same error. So nothing changes when the object moves to the other side. |
| accepts a promise nested inside a Set element | sets and maps<br>`CwContainerTest>>testPromiseInsideAnElementOfASet` |
| accepts a stub sent inside a Set | sets and maps<br>`CwContainerTest>>testStubInASet` |
| accepts a stub pointing back at the peer inside a Set | sets and maps |
| accepts a stub in a Set returned to the caller | sets and maps |
| accepts a stub in a Set passed to a local stub | `CwContainerTest>>testStubInASetForALocalStub` |
| rejects a promise arriving inside a Set from a peer | `CwContainerTest>>testPromiseThatArrivesInASet` |

## promises, Blobs, and stubs inside a Map

| Test of the reference | Here |
| --- | --- |
| substitutes a promise sent as a Map value | sets and maps<br>`CwContainerTest>>testPromisesAsValuesOfAMap` |
| substitutes multiple promise values at their own positions | sets and maps<br>`CwContainerTest>>testPromisesAsValuesOfAMap` |
| leaves no residue when a promise is nested inside a Map key or value | sets and maps<br>`CwContainerTest>>testPromisesAsValuesOfAMap` |
| substitutes Blobs in Map values returned to the caller | sets and maps |
| substitutes promise values in a Map passed to a local stub | `CwContainerTest>>testPromiseInASetForALocalStub` |
| rejects a promise sent as a Map key | sets and maps<br>`CwContainerTest>>testPromiseAsAKeyOfAMap` |
| rejects a promise key in a Map passed to a local stub | `CwContainerTest>>testPromiseInASetForALocalStub` |
| rejects a Blob sent as a Map key | sets and maps |
| rejects a Blob key in a Map returned to the caller | `CwContainerTest>>testBlobAsAKeyInAResult` |
| rejects a Map with a Blob key in plain serialize() | `CwContainerTest>>testBlobInASetForALocalStub` |
| accepts a Blob key in a Map passed to a local stub | **Left out.** Here a call on an object of the same image keeps the rules of a call that is sent, and gives the same error. So nothing changes when the object moves to the other side. |
| accepts a stub sent as a Map key | sets and maps |
| accepts a stub pointing back at the peer as a Map key | sets and maps |
| accepts a stub as a Map key returned to the caller | `CwContainerTest>>testStubAsAKeyInAResult` |
| accepts a stub as a Map key passed to a local stub | `CwContainerTest>>testStubInASetForALocalStub` |
| rejects a promise arriving as a Map key from a peer | `CwContainerTest>>testPromiseThatArrivesAsAKeyOfAMap` |

## map() over RPC

| Test of the reference | Here |
| --- | --- |
| supports map() on nulls | map over something else |
| supports map() on arrays | map over an array<br>map with a captured object |
| supports nested map() | map inside of map |
| releases a stub passed in a call made by the callback | `CwMapTest>>testStubPassedByTheBlockIsReleased` |

## stub disposal over RPC

| Test of the reference | Here |
| --- | --- |
| disposes remote RpcTarget when stub is disposed | release an object of the server |
| disposes a returned RpcTarget for every time it appears in a result | release an object that is twice in a result |
| disposes RpcTarget that was passed in params | an object of the client |
| dupes RpcTarget that was passed in params if it has a dup() method | **Left out.** An object of Pharo is never copied for a call, whatever messages it understands. It hears of each release, and can count them. |
| only disposes remote target when all RPC dups are disposed | release every reference |
| makes RPC disposal idempotent | release every reference |
| disposes targets automatically on disconnect | the connection breaks<br>`CwReleaseTest>>testEverythingIsReleasedWhenTheConnectionIsLost` |
| shuts down the connection if the main capability is disposed | the client leaves |

## e-order

| Test of the reference | Here |
| --- | --- |
| maintains e-order for concurrent calls on single stub | calls in order |
| maintains e-order for promise-pipelined calls | calls in order on a result that comes late |

## error serialization

| Test of the reference | Here |
| --- | --- |
| hides the stack by default | errors<br>`CwErrorSendingTest>>testNoStackByDefault` |
| hides the stack by default with structured clone transports | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| reveals the stack if the callback returns the error | `CwErrorSendingTest>>testStackIfTheBlockAnswersTheError` |
| allows errors to be rewritten | `CwErrorSendingTest>>testErrorIsReplaced` |
| sends own properties from the rewritten error, not the original | `CwErrorSendingTest>>testErrorIsReplaced` |
| respects in-place mutation by onSendError to scrub heavy properties | `CwErrorSendingTest>>testBlockTakesAPropertyAway` |

## onRpcBroken

| Test of the reference | Here |
| --- | --- |
| signals when the connection is lost | the connection breaks<br>`CwBrokenTest>>testOrderWhenTheConnectionIsLost` |
| does not call back for capabilities disposed before the connection is lost | `CwBrokenTest>>testNothingAfterTheRelease` |
| calls back for a capability disposed by an earlier callback | `CwBrokenTest>>testReleaseByAnEarlierBlock` |
| callbacks are retained by dups | `CwBrokenTest>>testDupKeepsTheBlock` |
| calls back for a parameter stub only if a dup outlives the call | `CwBrokenTest>>testArgumentThatOutlivesTheCall` |
| calls back for callbacks registered while the session is aborting | `CwBrokenTest>>testBlockGivenAfterTheEnd` |
| calls back for a capability disposed while the session is aborting | `CwBrokenTest>>testReleaseByAnEarlierBlock` |

## PromiseStubHook

| Test of the reference | Here |
| --- | --- |
| disposes copied call arguments when the backing promise rejects | `CwLocalStubTest>>testArgumentsOfACallThatFails` |
| disposes copied stream arguments when the backing promise rejects | `CwLocalStubTest>>testArgumentsOfACallThatFails` |
| delivers a call initiated before disposal | `CwLocalStubTest>>testCallBeforeTheRelease` |
| disposes copied call arguments when the destination hook is broken | `CwLocalStubTest>>testArgumentsOfACallThatFails` |
| disposes copied stream arguments when the destination hook is broken | `CwWritableStreamTest>>testReleasedStreamReleasesItsArguments` |
| disposes copied call arguments when the local call path fails | `CwLocalStubTest>>testArgumentsOfACallThatFails` |
| disposes map captures when the destination hook is broken | `CwLocalStubTest>>testCapturesOfAMapThatFails` |
| leaves call args ownership with a resolved callee whose call() throws synchronously | **Left out.** It tests how the classes of the JavaScript library share their work, with a class made for the test. Nothing of it can be seen from outside. |
| leaves stream args ownership with a resolved callee whose call() throws synchronously | **Left out.** It tests how the classes of the JavaScript library share their work, with a class made for the test. Nothing of it can be seen from outside. |
| default stream() disposes the result hook when pull() throws synchronously | **Left out.** It tests how the classes of the JavaScript library share their work, with a class made for the test. Nothing of it can be seen from outside. |

## RpcImportHook argument disposal

| Test of the reference | Here |
| --- | --- |
| call() disposes owned args when argument serialization fails | `CwLocalStubTest>>testArgumentsThatCannotBeSent` |
| stream() disposes owned args when argument serialization fails | `CwWritableStreamTest>>testChunkThatCannotBeSent` |
| stream() disposes owned args once the call is sent | `CwWritableStreamTest>>testStubInChunk` |

## forwarding calls to a stub from another session

| Test of the reference | Here |
| --- | --- |
| releases a forwarded stub once the callee releases it | a stub of another server that this one keeps |
| forwards a pipelined argument | `CwPassingTest>>testPromisesThroughAProgramInTheMiddle` |
| forwards a promise exported by the caller | `CwPassingTest>>testPromisesThroughAProgramInTheMiddle` |
| doesn't reject a forwarded promise that the near session released while pending | `CwPassingTest>>testPromisesThroughAProgramInTheMiddle` |
| doesn't reject a forwarded promise that came from another session | `CwPassingTest>>testPromisesThroughAProgramInTheMiddle` |

## constructing RpcPromise from a promise

| Test of the reference | Here |
| --- | --- |
| pipelines through a pending promise without pulling the resolution | `CwLocalStubTest>>testOnlyTheLastResultIsFetched` |
| queues calls made before resolution and delivers them in order | a promise that the client makes<br>`CwLocalStubTest>>testCallsWaitForTheResult` |
| accepts a promise for a target, a remote stub, or a plain value | `CwLocalStubTest>>testResultsOfEveryKind` |
| awaiting the RpcPromise yields the resolution | `CwLocalStubTest>>testResultsOfEveryKind` |
| reports rejection to queued calls, await, and onRpcBroken | `CwLocalStubTest>>testRejection` |
| does not report an unhandled rejection for an unused promise | `CwLocalStubTest>>testRejection` |
| does not report an unhandled rejection for a disposed, unawaited queued call | `CwLocalStubTest>>testRejection` |
| does not report an unhandled rejection for a disposed, unawaited map() result | `CwLocalStubTest>>testRejection` |
| releases a stub passed in a call made through the promise | `CwLocalStubTest>>testStubAsAnArgumentThroughAPromise` |
| disposes the eventual target when disposed before resolution | `CwLocalStubTest>>testReleaseBeforeTheResult` |
| delivers a call initiated before disposal | `CwLocalStubTest>>testCallBeforeTheRelease` |
| keeps an adopted RpcPromise lazy | `CwLocalStubTest>>testOnlyTheLastResultIsFetched` |
| transmits nothing when constructed from a remote property promise | `CwLocalStubTest>>testPropertyIsReadWhenItIsNeeded` |
| does not invoke a local getter when constructed from a property promise | **Left out.** In Pharo nobody makes a promise out of another promise: a `CwPromise` is used as it is. |
| consumes the source when adopting an existing RpcPromise | **Left out.** In Pharo nobody makes a promise out of another promise: a `CwPromise` is used as it is. |
| stays lazy when a deferred promise is resolved with dup() | `CwLocalStubTest>>testOnlyTheLastResultIsFetched` |
| preserves brokenness of a bare stub it was constructed from | **Left out.** In Pharo nobody makes a promise out of a stub: a `CwStub` is used as it is. |
| keeps disposal idempotent when constructed from a bare stub | **Left out.** In Pharo nobody makes a promise out of a stub: a `CwStub` is used as it is. |
| resolves when awaited after construction from a bare local stub | **Left out.** In Pharo nobody makes a promise out of a stub: a `CwStub` is used as it is. |

## HTTP requests

| Test of the reference | Here |
| --- | --- |
| can perform a batch HTTP request | calls<br>an object of the server<br>`CwBatchTest>>testDependentCallsTakeOneRequest` |
| rejects non-POST requests with 405 | `CwServerDelegateTest>>testOnlyPost` |

## WebSockets

| Test of the reference | Here |
| --- | --- |
| can open a WebSocket connection | calls<br>a function of the client<br>`CwWebSocketTest>>testCallbacks` |

## MessagePorts

| Test of the reference | Here |
| --- | --- |
| can communicate over MessageChannel | **Left out.** `MessagePort` is out of scope: it connects two windows or workers of one browser. |
| handles errors correctly | **Left out.** `MessagePort` is out of scope: it connects two windows or workers of one browser. |
| sends close signal when server stub is disposed | **Left out.** `MessagePort` is out of scope: it connects two windows or workers of one browser. |
| sends only the bytes a view covers, not the rest of its backing buffer | **Left out.** `MessagePort` is out of scope: it connects two windows or workers of one browser. |

## WritableStream over RPC

| Test of the reference | Here |
| --- | --- |
| can send a WritableStream and receive writes | the server writes |
| supports complex chunk types | the server writes<br>`CwWritableStreamTest>>testWriteOtherValues` |
| propagates write errors back | a chunk that cannot be written |
| aborts stream on disconnect without close | `CwWritableStreamTest>>testDisconnect` |
| handles abort() from receiver | the server stops writing |
| can send WritableStream in nested object | the server writes |
| handles multiple concurrent writes efficiently | `CwWritableStreamTest>>testSlowBlock` |
| applies backpressure when window fills up | `CwWritableStreamTest>>testWriterWaits` |
| applies backpressure when custom transport omits stream message size (jsonCompatible) | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| applies backpressure when custom transport omits stream message size (structuredClonable) | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| uses the size reported by a custom transport's send() for flow control | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| uses stream messages instead of push+pull+release | `CwWritableStreamTest>>testMessages` |
| unblocks a backpressure-blocked write when an in-flight write errors | `CwWritableStreamTest>>testErrorFreesTheWriter` |

## WritableStream stub argument disposal

| Test of the reference | Here |
| --- | --- |
| disposes copied call arguments when a WritableStream call is invalid | `CwWritableStreamTest>>testInvalidCallReleasesItsArguments` |
| disposes copied call arguments when the WritableStream stub was disposed | `CwWritableStreamTest>>testReleasedStreamReleasesItsArguments` |

## transport encoding levels

| Test of the reference | Here |
| --- | --- |
| round-trips native types over a jsonCompatible transport | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| round-trips native types over a jsonCompatibleWithBytes transport | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| round-trips native types over a structuredClonable transport | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |
| aborts the receive loop when the transport is aborted | **Left out.** Messages here are always text. The encoding levels are for transports of JavaScript that carry its values as they are. |

## ReadableStream over RPC

| Test of the reference | Here |
| --- | --- |
| can send a ReadableStream and read all chunks | a stream of the client |
| can return a ReadableStream from an RPC call | a stream of the server |
| can send ReadableStream in nested object | streams of the client in other places |
| can send ReadableStream in nested object (partial read) | streams of the client in other places |
| supports complex chunk types | chunks of every kind |
| propagates stream errors to the reader | a stream of the client that fails<br>a stream of the server that fails |
| handles many chunks | many chunks |
| can send both ReadableStream and WritableStream in same message | the server reads and writes |
| cancels a ReadableStream in a result when the whole result is disposed | a stream of the server that nobody reads<br>`CwReadableStreamTest>>testReleasedResultCancelsTheSource` |
| can send an RpcTarget as a stream chunk and call methods on it | a stream of objects |
| can return a ReadableStream containing RpcTargets and call methods on chunks | a stream of objects |
| can send multiple RpcTargets as stream chunks | a stream of objects |
| can return a ReadableStream through a stub forwarded from another session | a stream from another server |
| can send a ReadableStream through a stub forwarded from another session | a stream to another server |
| can send a ReadableStream in a call made through a pending RpcPromise | a promise that the client makes |
| can send a Request with a body in a call made through a pending RpcPromise | a request through a promise of the client |
| refuses to copy a ReadableStream out of a result that was already delivered | a stream is delivered only once |

## Fetch API types over RPC

| Test of the reference | Here |
| --- | --- |
| can send Headers over RPC | requests and responses |
| can send Request with body over RPC | requests and responses |
| can send Response with body over RPC | requests and responses |
| can send Request without body over RPC | requests and responses |
| can send Response without body over RPC | requests and responses |

## Blob over RPC

| Test of the reference | Here |
| --- | --- |
| can send and receive a binary Blob | blobs |
| preserves Blob MIME type | blobs |
| can send an empty Blob | blobs |
| can send a Blob as part of a compound return value | blobs |
| can send multiple Blobs in the same call | blobs |
| can receive an array of Blobs in one return value | blobs |
| round-trips a Blob with no MIME type | blobs |
| preserves every possible byte value through the pipe | blobs |
| can send a large Blob over RPC | blobs |
| can pass a Blob through a local (loopback) stub | `CwBlobTest>>testLocalStub` |
| disposing a result containing a Blob does not throw | a blob that nobody waits for<br>`CwBlobTest>>testReleaseUnread` |
| is encoded as a readable pipe on the wire | `CwBlobTest>>testMessages` |

## deserialization and transport correctness

| Test of the reference | Here |
| --- | --- |
| does not let serialized error properties override Object.prototype members | `CwValueTest>>testErrorWithNamesOfJavaScript` |
| does not let an error type name resolve to an Object.prototype member (type confusion) | `CwValueTest>>testErrorWithNamesOfJavaScript` |
| delivers the unwrapped abort reason to onRpcBroken (not the payload wrapper) | `CwBrokenTest>>testReasonOfAnAbort` |
| truncates an over-long WebSocket close reason on a code-point boundary | `CwWebSocketTest>>testReasonIsCutBetweenCharacters` |

## settled import references

| Test of the reference | Here |
| --- | --- |
| does not cite a released import id after the reference has settled | a result that arrived is used again |
| does not cite a released import id via a property of a settled reference | a result that arrived is used again |
| still releases settled imports by id | calls<br>`CwCallTest>>testMessagesOfACall` |

## bigint deserialization limits (limits.test.ts)

| Test of the reference | Here |
| --- | --- |
| accepts a decimal bigint at the default digit limit | `CwValueTest>>testBigIntLimit` |
| rejects a bigint over the default digit limit | `CwAttackTest>>testAttacks` |
| round-trips bigints through the decimal wire format | `CwAttackTest>>testDefaultLimits`<br>`CwValueTest>>testLargeIntegers` |
| accepts decimal bigint strings | `CwValueTest>>testLargeIntegers`<br>`CwValueTest>>testSmallBigIntKeepsItsKind` |
| honors a per-session override of maxBigIntDigits | `CwAttackTest>>testLimitsOfOneSession` |

## message depth limits (limits.test.ts)

| Test of the reference | Here |
| --- | --- |
| accepts nesting just under the default depth limit | `CwValueTest>>testDepthLimit` |
| rejects nesting over the default depth limit | `CwValueTest>>testDepthLimit`<br>`CwAttackTest>>testAttacks` |
| honors a per-session override of maxDepth | `CwAttackTest>>testLimitsOfOneSession` |
| does not reset depth across nested call arguments | `CwAttackTest>>testLimitsOfOneSession`<br>`CwAttackTest>>testAttacks` |
| accepts nested call arguments within the default depth limit | `CwAttackTest>>testNestingThatIsAllowed` |
| accepts near-limit call arguments that the default sender can serialize | `CwAttackTest>>testNestingThatIsAllowed` |

## message size limits (limits.test.ts)

| Test of the reference | Here |
| --- | --- |
| aborts the session on a message over the size limit | `CwAttackTest>>testMessageThatIsTooLong` |
| does not abort on a message under the size limit | `CwAttackTest>>testMessageThatIsTooLong` |

## limits backwards compatibility (limits.test.ts)

| Test of the reference | Here |
| --- | --- |
| DEFAULT_LIMITS has the documented values | `CwAttackTest>>testDefaultLimits` |
| standalone deserialize round-trips normal values unchanged with no config | `CwReferenceVectorsTest>>testReadAndWriteAgain` |
| a session constructed with no options behaves exactly as before | `CwAttackTest>>testDefaultLimits` |
| a session constructed with an empty options object behaves identically | `CwAttackTest>>testDefaultLimits` |

## FlowController (flow-control.test.ts)

| Test of the reference | Here |
| --- | --- |
| blocks when window is full | `CwFlowControllerTest>>testBlocksWhenTheWindowIsFull` |
| unblocks after ack frees space | `CwFlowControllerTest>>testGoesOnAfterAnAnswer` |
| window grows during startup | `CwFlowControllerTest>>testWindowGrowsAtTheStart` |
| exits startup after window growth plateaus | `CwFlowControllerTest>>testStartEnds` |
| steady-state window converges near BDP | `CwFlowControllerTest>>testWindowSettlesAboveWhatTheLineHolds` |
| window does not shrink when app-limited | `CwFlowControllerTest>>testWindowStaysWhenLittleIsWritten` |
| window shrinks when pipe bandwidth decreases | `CwFlowControllerTest>>testWindowShrinksWhenTheLineGetsSlower` |
| onError restores bytesInFlight without changing window | `CwFlowControllerTest>>testFailedWriteLeavesTheWindow` |
| growth collar limits window increase to growthFactor per RTT | `CwFlowControllerTest>>testWindowAtMostDoublesInARoundTrip` |
| minimum window is enforced | `CwFlowControllerTest>>testWindowHasAMinimum` |
