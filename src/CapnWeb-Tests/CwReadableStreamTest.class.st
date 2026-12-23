"
I test streams that one side gives to the other one to read, as the group ""ReadableStream over RPC"" of the JavaScript library does. The main object of my server is a block.
"
Class {
	#name : 'CwReadableStreamTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Streams',
	#package : 'CapnWeb-Tests',
	#tag : 'Streams'
}

{ #category : 'tests' }
CwReadableStreamTest >> computeFor: anInteger [
	"Keep the processor busy for anInteger milliseconds: this does not wait."

	| end |
	end := Time millisecondClockValue + anInteger.
	[ Time millisecondClockValue < end ] whileTrue
]

{ #category : 'tests' }
CwReadableStreamTest >> endlessStream [

	^ CwReadableStream chunksFrom: (Generator on: [ :out | [ out nextPut: (String new: 10000 withAll: $x) ] repeat ])
]

{ #category : 'tests' }
CwReadableStreamTest >> failingStream [
	"One chunk, then an error of the application. A generator runs one step ahead, so the error comes instead of the second chunk."

	^ CwReadableStream chunksFrom: (Generator on: [ :out |
				   out
					   nextPut: 'ok';
					   nextPut: 'lost'.
				   CwError signal: 'Stream failed' ])
]

{ #category : 'tests' }
CwReadableStreamTest >> forwardAndStop: aBlock [
	"A stream of one session goes to another one, whose reader looks at the first chunk only. aBlock gets that session when a chunk waits for room there. Whatever it does, the stubs of all chunks go home."

	| farApi farClient result gate |
	gate := Semaphore new.
	self serve: [ :in |
			in atEnd.
			gate wait.
			in cancel ].
	farApi := api.
	farClient := client.
	client := server := nil.
	self serve: [
			CwReadableStream chunks: ((1 to: 6) collect: [ :each |
						 {
							 [ :x | x ].
							 (String new: 300000 withAll: $x) } ]) ].
	result := api value.
	(farApi value: (self wait: result)) fetch.
	self waitUntil: [ client importCount > 2 ].
	20 milliSeconds wait.
	self assert: client importCount > 2.
	aBlock value: farClient value: gate.
	result release.
	self assertNothingLeft.
	gate signal.
	farClient close.
	self waitUntil: [ CwWatchdog default isIdle ]
]

{ #category : 'tests' }
CwReadableStreamTest >> serve: aBlock [

	self connectTo: aBlock options: (CwOptions new
			 onInternalError: [ :error |  ];
			 yourself)
]

{ #category : 'tests' }
CwReadableStreamTest >> testAsResult [

	| result |
	self serve: [ CwReadableStream chunks: #( 'from' 'server' ) ].
	result := api value.
	self assert: (self wait: result) upToEnd equals: #( 'from' 'server' ).
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testBrokenStreamReleasesItsChunks [
	"`upToEnd` signals the error, so nobody can release what came before it."

	self serve: [ :in | in upToEnd ].
	3 timesRepeat: [
			self
				should: [
						self wait: (api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
											   out
												   nextPut: (CwTestCounter from: 0);
												   nextPut: 'lost'.
											   CwError signal: 'Stream failed' ]))) ]
				fail: 'Error'
				with: 'Stream failed' ].
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testBytesAndText [

	| bytes |
	self serve: [ :in | in bytes ].
	bytes := (1 to: 200000) collect: [ :each | each \\ 256 ] as: ByteArray.
	self assert: (self wait: (api value: (CwReadableStream on: bytes readStream))) equals: bytes.
	self assert: (self messages count: [ :each | each includesSubstring: '"write"' ]) equals: 4.
	self serve: [ :in | in text ].
	self assert: (self wait: (api value: (CwReadableStream on: 'café' readStream chunkSize: 2))) equals: 'café'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testCancelReleasesTheChunkThatWasLookedAt [
	"`atEnd` has the next chunk ready. Nobody gets it after `cancel`, so the stubs in it are given back."

	self serve: [ :in |
			in atEnd.
			in cancel.
			nil ].
	5 timesRepeat: [ self wait: (api value: (CwReadableStream chunks: { (CwTestCounter from: 0) })) ].
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testErrorOfPharoStaysHere [
	"What goes wrong in a source of the application is no business of the other side."

	self serve: [ :in | in upToEnd ].
	self
		should: [
				self wait: (api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
									   out nextPut: 1.
									   1 / 0 ]))) ]
		fail: 'Error'
		with: 'Internal error'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testErrorOfTheSource [

	self serve: [ :in |
			| read |
			read := OrderedCollection new.
			[ in do: [ :each | read add: each ] ]
				on: CwError
				do: [ :error | read add: error messageText ].
			read ].
	self assert: (self wait: (api value: self failingStream)) equals: #( 'ok' 'Stream failed' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testForwardedArgument [
	"The stream goes through a session in the middle, which never gives it to the application."

	| farApi farClient |
	self serve: [ :in | in upToEnd ].
	farApi := api.
	farClient := client.
	client := server := nil.
	self serve: farApi dup.
	self assert: (self wait: (api value: (CwReadableStream chunks: #( 'to' 'afar' )))) equals: #( 'to' 'afar' ).
	self assertNothingLeft.
	self assert: farClient importCount equals: 1.
	self assert: farClient exportCount equals: 1.
	farClient close
]

{ #category : 'tests' }
CwReadableStreamTest >> testForwardedResult [

	| farApi farClient result |
	self serve: [
			CwReadableStream chunks: {
					'from'.
					(CwTestCounter from: 6) } ].
	farApi := api.
	farClient := client.
	client := server := nil.
	self serve: farApi dup.
	result := api value.
	(self wait: result) in: [ :stream |
			| counter |
			self assert: stream next equals: 'from'.
			counter := stream next.
			self assert: (self wait: (counter call: 'increment' with: 1)) equals: 7.
			counter release.
			self assert: stream atEnd ].
	result release.
	self assertNothingLeft.
	self waitUntil: [ farClient importCount = 1 ].
	self assert: farClient importCount equals: 1.
	self assert: farClient exportCount equals: 1.
	farClient close.
	self waitUntil: [ CwWatchdog default isIdle ]
]

{ #category : 'tests' }
CwReadableStreamTest >> testForwardedStreamWhoseReaderIsGone [

	3 timesRepeat: [ self forwardAndStop: [ :session :gate | session close ] ]
]

{ #category : 'tests' }
CwReadableStreamTest >> testForwardedStreamWhoseReaderStops [

	3 timesRepeat: [ self forwardAndStop: [ :session :gate | gate signal ] ]
]

{ #category : 'tests' }
CwReadableStreamTest >> testInObject [

	self serve: [ :data | (data at: 'label') , ': ' , (data at: 'stream') next ].
	self
		assert: (self wait: (api value: {
						  ('stream' -> (CwReadableStream chunks: #( 'nested' ))).
						  ('label' -> 'test') } asDictionary))
		equals: 'test: nested'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testManyChunks [

	self serve: [ :in |
			| sum |
			sum := 0.
			in do: [ :each | sum := sum + each ].
			sum ].
	self assert: (self wait: (api value: (CwReadableStream chunks: (0 to: 99)))) equals: 4950.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testMessages [

	self serve: [ :in | in upToEnd ].
	self wait: (api value: (CwReadableStream chunks: #( 7 ))).
	self assertNothingLeft.
	self
		assert: (self messages first: 5) asArray
		equals: #( '["pipe"]' '["push",["pipeline",0,[],[["readable",1]]]]' '["pull",2]' '["stream",["pipeline",1,["write"],[7]]]'
			   '["stream",["pipeline",1,["close"],[]]]' )
]

{ #category : 'tests' }
CwReadableStreamTest >> testNoCopy [
	"The result has the stream already. There is no second one."

	| promise result |
	self serve: [ { ('stream' -> (CwReadableStream chunks: #( 'chunk' ))) } asDictionary ].
	promise := api value.
	result := self wait: promise.
	self should: [ self wait: promise / 'stream' ] fail: 'Error' with: 'Can''t copy a ReadableStream'.
	self assert: (result at: 'stream') upToEnd equals: #( 'chunk' ).
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testOtherValues [

	| date |
	date := DateAndTime fromUnixTime: 1234567890.
	self serve: [ :in | in upToEnd ].
	self
		assert: (self wait: (api value: (CwReadableStream chunks: {
							   #( 1 2 3 ).
							   date.
							   nil.
							   'end' })))
		equals: {
				#( 1 2 3 ).
				date.
				nil.
				'end' }.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testRead [

	self serve: [ :in | in upToEnd ].
	self assert: (self wait: (api value: (CwReadableStream chunks: #( 'hello' 'world' )))) equals: #( 'hello' 'world' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReadAndWrite [

	| written |
	written := OrderedCollection new.
	self serve: [ :in :out |
			in do: [ :each | out nextPut: 'processed: ' , each ].
			out close.
			'done' ].
	self
		assert:
		(self wait: (api value: (CwReadableStream chunks: #( 'input' )) value: (CwWritableStream do: [ :chunk | written add: chunk ])))
		equals: 'done'.
	self assert: written asArray equals: #( 'processed: input' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReadInPart [

	self serve: [ :in |
			| first |
			first := in next.
			in cancel.
			first ].
	self assert: (self wait: (api value: (CwReadableStream chunks: #( 'first' 'second' )))) equals: 'first'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReadNothing [
	"Nobody reads the stream, so the source hears that it can stop."

	self serve: [ :in | nil ].
	self wait: (api value: self endlessStream).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReadSlowSource [

	self serve: [ :in | in upToEnd ].
	self
		assert: (self wait: (api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
								    1 to: 3 do: [ :each |
										    2 milliSeconds wait.
										    out nextPut: each ] ]))))
		equals: #( 1 2 3 ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReaderStopsSource [

	| isCancelled |
	isCancelled := false.
	self serve: [ :in |
			in next.
			in cancel.
			nil ].
	self wait: (api value:
			 (CwReadableStream chunksFrom: (Generator on: [ :out | [ [ out nextPut: 'chunk' ] repeat ] ensure: [ isCancelled := true ] ]))).
	self waitUntil: [ isCancelled ].
	self assert: isCancelled.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testReleasedResultCancelsTheSource [

	| isCancelled result |
	isCancelled := false.
	self serve: [
		CwReadableStream chunksFrom: (Generator on: [ :out | [ [ out nextPut: 'chunk' ] repeat ] ensure: [ isCancelled := true ] ]) ].
	result := api value.
	self wait: result.
	result release.
	self assertNothingLeft.
	self waitUntil: [ isCancelled ].
	self assert: isCancelled
]

{ #category : 'tests' }
CwReadableStreamTest >> testSentOnlyOnce [

	| stream |
	stream := CwReadableStream chunks: #( 1 ).
	self serve: [ :in | in upToEnd ].
	self wait: (api value: stream).
	self should: [ self wait: (api value: stream) ] fail: 'TypeError' with: 'read or sent already'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testSessionEndsWhileTheSourceIsBusy [
	"The block of a generator computes its next chunk when the session ends. It is not cut there: it comes to that chunk, and then its own `ensure:` block runs."

	| isBusy events |
	isBusy := false.
	events := OrderedCollection new.
	self serve: [ :in | in upToEnd ].
	api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
					  [
						  out nextPut: 'chunk'.
						  isBusy := true.
						  self computeFor: 100.
						  events add: #computed.
						  out nextPut: 'late' ] ensure: [ events add: #ended ] ])).
	self waitUntil: [ isBusy ].
	client closed: (CwError message: 'lost').
	self waitUntil: [ events includes: #ended ].
	self assertCollection: events asArray equals: #( #computed #ended )
]

{ #category : 'tests' }
CwReadableStreamTest >> testSessionEndsWhileTheSourceNeverAnswers [
	"The block of a generator never comes to its next chunk. The process that reads it ends all the same."

	| process |
	self serve: [ :in | in upToEnd ].
	api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
					  out nextPut: 'chunk'.
					  process := Processor activeProcess.
					  [ self computeFor: 1 ] repeat ])).
	self waitUntil: [ process isNotNil ].
	self deny: process isTerminated.
	client closed: (CwError message: 'lost').
	self waitUntil: [ process isTerminated ].
	self assert: process isTerminated
]

{ #category : 'tests' }
CwReadableStreamTest >> testStubInChunk [

	self serve: [ :in |
			| ids |
			ids := in upToEnd collect: [ :each | each releaseAfter: [ (each call: 'increment' with: 1) wait ] ].
			ids ].
	self
		assert: (self wait: (api value: (CwReadableStream chunks: {
							   (CwTestCounter from: 0).
							   (CwTestCounter from: 1).
							   (CwTestCounter from: 2) })))
		equals: #( 1 2 3 ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testStubInChunkOfResult [

	| result stream chunk |
	self serve: [ CwReadableStream chunks: { (CwTestCounter from: 35) } ].
	result := api value.
	stream := self wait: result.
	chunk := stream next.
	self assert: (self wait: (chunk call: 'increment' with: 1)) equals: 36.
	self assert: stream atEnd.
	chunk release.
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testThroughPromise [
	"The call waits for the stub, and takes the stream along."

	| pending |
	self serve: [ :in | in next ].
	pending := CwPromise do: [
			           5 milliSeconds wait.
			           api dup ].
	self assert: (self wait: (pending value: (CwReadableStream chunks: #( 'queued' )))) equals: 'queued'.
	pending release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReadableStreamTest >> testWriterWaits [
	"Nobody reads, so the source is not read either, except for what fits into the window."

	| count |
	count := 0.
	self serve: [ :in |
			20 milliSeconds wait.
			in cancel.
			count ].
	self assert: (self wait: (api value: (CwReadableStream chunksFrom: (Generator on: [ :out |
							    [
								    count := count + 1.
								    out nextPut: (String new: 40000 withAll: $x) ] repeat ])))) <= 10.
	self assertNothingLeft
]
