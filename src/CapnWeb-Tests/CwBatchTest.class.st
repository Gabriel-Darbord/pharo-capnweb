Class {
	#name : 'CwBatchTest',
	#superclass : 'CwServerTestCase',
	#category : 'CapnWeb-Tests-HTTP',
	#package : 'CapnWeb-Tests',
	#tag : 'HTTP'
}

{ #category : 'tests' }
CwBatchTest >> batch: aBlock [

	^ CapnWeb batch: self url do: aBlock
]

{ #category : 'tests' }
CwBatchTest >> testAnswerOfTheBlock [
	"The value of the block comes back with its results in it."

	self assert: (self batch: [ :each | each call: 'square' with: 7 ]) equals: 49.
	self
		assert: (self batch: [ :each |
					 {
						 (each call: 'square' with: 2).
						 'text'.
						 { ('three' -> (each call: 'square' with: 3)) } asDictionary } ])
		equals: {
				4.
				'text'.
				{ ('three' -> 9) } asDictionary }
]

{ #category : 'tests' }
CwBatchTest >> testBlobs [
	"A blob goes and another one comes back, in one request."

	| blob |
	blob := CwBlob type: 'image/png' bytes: (ByteArray new: 300000 withAll: 7).
	self assert: (self batch: [ :each | each call: 'echoBlob' with: blob ]) equals: blob.
	self assert: self requestCount equals: 1
]

{ #category : 'tests' }
CwBatchTest >> testCallAfterTheRequestFails [

	self
		should: [
				self batch: [ :each |
						self assert: (each call: 'square' with: 2) wait equals: 4.
						each call: 'square' with: 3 ] ]
		fail: 'Error'
		with: 'Batch RPC request ended\.'
]

{ #category : 'tests' }
CwBatchTest >> testCallThatNobodyWaitsForRunsToItsEnd [
	"The answer does not wait for it, and the session does not end before it."

	| heard slow |
	heard := OrderedCollection new.
	self connectTo: [ :x |
			x = 1
				ifTrue: [
						slow := CwResolver new.
						slow promise ]
				ifFalse: [ heard add: x ] ].
	self
		assert: (self batch: [ :each |
					 each value: { (each value: 1) }.
					 each value: 2 ])
		equals: 2.
	self assert: heard asArray equals: #( 2 ).
	self assert: delegate sessions size equals: 1.
	slow resolve: 3.
	self waitUntil: [ delegate sessions isEmpty ].
	self assertEmpty: delegate sessions.
	self assert: heard asArray equals: #( 2 #( 3 ) )
]

{ #category : 'tests' }
CwBatchTest >> testCallsWithoutAWaiterRunToo [
	"Only the first result is asked for. The calls after it still have their turn, in their order, and so has one that needs the results of others."

	| heard |
	heard := OrderedCollection new.
	self connectTo: [ :x | heard add: x ].
	self
		assert: (self batch: [ :each |
					 | first |
					 first := each value: 1.
					 2 to: 5 do: [ :x | each value: x ].
					 first ])
		equals: 1.
	self assert: heard asArray equals: #( 1 2 3 4 5 ).
	heard removeAll.
	self batch: [ :each |
			| first |
			first := each value: 1.
			(1 to: 5) inject: first into: [ :last :x | each value: last ].
			first ].
	self assert: heard asArray equals: #( 1 1 1 1 1 1 )
]

{ #category : 'tests' }
CwBatchTest >> testDependentCallsTakeOneRequest [

	| result |
	result := self batch: [ :each |
			          | counter |
			          counter := each call: 'makeCounter' with: 4.
			          each call: 'square' with: (counter call: 'increment' with: 3) ].
	self assert: result equals: 49.
	self assert: self requestCount equals: 1
]

{ #category : 'tests' }
CwBatchTest >> testErrorOfOneCall [

	self batch: [ :each |
			| good bad |
			good := each call: 'square' with: 2.
			bad := each call: 'throwError'.
			bad fetch.
			self assert: good wait equals: 4.
			self should: [ bad wait ] fail: 'RangeError' with: 'test error' ]
]

{ #category : 'tests' }
CwBatchTest >> testNoRequestIfTheBlockFails [

	self
		should: [
				self batch: [ :each |
						each call: 'square' with: 2.
						self error: 'My own mistake' ] ]
		raise: Error
		whoseDescriptionIncludes: 'My own mistake'
		description: 'The error of the block must reach its sender.'.
	self assert: self requestCount equals: 0
]

{ #category : 'tests' }
CwBatchTest >> testNoRequestWithoutCalls [

	self assert: (self batch: [ :each | 42 ]) equals: 42.
	self assert: self requestCount equals: 0
]

{ #category : 'tests' }
CwBatchTest >> testNobodyListens [

	| address |
	address := self url.
	self disconnect.
	self should: [ CapnWeb batch: address do: [ :each | each call: 'square' with: 2 ] ] fail: 'Error' with: 'RPC request failed'
]

{ #category : 'tests' }
CwBatchTest >> testServerCallsTheClientWithoutWaiting [
	"The block of the client runs, although nobody can get its value."

	| heard |
	heard := OrderedCollection new.
	self connectTo: [ :callback |
			callback value: 'hello'.
			'done' ].
	self assert: (self batch: [ :each | each value: [ :text | heard add: text ] ]) equals: 'done'.
	self assert: heard asArray equals: #( 'hello' )
]

{ #category : 'tests' }
CwBatchTest >> testServerCannotWaitForTheClient [
	"It would wait for ever."

	self
		should: [ self batch: [ :each | each call: 'callFunction' with: [ :x | x + 1 ] with: 3 ] ]
		fail: 'Error'
		with: 'The client of a batch cannot answer the server\.'
]

{ #category : 'tests' }
CwBatchTest >> testSessionsEndWithTheRequest [

	self assert: (self batch: [ :each | (each call: 'makeCounter' with: 4) / 'value' ]) equals: 4.
	self waitUntil: [ delegate sessions isEmpty ].
	self assertEmpty: delegate sessions
]

{ #category : 'tests' }
CwBatchTest >> testStreamAsArgument [

	self connectTo: [ :in | in upToEnd ].
	self assert: (self batch: [ :each | each value: (CwReadableStream chunks: (1 to: 200)) ]) equals: (1 to: 200) asArray.
	self assert: self requestCount equals: 1
]

{ #category : 'tests' }
CwBatchTest >> testStreamAsResult [
	"All chunks are in the answer, so the stream can be read later."

	self connectTo: [ CwReadableStream chunks: (1 to: 200) ].
	self assert: (self batch: [ :each | each value wait upToEnd ]) equals: (1 to: 200) asArray.
	self assert: self requestCount equals: 1
]

{ #category : 'tests' }
CwBatchTest >> testStreamToTheClient [
	"The server writes, although it cannot learn how fast the client is."

	| written |
	written := OrderedCollection new.
	self connectTo: [ :out |
			out
				nextPut: 'one';
				nextPut: 'two';
				close.
			'done' ].
	self assert: (self batch: [ :each | each value: (CwWritableStream do: [ :chunk | written add: chunk ]) ]) equals: 'done'.
	self assert: written asArray equals: #( 'one' 'two' )
]

{ #category : 'tests' }
CwBatchTest >> testUnicode [

	| text |
	text := 'déjà ' , 16r1F600 asCharacter asString.
	self connectTo: [ :each | each ].
	self assert: (self batch: [ :each | each value: text ]) equals: text
]
