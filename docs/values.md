# Values

A value is copied when a call is made. What you change later in your object does not reach the other side. A value that cannot be sent is an error where the call is made, and the error names its class.

`CapnWeb serialize:` and `CapnWeb deserialize:` convert a value without a session:

```smalltalk
CapnWeb serialize: { 1. 'two'. nil }.          "'[[1,""two"",null]]'"
CapnWeb deserialize: '[[1,"two",null]]'.       "#(1 'two' nil)"
```

## From JavaScript to Pharo, and back

| JavaScript | Arrives in Pharo as | Send it with |
| --- | --- | --- |
| `null` | `nil` | `nil` |
| `undefined` | `CwUndefined default` | the same |
| `true`, `false` | `true`, `false` | the same |
| number | `Integer` if it is a whole number up to 2^53 - 1, otherwise `Float` | the same |
| `Infinity`, `-Infinity`, `NaN` | `Float infinity`, `Float infinity negated`, `Float nan` | the same |
| `bigint` | `Integer` beyond 2^53 - 1, otherwise `CwBigInt` | the same |
| string | `String` | any `String` or `Symbol` |
| `Date` | `DateAndTime` in UTC, or `CwInvalidDate default` | `DateAndTime` |
| `Uint8Array` | `ByteArray` | the same |
| `ArrayBuffer`, `DataView`, the other typed arrays | `CwTypedArray` | the same |
| array | `Array` | any `SequenceableCollection`, such as an `OrderedCollection` or an `Interval` |
| plain object | `CwRecord`, an `OrderedDictionary` with strings as keys | any `Dictionary` whose keys are strings or symbols |
| `Set` | `CwSet` | `CwSet` or `Set` |
| `Map` | `CwMap` | `CwMap` |
| `Error` and its subclasses | `CwError` | `CwError`, see [errors](objects.md#errors) |
| `RegExp` | `CwRegExp` | the same |
| `URL` | `CwUrl` | `CwUrl` or `ZnUrl` |
| `Headers` | `CwHeaders` | `CwHeaders` or `ZnHeaders` |
| `Request` | `CwRequest` | `CwRequest` or `ZnRequest` |
| `Response` | `CwResponse` | `CwResponse` or `ZnResponse` |
| `Blob` | `CwBlob` | the same, see [streams and blobs](streams.md) |
| `ReadableStream`, `WritableStream` | `CwReadableStream`, `CwWritableStream` | the same |
| function | `CwStub` | a block |
| object of a class that extends `RpcTarget` | `CwStub` | an object whose class [exposes methods](objects.md) |

## Choices

- **`undefined` is not `nil`.** The two are different on the wire, and a program in the middle must not change one into the other. A JavaScript function that returns nothing answers `CwUndefined default`. To give your method one behaviour for both, compare with it, or test `isNil` first.
- **A small bigint stays one.** JavaScript does not mix `5n` and `5`. So `5n` arrives as a `CwBigInt`, and goes back as `5n`. Ask it for `asInteger`. A Pharo integer beyond 2^53 - 1 is always sent as a bigint, because a JavaScript number would lose digits.
- **`3.0` comes back as `3`.** JSON and JavaScript have only one kind of number.
- **A date keeps its milliseconds.** What is below a millisecond is lost, and so is the offset of the time zone. JavaScript has neither.
- **A regular expression only holds its source and its flags.** The expressions of Pharo have another syntax, and a wrong match is worse than none.
- **A typed array keeps the name of its class** with its bytes. `elements` answers the numbers. What you change in its bytes changes no copy of it.
- **A set that arrives is a `CwSet`.** A `Set` of Pharo would merge two arrays with equal elements, which are two elements in JavaScript. `asSet` converts it.
- **A `CwMap` compares its keys as JavaScript does.** A text is compared by its characters and a number by its value, but an array, a date or another object only by identity. `5` and `5n` are two keys. So `at:` with another array finds nothing. `asDictionary` answers a dictionary of Pharo, where equal keys are one. `includes:` of a `CwSet` compares in the same way.
- **A URL keeps its exact text.** `ZnUrl` would decode it and write it in another way. `asZnUrl` converts it.
- **An object that arrives is a `CwRecord`.** It is an `OrderedDictionary`, and equal to any other one with the same entries. Only the hash of its keys is another one, see [security](security.md#keys-with-the-same-hash).
- **Names of JavaScript, such as `constructor`, are plain keys in a dictionary.** The JavaScript library drops them, because they are dangerous there.

## What cannot be sent

These are errors, and never a silent loss: `Fraction`, `ScaledDecimal`, `Character`, `Text`, `Date`, `Time`, `Duration`, `Association`, `Bag`, `Point`, `RxMatcher`, a class, a dictionary with other keys than strings, a value that contains itself, and any object whose class exposes nothing. Convert them first, for example with `asFloat`, `asString` or `asDateAndTime`.

A Pharo stream cannot be sent as it is either: say in which direction it goes, with `CwReadableStream on:` or `CwWritableStream on:`.

A promise or a blob cannot be an element of a set or the key of a map, because its value comes later. Wait for the promise first.
