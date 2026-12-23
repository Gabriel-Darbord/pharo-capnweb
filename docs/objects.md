# Objects

## Expose methods

A method is reachable from outside only if it has a pragma, which also gives its name for the other side:

```smalltalk
Counter >> increment: anInteger
	<capnwebCall: 'increment'>
	^ value := value + (anInteger ifNil: [ 1 ])

Counter >> value
	<capnwebProperty: 'value'>
	^ value

Counter >> goAway
	<capnwebRelease>
	file close
```

- `capnwebCall:` is a method that is called with arguments. A missing argument is `nil`, and arguments that are too many are dropped.
- `capnwebProperty:` is a property that is read without arguments. If its value holds a stub, the object keeps that stub, and each reader gets a reference of its own. So answer a stub that the object holds. A method that makes a new stub each time should be a call, because a call gives its stub to the caller for good.
- `capnwebRelease` runs when the other side has released its last reference to the object. An object that was passed twice hears of it twice. The main object hears of it at the end of each session.

`(CwInterface of: Counter) names` lists what a class exposes. [Security](security.md) says why nothing else can be reached.

An object with such methods can be an argument, a result, or a part of one. So can a block, which is a function for the other side. It stays in its image, and the other side gets a stub.

A method that answers its own receiver, as a method without `^` does, answers `undefined`. To give the receiver, answer `CwStub on: self`.

## Call stubs

```smalltalk
api call: 'square' with: 7.                     "a promise"
api call: 'add' withArguments: #( 1 2 3 4 ).
callback value: 3.                              "a stub for a function"
api / 'settings' / 'sizes' / 0.                 "a property, and an element by its index from 0"
```

A stub looks like the call that it makes, on purpose. It does not take `api square: 7`. A selector of Pharo does not say which name it means in JavaScript. And a message that Pharo itself sends to every object, such as `printString`, must never go over the network.

`CwStub on: anObject` answers a stub for an object of this image. It behaves as a stub of the other side does.

## Promises

Every call answers a `CwPromise` at once.

```smalltalk
promise wait.                                   "the result, or its error is signalled"
promise wait: 2 seconds.
promise onSuccessDo: [ :result | ... ]; onFailureDo: [ :error | ... ].
CwPromise waitAll: { one. another }.
```

**You need no `wait` between two calls.** A promise is a stub too: call it, read its properties, or pass it as an argument. These two calls go out together, and take one round trip:

```smalltalk
user := api call: 'getUser' with: 42.
photo := api call: 'photoOf' with: user / 'id'.
```

The calls on one stub are made in the order in which you made them, also when its result comes late. There is no such promise for calls on two different stubs.

An exposed method runs one at a time for each session. While it waits for a promise, the other calls go on. A method that is busy for long can answer a promise, so that the others do not stand behind it:

```smalltalk
report
	<capnwebCall: 'report'>
	^ CwPromise do: [ self computeForAMinute ]
```

`CwResolver` makes a promise whose result comes from somewhere else.

## Release

A stub holds an object on the other side until it is released. Pharo does not say when nobody needs a stub any more, so do it yourself:

```smalltalk
counter release.
counter releaseAfter: [ :each | (each call: 'increment') wait ].
```

- `CapnWeb connect:do:` and `batch:do:` release everything at the end of the block.
- The end of a session releases everything, on both sides.
- `release` on a promise also releases the stubs in its result.
- **A stub that comes as an argument** is released when the method returns. Keep `aStub dup` if you need it longer, and release the copy later.
- **A stub that a method answers** belongs to the caller from then on.
- `dup` answers another stub for the same object, to be released on its own.
- `CwStub on: aValue` copies the value, as a call does with its arguments. A stub inside the value keeps its own reference, and needs its own release.

`onBroken:` runs a block when a stub can no longer be used, because the connection was lost or because the promise failed.

## `map:`

`map:` makes calls for each element of a result that has not arrived yet, in the same round trip:

```smalltalk
(api call: 'getUser' with: 1) / 'friends' map: [ :id |
	(api call: 'getUser' with: id) / 'profile' / 'name' ].
```

The block runs once, at once, with a promise for an element that does not exist yet. The library writes down its calls, and the other side repeats them for each element. So the block can call, read properties, build arrays and dictionaries, and use `map:` again. It cannot wait for a result, and it cannot decide something by one: `ifTrue:` on a promise is an error. The answer for `null` or `undefined` is the same value, and for anything that is not an array it is the block's answer for that one value.

## Errors

A `CwError` that an exposed method signals reaches the caller with its `name`, its message and its `properties`:

```smalltalk
CwError rangeError: 'The amount must be positive'.
(CwError name: 'NotFound' message: 'No such user')
	propertyAt: 'id' put: 42;
	signal
```

JavaScript knows only its own names, such as `TypeError`. It turns any other one into `Error`. A property that cannot be sent is left out.

**Every other Pharo error is "Internal error" for the caller**, without its class, its message or its stack. On this side, the Transcript shows it. `CwOptions` changes this:

```smalltalk
CwOptions new
	revealErrors: true;                           "class, message and stack go out: only while you develop"
	onInternalError: [ :exception | ... ];        "instead of the Transcript"
	onSendError: [ :error | ... ]                 "answer the error to send in its place, or nil"
```

An error of the other side is signalled by `wait` as a `CwError`.
