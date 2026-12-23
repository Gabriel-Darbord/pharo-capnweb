"
I connect a writer of the other side with a reader of this one. The message `[""pipe""]` makes me. The other side writes into me, and `[""readable"", id]` gives my other end to a `CwReadableStream`.

`chunks` are the ones that nobody read yet, each one with the deferred for its writer. The writer hears that a chunk arrived when somebody reads it. So a writer that respects this does not fill the memory. One that does not reaches `maxWaitingBytes`.

`readers` are the deferreds of those who wait for a chunk, `finished` the one of who closed me. `taken` is the payload of the chunk that was read last. It is mine until the reader asks for the next one.
"
Class {
	#name : 'CwPipe',
	#superclass : 'CwSink',
	#instVars : [
		'chunks',
		'readers',
		'finished',
		'taken'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'private' }
CwPipe >> breakWith: aCwError [

	error := aCwError.
	chunks do: [ :each |
			each key release.
			each value reject: aCwError ].
	chunks removeAll.
	readers do: [ :each | each reject: aCwError ].
	readers removeAll.
	finished ifNotNil: [ finished reject: aCwError ]
]

{ #category : 'reading' }
CwPipe >> cancel: aCwError [
	"Nobody reads me any more. The writer gets the error for each chunk that is still here, and for every one that comes."

	CwTurn do: [ (isClosed and: [ chunks isEmpty ]) ifFalse: [ self breakWith: aCwError ] ]
]

{ #category : 'reading' }
CwPipe >> chunkPayload [
	"The payload of the chunk that I answered last. To release it gives back the stubs in the chunk."

	^ taken ifNil: [ CwPayload empty ]
]

{ #category : 'writing' }
CwPipe >> fail: aReason [
	"What nobody read by now is lost, as in JavaScript."

	error ifNil: [ self breakWith: (self errorFrom: aReason) ].
	^ CwDeferred resolved: self
]

{ #category : 'writing' }
CwPipe >> finish [
	"The end is there when the last chunk was read."

	self refusal ifNotNil: [ :refusal | ^ CwDeferred rejected: refusal ].
	isClosed := true.
	readers do: [ :each | each resolve: nil ].
	readers removeAll.
	finished := CwDeferred new.
	chunks ifEmpty: [ finished resolve: self ].
	^ finished
]

{ #category : 'initialization' }
CwPipe >> initialize [

	super initialize.
	chunks := OrderedCollection new.
	readers := OrderedCollection new
]

{ #category : 'writing' }
CwPipe >> inputEnded: aCwError [
	"Nothing more can come. What is here can still be read, and then the reader learns that the rest is missing."

	(isClosed or: [ error isNotNil ]) ifTrue: [ ^ self ].
	error := aCwError.
	readers do: [ :each | each reject: aCwError ].
	readers removeAll
]

{ #category : 'reading' }
CwPipe >> lost: aCwError [
	"The writer is gone. If it was done, the reader still gets everything."

	isClosed ifFalse: [ self fail: aCwError ]
]

{ #category : 'reading' }
CwPipe >> nextOr: aBlock [
	"Answer the next chunk, or the value of aBlock at the end. This waits until one of them is there. I know the chunk in the same turn in which it leaves me: if the process ends here, `chunkPayload` still gives back its stubs."

	| next |
	next := CwTurn do: [
			        | coming |
			        coming := self read.
			        coming whenResolved: [ :payload | taken := payload ] whenRejected: [ :lost | taken := nil ].
			        coming ].
	next waitForStream ifNil: [ ^ aBlock value ].
	CwTurn do: [ taken letGo ].
	^ taken value first
]

{ #category : 'reading' }
CwPipe >> read [
	"Answer the deferred payload of the next chunk, or a deferred nil at the end."

	| next reader |
	chunks ifNotEmpty: [
			next := chunks removeFirst.
			next value resolve: self.
			(finished isNotNil and: [ chunks isEmpty ]) ifTrue: [ finished resolve: self ].
			^ CwDeferred resolved: next key ].
	error ifNotNil: [ ^ CwDeferred rejected: error ].
	isClosed ifTrue: [ ^ CwDeferred resolved: nil ].
	reader := CwDeferred new.
	readers add: reader.
	^ reader
]

{ #category : 'writing' }
CwPipe >> take: aCwPayload [

	| isRead |
	self refusal ifNotNil: [ :refusal |
			aCwPayload release.
			^ CwDeferred rejected: refusal ].
	readers ifNotEmpty: [
			readers removeFirst resolve: aCwPayload.
			^ CwDeferred resolved: self ].
	isRead := CwDeferred new.
	chunks add: aCwPayload -> isRead.
	^ isRead
]
