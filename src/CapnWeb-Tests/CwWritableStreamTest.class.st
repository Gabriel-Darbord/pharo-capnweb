"
I test streams that one side gives to the other one to write on, as the group ""WritableStream over RPC"" of the JavaScript library does.

The main object of my server is a block, which gets the stream. `chunks` are what arrived, and `end` is `#closed`, or the reason why the stream was aborted.
"
Class {
	#name : 'CwWritableStreamTest',
	#superclass : 'CwSessionTestCase',
	#instVars : [
		'chunks',
		'end',
		'stream'
	],
	#category : 'CapnWeb-Tests-Streams',
	#package : 'CapnWeb-Tests',
	#tag : 'Streams'
}

{ #category : 'tests' }
CwWritableStreamTest >> serve: aBlock [

	self connectTo: aBlock options: (CwOptions new
			 onInternalError: [ :error |  ];
			 yourself)
]

{ #category : 'running' }
CwWritableStreamTest >> serveWriter: aBlock [
	"What aBlock answers is of no interest."

	self serve: (aBlock numArgs = 1
			 ifTrue: [
					 [ :out |
					 aBlock value: out.
					 nil ] ]
			 ifFalse: [
					 [ :one :other |
					 aBlock value: one value: other.
					 nil ] ])
]

{ #category : 'running' }
CwWritableStreamTest >> setUp [

	super setUp.
	chunks := OrderedCollection new.
	stream := CwWritableStream
		          do: [ :chunk | chunks add: chunk ]
		          whenClosed: [ end := #closed ]
		          whenAborted: [ :reason | end := reason ]
]

{ #category : 'tests' }
CwWritableStreamTest >> streamMessagesOf: aCwMemoryTransport [

	^ aCwMemoryTransport log collect: [ :each | (CwJsonReader parse: each) first ] as: Array
]

{ #category : 'tests' }
CwWritableStreamTest >> testAbort [

	self serveWriter: [ :out |
			out
				nextPut: 'data';
				abort: 'User requested abort' ].
	self wait: (api value: stream).
	self waitUntil: [ end isNotNil ].
	self assert: end equals: 'User requested abort'.
	self assert: chunks asArray equals: #( 'data' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testAbortWithError [

	self serveWriter: [ :out | out abort: (CwError range: 'too far') ].
	self wait: (api value: stream).
	self waitUntil: [ end isNotNil ].
	self assert: end name equals: 'RangeError'.
	self assert: end messageText equals: 'too far'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testAsResult [

	| out |
	self serve: [ stream ].
	out := api value.
	(self wait: out)
		nextPut: 'up';
		close.
	self assert: chunks asArray equals: #( 'up' ).
	self assert: end equals: #closed.
	out release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testChunkThatCannotBeSent [
	"The object that came with it is given back."

	| counter |
	counter := CwTestCounter from: 0.
	self serveWriter: [ :out |
			out nextPut: {
					counter.
					Object new } ].
	self should: [ self wait: (api value: stream) ] fail: 'TypeError' with: 'Cannot serialize value\: an Object'.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testDisconnect [

	| isWriting |
	isWriting := false.
	self serveWriter: [ :out |
			out nextPut: 'data'.
			isWriting := true.
			1 second wait ].
	(api value: stream) fetch.
	self waitUntil: [ isWriting and: [ chunks isNotEmpty ] ].
	client close.
	self waitUntil: [ end isNotNil ].
	self assert: (end messageText includesSubstring: 'disposed without calling close')
]

{ #category : 'tests' }
CwWritableStreamTest >> testErrorFreesTheWriter [

	| count call |
	count := 0.
	stream := CwWritableStream do: [ :chunk |
			          count := count + 1.
			          count >= 2 ifTrue: [ CwError signal: 'Simulated write failure' ] ].
	self serveWriter: [ :out |
			| chunk |
			chunk := String new: 100000 withAll: $x.
			20 timesRepeat: [ out nextPut: chunk ].
			out close ].
	clientTransport hold.
	call := api value: stream.
	call fetch.
	self waitUntil: [ serverTransport log size >= 3 ].
	clientTransport letThrough.
	self should: [ self wait: call ] fail: 'Error' with: 'Simulated write failure'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testErrorOfTheBlock [

	| count error |
	count := 0.
	stream := CwWritableStream
		          do: [ :chunk |
				          count := count + 1.
				          count > 2 ifTrue: [ CwError signal: 'Write limit exceeded' ] ]
		          whenClosed: [ end := #closed ]
		          whenAborted: [ :reason | end := reason ].
	self serveWriter: [ :out |
			out
				nextPut: 'first';
				nextPut: 'second';
				nextPut: 'third';
				close ].
	error := self should: [ self wait: (api value: stream) ] fail: 'Error' with: 'Write limit exceeded'.
	self assert: count equals: 3.
	self assert: end messageText equals: 'Write limit exceeded'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testFailedPromiseInChunk [

	self serveWriter: [ :out |
			out
				nextPut: (CwPromise do: [
								 5 milliSeconds wait.
								 CwError signal: 'no chunk' ]);
				nextPut: 8;
				close ].
	self should: [ self wait: (api value: stream) ] fail: 'Error' with: 'no chunk'.
	self waitUntil: [ end isNotNil ].
	self assertEmpty: chunks.
	self assert: end messageText equals: 'no chunk'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testFlush [
	"It waits for the chunks written so far, and the stream goes on after it."

	| seen |
	stream := CwWritableStream do: [ :chunk | chunks add: chunk ].
	self serveWriter: [ :out |
			out
				nextPut: 1;
				nextPut: 2;
				flush.
			seen := chunks asArray.
			out
				nextPut: 3;
				close ].
	self wait: (api value: stream).
	self assert: seen equals: #( 1 2 ).
	self assert: chunks asArray equals: #( 1 2 3 )
]

{ #category : 'tests' }
CwWritableStreamTest >> testForwarded [
	"The stream goes through a session in the middle."

	| farClient farServer farApi |
	self serveWriter: [ :out |
			out
				nextPut: 'afar';
				close ].
	farClient := client.
	farServer := server.
	farApi := api.
	client := server := nil.
	self serve: farApi dup.
	self wait: (api value: stream).
	self assert: chunks asArray equals: #( 'afar' ).
	self assert: end equals: #closed.
	self assertNothingLeft.
	self waitUntil: [ farServer exportCount = 1 and: [ farClient exportCount = 1 ] ].
	self assert: farServer exportCount equals: 1.
	self assert: farServer importCount equals: 1.
	self assert: farClient exportCount equals: 1.
	self assert: farClient importCount equals: 1.
	farClient close
]

{ #category : 'tests' }
CwWritableStreamTest >> testInObject [

	self serve: [ :data |
			(data at: 'stream')
				nextPut: (data at: 'label') , ': hello';
				close.
			'done' ].
	self
		assert: (self wait: (api value: {
						  ('stream' -> stream).
						  ('label' -> 'test') } asDictionary))
		equals: 'done'.
	self assert: chunks asArray equals: #( 'test: hello' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testInvalidCallReleasesItsArguments [

	| counter hook result |
	counter := CwTestCounter from: 0.
	hook := CwWritableHook on: (CwApplicationSink write: [ :chunk |  ] close: [ ] abort: [ ]).
	result := CwTurn do: [ hook callPath: #( 'not' 'a' 'method' ) with: (CwPayload copying: { counter }) ].
	self should: [ (CwPromise hook: result) wait ] fail: 'Error' with: 'only supports direct method calls'.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	result := CwTurn do: [ hook callPath: #( 'flush' ) with: CwPayload empty ].
	self should: [ (CwPromise hook: result) wait ] fail: 'Error' with: 'Unknown WritableStream method\: flush'
]

{ #category : 'tests' }
CwWritableStreamTest >> testMessages [
	"A write is one message, and one answer."

	self serveWriter: [ :out |
			out
				nextPut: 'hello';
				nextPut: 'world';
				close ].
	self wait: (api value: stream).
	self assertNothingLeft.
	self assert: (self streamMessagesOf: serverTransport) equals: #( 'stream' 'stream' 'stream' 'release' 'resolve' ).
	self assert: ((self streamMessagesOf: clientTransport) reject: [ :each | each = 'resolve' ]) equals: #( 'push' 'pull' 'release' ).
	self assert: serverTransport log first equals: '["stream",["pipeline",-1,["write"],["hello"]]]'.
	self assert: serverTransport log third equals: '["stream",["pipeline",-1,["close"],[]]]'
]

{ #category : 'tests' }
CwWritableStreamTest >> testNotClosed [
	"Who forgets to close the stream loses it when the method returns."

	self serveWriter: [ :out | out nextPut: 'data' ].
	self wait: (api value: stream).
	self assertNothingLeft.
	self waitUntil: [ end isNotNil ].
	self assert: chunks asArray equals: #( 'data' ).
	self assert: (end messageText includesSubstring: 'disposed without calling close')
]

{ #category : 'tests' }
CwWritableStreamTest >> testPromiseInChunk [
	"The next chunk waits for the promise, and so does the end."

	self serveWriter: [ :out |
			out
				nextPut: { (CwPromise do: [
								 5 milliSeconds wait.
								 7 ]) };
				nextPut: 8;
				close ].
	self wait: (api value: stream).
	self assert: chunks asArray equals: #( #( 7 ) 8 ).
	self assert: end equals: #closed.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testReleasedStreamReleasesItsArguments [

	| counter hook result |
	counter := CwTestCounter from: 0.
	hook := CwWritableHook on: (CwApplicationSink write: [ :chunk |  ] close: [ ] abort: [ ]).
	CwTurn do: [ hook release ].
	result := CwTurn do: [ hook callPath: #( 'write' ) with: (CwPayload copying: { counter }) ].
	self should: [ (CwPromise hook: result) wait ] fail: 'Error' with: 'after it was disposed'.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone
]

{ #category : 'tests' }
CwWritableStreamTest >> testSentOnlyOnce [

	self serveWriter: [ :out | out close ].
	self wait: (api value: stream).
	self should: [ self wait: (api value: stream) ] fail: 'TypeError' with: 'closed or sent already'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testSlowBlock [
	"One chunk after the other, in the order in which they were written."

	stream := CwWritableStream
		          do: [ :chunk |
				          (6 - chunk) milliSeconds wait.
				          chunks add: chunk ]
		          whenClosed: [ end := #closed ]
		          whenAborted: [ :reason | end := reason ].
	self serveWriter: [ :out |
			1 to: 5 do: [ :each | out nextPut: each ].
			out close ].
	self wait: (api value: stream).
	self assert: chunks asArray equals: #( 1 2 3 4 5 ).
	self assert: end equals: #closed
]

{ #category : 'tests' }
CwWritableStreamTest >> testStubInChunk [

	| results |
	results := OrderedCollection new.
	stream := CwWritableStream do: [ :square | results add: (square value: 5) wait ].
	self serveWriter: [ :out |
			out
				nextPut: [ :x | x * x ];
				close ].
	self wait: (api value: stream).
	self assert: results asArray equals: #( 25 ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testWrite [

	self serveWriter: [ :out |
			out
				nextPut: 'hello';
				nextPut: 'world';
				close ].
	self wait: (api value: stream).
	self assert: chunks asArray equals: #( 'hello' 'world' ).
	self assert: end equals: #closed.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testWriteAfterTheEnd [

	self serveWriter: [ :out |
			out close.
			out nextPut: 1 ].
	self should: [ self wait: (api value: stream) ] fail: 'TypeError' with: 'closed'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testWriteOnPharoStreams [

	| text bytes |
	text := WriteStream on: ''.
	bytes := WriteStream on: #[  ].
	self serveWriter: [ :one :other |
			one
				nextPut: 'café';
				close.
			other
				nextPut: #[ 1 2 ];
				nextPut: 'café';
				close ].
	self wait: (api value: (CwWritableStream on: text) value: (CwWritableStream do: [ :chunk |
					  CwWritableStream write: chunk on: (chunk isString
							   ifTrue: [ text ]
							   ifFalse: [ bytes ]) ])).
	self assert: text contents equals: 'cafécafé'.
	self assert: bytes contents equals: #[ 1 2 ].
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testWriteOtherValues [

	| date |
	date := DateAndTime fromUnixTime: 1234567890.
	self serveWriter: [ :out |
			out
				nextPut: { ('name' -> 'test') } asDictionary;
				nextPut: #( 1 2 3 );
				nextPut: date;
				close ].
	self wait: (api value: stream).
	self assert: chunks first equals: (OrderedDictionary with: 'name' -> 'test').
	self assert: chunks second equals: #( 1 2 3 ).
	self assert: chunks third equals: date.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWritableStreamTest >> testWriteYourself [
	"A stream works without another side as well."

	stream
		nextPut: 1;
		nextPut: 2;
		close.
	self assert: chunks asArray equals: #( 1 2 ).
	self assert: end equals: #closed
]

{ #category : 'tests' }
CwWritableStreamTest >> testWriterWaits [
	"The answers do not come, so the writer stops after 256 KB."

	| sent call |
	sent := 0.
	self serveWriter: [ :out |
			| chunk |
			chunk := String new: 40000 withAll: $x.
			20 timesRepeat: [
					sent := sent + 1.
					out nextPut: chunk ].
			out close ].
	clientTransport hold.
	call := api value: stream.
	call fetch.
	self waitUntil: [ sent >= 7 ].
	50 milliSeconds wait.
	self assert: (sent between: 5 and: 10).
	self assertEmpty: chunks.
	clientTransport letThrough.
	self wait: call.
	self assert: sent equals: 20.
	self assert: chunks size equals: 20.
	self assert: end equals: #closed.
	self assertNothingLeft
]
