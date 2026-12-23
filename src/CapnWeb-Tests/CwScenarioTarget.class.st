"
I am the object that the scenarios call. `ScenarioTarget`, in `interop/target.mjs`, is the same in JavaScript: a change here needs one there. Every session gets an object of its own.

`made` counts the counters that I gave away, and `released` those that the other side gave back. `list` keeps what `append:` got, and `held` is a stub that outlives the call that brought it. `written` counts the chunks that `writeMuch` has begun.
"
Class {
	#name : 'CwScenarioTarget',
	#superclass : 'Object',
	#instVars : [
		'released',
		'list',
		'held',
		'made',
		'written'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'streams' }
CwScenarioTarget >> abort: aCwWritableStream because: aString [

	<capnwebCall: 'abort'>
	aCwWritableStream
		nextPut: 'first';
		flush;
		abort: (CwError message: aString).
	^ 'aborted'
]

{ #category : 'order' }
CwScenarioTarget >> append: anObject [

	<capnwebCall: 'append'>
	list add: anObject.
	^ list size
]

{ #category : 'order' }
CwScenarioTarget >> appended [

	<capnwebCall: 'appended'>
	^ list asArray
]

{ #category : 'blobs' }
CwScenarioTarget >> blob: aString type: anotherString [

	<capnwebCall: 'blob'>
	^ CwBlob type: anotherString bytes: aString utf8Encoded
]

{ #category : 'blobs' }
CwScenarioTarget >> blobAsKey [

	<capnwebCall: 'blobAsKey'>
	^ CwMap withAll: { ((self blob: 'no' type: '') -> 1) }
]

{ #category : 'blobs' }
CwScenarioTarget >> blobInObject [

	<capnwebCall: 'blobInObject'>
	^ OrderedDictionary newFromPairs: {
			  'name'.
			  'test.txt'.
			  'blob'.
			  (self blob: 'file content' type: 'text/plain').
			  'size'.
			  12 }
]

{ #category : 'blobs' }
CwScenarioTarget >> blobInSet [

	<capnwebCall: 'blobInSet'>
	^ CwSet with: (self blob: 'no' type: '')
]

{ #category : 'blobs' }
CwScenarioTarget >> blobs [

	<capnwebCall: 'blobs'>
	^ #( 'first' 'second' 'third' ) collect: [ :each | self blob: each type: 'text/plain' ]
]

{ #category : 'streams' }
CwScenarioTarget >> brokenStream [

	<capnwebCall: 'brokenStream'>
	^ CwReadableStream chunksFrom: (Generator on: [ :out |
				   out
					   nextPut: 'ok';
					   nextPut: 'fine'.
				   CwError signal: 'Stream failed' ])
]

{ #category : 'callbacks' }
CwScenarioTarget >> callFunction: aCwStub times: anInteger [

	<capnwebCall: 'callTimes'>
	^ (1 to: anInteger) collect: [ :each | (aCwStub value: each) wait ]
]

{ #category : 'callbacks' }
CwScenarioTarget >> callFunction: aCwStub with: anObject [

	<capnwebCall: 'callFunction'>
	^ { ('result' -> (aCwStub value: anObject) wait) } asDictionary
]

{ #category : 'callbacks' }
CwScenarioTarget >> callHeldWith: anObject [

	<capnwebCall: 'callHeld'>
	^ held value: anObject
]

{ #category : 'callbacks' }
CwScenarioTarget >> callMethodHeldWith: anObject [

	<capnwebCall: 'callMethodHeld'>
	^ held call: 'increment' with: anObject
]

{ #category : 'objects' }
CwScenarioTarget >> callSquare: aCwStub with: aNumber [

	<capnwebCall: 'callSquare'>
	^ { ('result' -> (aCwStub call: 'square' with: aNumber)) } asDictionary
]

{ #category : 'streams' }
CwScenarioTarget >> copy: aCwReadableStream to: aCwWritableStream [

	<capnwebCall: 'copy'>
	aCwReadableStream do: [ :each | aCwWritableStream nextPut: 'copy of ' , each ].
	aCwWritableStream close.
	^ 'copied'
]

{ #category : 'values' }
CwScenarioTarget >> count: first with: second with: third [
	"How many of my arguments are there."

	<capnwebCall: 'count'>
	^ {
		  first.
		  second.
		  third } count: [ :each | each isNotNil ]
]

{ #category : 'order' }
CwScenarioTarget >> counter: anInteger after: milliseconds [

	<capnwebCall: 'counterLater'>
	^ CwPromise do: [
			  milliseconds milliSeconds wait.
			  self makeCounter: anInteger ]
]

{ #category : 'objects' }
CwScenarioTarget >> counterInObject [

	<capnwebCall: 'counterInObject'>
	^ OrderedDictionary newFromPairs: {
			  'counter'.
			  (self makeCounter: 1) }
]

{ #category : 'objects' }
CwScenarioTarget >> countersAsKeys [

	<capnwebCall: 'countersAsKeys'>
	^ CwMap withAll: { ((self makeCounter: 5) -> 1) }
]

{ #category : 'values' }
CwScenarioTarget >> cycle [

	<capnwebCall: 'cycle'>
	| cycle |
	cycle := OrderedDictionary new.
	^ cycle
		  at: 'self' put: cycle;
		  yourself
]

{ #category : 'values' }
CwScenarioTarget >> echo: anObject [

	<capnwebCall: 'echo'>
	^ anObject
]

{ #category : 'streams' }
CwScenarioTarget >> errorOf: aCwReadableStream [
	"How many chunks come before the error is a matter of time."

	<capnwebCall: 'errorOf'>
	^ [
		  aCwReadableStream upToEnd.
		  'no error' ]
		  on: CwError
		  do: [ :error | error messageText ]
]

{ #category : 'errors' }
CwScenarioTarget >> fail: aString [

	<capnwebCall: 'fail'>
	(CwError message: aString)
		propertyAt: 'code' put: 'E_ORIGINAL';
		propertyAt: 'secret' put: 'swordfish';
		stack: 'here';
		signal
]

{ #category : 'objects' }
CwScenarioTarget >> giveBack: aCwStub [

	<capnwebCall: 'giveBack'>
	^ { ('it' -> aCwStub dup) } asDictionary
]

{ #category : 'fetch' }
CwScenarioTarget >> headerOf: aCwHeaders named: aString [

	<capnwebCall: 'headerOf'>
	^ aCwHeaders at: aString ifAbsent: [ nil ]
]

{ #category : 'callbacks' }
CwScenarioTarget >> hold: aCwStub [

	<capnwebCall: 'hold'>
	held := aCwStub dup
]

{ #category : 'streams' }
CwScenarioTarget >> ignore: aStream [

	<capnwebCall: 'ignore'>
	^ 'ignored'
]

{ #category : 'streams' }
CwScenarioTarget >> incrementAll: aCwReadableStream [

	<capnwebCall: 'incrementAll'>
	^ Array streamContents: [ :out |
		  aCwReadableStream do: [ :each | each releaseAfter: [ out nextPut: (each call: 'increment' with: 1) wait ] ] ]
]

{ #category : 'objects' }
CwScenarioTarget >> incrementCounter: aCwStub by: anInteger [

	<capnwebCall: 'incrementCounter'>
	^ aCwStub call: 'increment' with: (anInteger ifNil: [ 1 ])
]

{ #category : 'objects' }
CwScenarioTarget >> incrementKeys: aCwMap [

	<capnwebCall: 'incrementKeys'>
	^ OrderedDictionary newFromPairs: {
			  'isMap'.
			  (aCwMap isKindOf: CwMap).
			  'results'.
			  (aCwMap associations collect: [ :each | (each key call: 'increment' with: each value) wait ] as: Array) }
]

{ #category : 'objects' }
CwScenarioTarget >> incrementSet: aCwSet [

	<capnwebCall: 'incrementSet'>
	^ OrderedDictionary newFromPairs: {
			  'isSet'.
			  (aCwSet isKindOf: CwSet).
			  'results'.
			  (aCwSet collect: [ :each | (each call: 'increment' with: 1) wait ] as: Array) }
]

{ #category : 'initialization' }
CwScenarioTarget >> initialize [

	super initialize.
	made := 0.
	released := 0.
	written := 0.
	list := OrderedCollection new
]

{ #category : 'order' }
CwScenarioTarget >> later: anObject after: anInteger [
	"A promise lets the other calls go on."

	<capnwebCall: 'later'>
	^ CwPromise do: [
			  anInteger milliSeconds wait.
			  anObject ]
]

{ #category : 'objects' }
CwScenarioTarget >> left [
	"How many counters somebody still holds, once nothing changes any more."

	<capnwebCall: 'left'>
	^ CwPromise do: [
			  30 milliSeconds wait.
			  made - released ]
]

{ #category : 'callbacks' }
CwScenarioTarget >> letGo [

	<capnwebCall: 'letGo'>
	held release.
	held := nil
]

{ #category : 'objects' }
CwScenarioTarget >> listener [

	<capnwebProperty: 'listener'>
	^ CwScenarioCounter from: 100
]

{ #category : 'objects' }
CwScenarioTarget >> makeCounter: anInteger [

	<capnwebCall: 'makeCounter'>
	made := made + 1.
	^ (CwScenarioCounter from: anInteger)
		  whenGone: [ released := released + 1 ];
		  yourself
]

{ #category : 'objects' }
CwScenarioTarget >> makeKeeper [

	<capnwebCall: 'makeKeeper'>
	^ (CwScenarioKeeper on: (self makeCounter: 1))
		  whenGone: [ list add: 'the keeper is gone' ];
		  yourself
]

{ #category : 'objects' }
CwScenarioTarget >> makeTwins [
	"The same object twice in one result."

	<capnwebCall: 'makeTwins'>
	| counter |
	counter := self makeCounter: 1.
	^ OrderedDictionary newFromPairs: {
			  'one'.
			  counter.
			  'other'.
			  counter }
]

{ #category : 'streams' }
CwScenarioTarget >> makeWritable [

	<capnwebCall: 'makeWritable'>
	^ CwWritableStream do: [ :chunk |  ]
]

{ #category : 'lists' }
CwScenarioTarget >> numbers: anInteger [

	<capnwebCall: 'numbers'>
	^ (0 to: anInteger - 1) asArray
]

{ #category : 'errors' }
CwScenarioTarget >> oddErrorInObject [

	<capnwebCall: 'oddErrorInObject'>
	^ { ('wrapped' -> ((CwError message: 'odd')
		    propertyAt: 'mixed' put: self oddPair;
		    propertyAt: 'code' put: 'E_ODD';
		    yourself)) } asDictionary
]

{ #category : 'private' }
CwScenarioTarget >> oddPair [

	^ {
		  (CwScenarioCounter from: 1).
		  Object new }
]

{ #category : 'streams' }
CwScenarioTarget >> readAll: aCwReadableStream [

	<capnwebCall: 'readAll'>
	^ aCwReadableStream upToEnd
]

{ #category : 'streams' }
CwScenarioTarget >> readFirst: aCwReadableStream [

	<capnwebCall: 'readFirst'>
	| first |
	first := aCwReadableStream next.
	aCwReadableStream cancel.
	^ first
]

{ #category : 'streams' }
CwScenarioTarget >> readNested: aDictionary [

	<capnwebCall: 'readNested'>
	^ (aDictionary at: 'stream') upToEnd
]

{ #category : 'objects' }
CwScenarioTarget >> released [

	<capnwebCall: 'released'>
	^ released
]

{ #category : 'fetch' }
CwScenarioTarget >> request [
	"JavaScript adds the type of a body on its own."

	<capnwebCall: 'request'>
	^ (CwRequest url: 'http://example.com/api')
		  method: 'POST';
		  headerAt: 'Content-Type' put: 'text/plain;charset=UTF-8';
		  headerAt: 'X-Custom' put: 'from server';
		  body: 'server body';
		  yourself
]

{ #category : 'fetch' }
CwScenarioTarget >> response [

	<capnwebCall: 'response'>
	^ CwResponse new
		  status: 201;
		  statusText: 'Created';
		  headerAt: 'Content-Type' put: 'text/plain;charset=UTF-8';
		  headerAt: 'X-Custom' put: 'from server';
		  body: 'hello from server';
		  yourself
]

{ #category : 'values' }
CwScenarioTarget >> returnNull [

	<capnwebCall: 'returnNull'>
	^ nil
]

{ #category : 'values' }
CwScenarioTarget >> returnUndefined [

	<capnwebCall: 'returnUndefined'>
	^ CwUndefined default
]

{ #category : 'not exposed' }
CwScenarioTarget >> secret [
	"The other side must not reach me: I have no pragma."

	^ 'swordfish'
]

{ #category : 'objects' }
CwScenarioTarget >> setOfCounters [

	<capnwebCall: 'setOfCounters'>
	^ CwSet with: (self makeCounter: 5)
]

{ #category : 'values' }
CwScenarioTarget >> settings [

	<capnwebProperty: 'settings'>
	^ OrderedDictionary newFromPairs: {
			  'color'.
			  'blue'.
			  'sizes'.
			  #( 10 20 30 ) }
]

{ #category : 'blobs' }
CwScenarioTarget >> sizeOf: aCwBlob [

	<capnwebCall: 'sizeOfBlob'>
	^ {
		  aCwBlob type.
		  aCwBlob size }
]

{ #category : 'values' }
CwScenarioTarget >> sizeOfBytes: aByteArray [

	<capnwebCall: 'sizeOfBytes'>
	^ {
		  aByteArray size.
		  aByteArray last }
]

{ #category : 'values' }
CwScenarioTarget >> square: aNumber [

	<capnwebCall: 'square'>
	^ aNumber * aNumber
]

{ #category : 'streams' }
CwScenarioTarget >> stream: anInteger [

	<capnwebCall: 'stream'>
	^ CwReadableStream chunks: (self numbers: anInteger)
]

{ #category : 'streams' }
CwScenarioTarget >> streamForHolder: anInteger [

	<capnwebCall: 'streamForHolder'>
	^ CwReadableStream chunks: (Array new: anInteger withAll: 'x')
]

{ #category : 'streams' }
CwScenarioTarget >> streamInObject [

	<capnwebCall: 'streamInObject'>
	^ OrderedDictionary newFromPairs: {
			  'label'.
			  'nested'.
			  'stream'.
			  (CwReadableStream chunks: #( 'a' 'b' )) }
]

{ #category : 'streams' }
CwScenarioTarget >> streamOfCounters [

	<capnwebCall: 'streamOfCounters'>
	^ CwReadableStream chunks: {
			  (self makeCounter: 10).
			  (self makeCounter: 20) }
]

{ #category : 'blobs' }
CwScenarioTarget >> textOf: aCwBlob and: anotherCwBlob [

	<capnwebCall: 'textOfBlobs'>
	^ aCwBlob utf8Decoded , '|' , anotherCwBlob utf8Decoded
]

{ #category : 'fetch' }
CwScenarioTarget >> textOfRequest: aCwRequest [

	<capnwebCall: 'textOfRequest'>
	^ {
		  aCwRequest url asString.
		  aCwRequest method.
		  (self headerOf: aCwRequest headers named: 'x-custom').
		  aCwRequest text }
]

{ #category : 'fetch' }
CwScenarioTarget >> textOfResponse: aCwResponse [

	<capnwebCall: 'textOfResponse'>
	^ {
		  aCwResponse status.
		  aCwResponse statusText.
		  (self headerOf: aCwResponse headers named: 'x-custom').
		  aCwResponse text }
]

{ #category : 'errors' }
CwScenarioTarget >> throwError [

	<capnwebCall: 'throwError'>
	CwError rangeError: 'test error'
]

{ #category : 'errors' }
CwScenarioTarget >> throwMany [

	<capnwebCall: 'throwMany'>
	(CwError name: 'AggregateError' message: 'many')
		propertyAt: 'errors' put: {
				(CwError type: 'one').
				(CwError range: 'two') };
		signal
]

{ #category : 'errors' }
CwScenarioTarget >> throwOnlyOddities [

	<capnwebCall: 'throwOnlyOddities'>
	(CwError message: 'odd')
		propertyAt: 'bad' put: Object new;
		propertyAt: 'cycle' put: self cycle;
		signal
]

{ #category : 'errors' }
CwScenarioTarget >> throwWithCause [

	<capnwebCall: 'throwWithCause'>
	(CwError message: 'outer')
		propertyAt: 'cause' put: (CwError type: 'inner');
		signal
]

{ #category : 'errors' }
CwScenarioTarget >> throwWithOddities [
	"What cannot go with an error is left out."

	<capnwebCall: 'throwWithOddities'>
	(CwError message: 'odd')
		propertyAt: 'code' put: 'E_ODD';
		propertyAt: 'counter' put: (CwScenarioCounter from: 1);
		propertyAt: 'bad' put: Object new;
		propertyAt: 'cycle' put: self cycle;
		propertyAt: 'mixed' put: self oddPair;
		signal
]

{ #category : 'errors' }
CwScenarioTarget >> throwWithProperties [

	<capnwebCall: 'throwWithProperties'>
	(CwError message: 'not allowed')
		propertyAt: 'code' put: 'E_DENIED';
		propertyAt: 'status' put: 403;
		propertyAt: 'details' put: (OrderedDictionary newFromPairs: {
						 'user'.
						 'ada'.
						 'tags'.
						 #( 'a' 'b' ) });
		propertyAt: 'since' put: DateAndTime unixEpoch + 1234 milliSeconds;
		signal
]

{ #category : 'errors' }
CwScenarioTarget >> throwWithValues [

	<capnwebCall: 'throwWithValues'>
	(CwError message: 'heavy')
		propertyAt: 'cause' put: 'a text';
		propertyAt: 'bytes' put: #[ 1 2 3 ];
		propertyAt: 'since' put: DateAndTime unixEpoch + 1234567 milliSeconds;
		propertyAt: 'big' put: 123456789012345678901234567890;
		propertyAt: 'headers' put: (CwHeaders new
				 at: 'x-reason' add: 'test';
				 yourself);
		signal
]

{ #category : 'callbacks' }
CwScenarioTarget >> tryFunction: aCwStub [

	<capnwebCall: 'tryFunction'>
	^ [ { ('result' -> aCwStub value wait) } asDictionary ]
		  on: CwError
		  do: [ :error |
				  OrderedDictionary newFromPairs: {
						  'name'.
						  error name.
						  'message'.
						  error messageText } ]
]

{ #category : 'values' }
CwScenarioTarget >> typedNumbers [

	<capnwebCall: 'typedNumbers'>
	^ CwTypedArray type: 'Uint16Array' withAll: #( 1 513 65535 )
]

{ #category : 'values' }
CwScenarioTarget >> unsendable [

	<capnwebCall: 'unsendable'>
	^ { ('it' -> Object new) } asDictionary
]

{ #category : 'lists' }
CwScenarioTarget >> user: anInteger [

	<capnwebCall: 'user'>
	^ OrderedDictionary newFromPairs: {
			  'id'.
			  anInteger.
			  'name'.
			  (#( 'Ada' 'Alan' 'Grace' ) at: anInteger).
			  'friends'.
			  (#( 1 2 3 ) copyWithout: anInteger) }
]

{ #category : 'lists' }
CwScenarioTarget >> users [

	<capnwebCall: 'users'>
	^ (1 to: 3) collect: [ :each | self user: each ]
]

{ #category : 'streams' }
CwScenarioTarget >> writeAndWait: aCwWritableStream [
	"I write one chunk, and am not done in the time of a scenario."

	<capnwebCall: 'writeAndWait'>
	aCwWritableStream
		nextPut: 'first';
		flush.
	500 milliSeconds wait.
	^ nil
]

{ #category : 'streams' }
CwScenarioTarget >> writeAtOnce: aCwWritableStream chunks: anArray [
	"Give all chunks to the stream before the first one is written."

	<capnwebCall: 'writeAtOnce'>
	^ self writeTo: aCwWritableStream chunks: anArray
]

{ #category : 'streams' }
CwScenarioTarget >> writeCountersTo: aCwWritableStream count: anInteger [

	<capnwebCall: 'writeCounters'>
	^ [
		  1 to: anInteger do: [ :each | aCwWritableStream nextPut: { (self makeCounter: each) } ].
		  aCwWritableStream close.
		  'written' ]
		  on: CwError
		  do: [ :error | error messageText ]
]

{ #category : 'streams' }
CwScenarioTarget >> writeNested: aDictionary [

	<capnwebCall: 'writeNested'>
	^ self writeTo: (aDictionary at: 'stream') chunks: #( 'nested' )
]

{ #category : 'streams' }
CwScenarioTarget >> writeTo: aCwWritableStream chunks: anArray [

	<capnwebCall: 'writeTo'>
	anArray do: [ :each | aCwWritableStream nextPut: each ].
	aCwWritableStream close.
	^ 'written'
]

{ #category : 'streams' }
CwScenarioTarget >> writeTo: aCwWritableStream size: aSize count: anInteger [

	<capnwebCall: 'writeMuch'>
	| chunk |
	chunk := String new: aSize withAll: $x.
	written := 0.
	anInteger timesRepeat: [
			written := written + 1.
			aCwWritableStream nextPut: chunk ].
	aCwWritableStream close.
	^ 'written'
]

{ #category : 'streams' }
CwScenarioTarget >> writeUnsendableTo: aCwWritableStream [

	<capnwebCall: 'writeUnsendable'>
	^ [
		  aCwWritableStream
			  nextPut: {
					  (self makeCounter: 1).
					  Object new };
			  flush.
		  'no error' ]
		  on: CwError
		  do: [ :error | error name ]
]

{ #category : 'streams' }
CwScenarioTarget >> writeUntilError: aCwWritableStream [

	<capnwebCall: 'writeUntilError'>
	^ [
		  1 to: 100 do: [ :each | aCwWritableStream nextPut: each ].
		  aCwWritableStream close.
		  'no error' ]
		  on: CwError
		  do: [ :error | error messageText ]
]

{ #category : 'streams' }
CwScenarioTarget >> written [
	"How many chunks `writeMuch` has begun, once it has to wait."

	<capnwebCall: 'written'>
	^ CwPromise do: [
			  | before |
			  [
				  before := written.
				  50 milliSeconds wait.
				  before = written ] whileFalse.
			  before ]
]
