"
I am a `ReadableStream` of JavaScript: a source of chunks that go to the other side one after the other, without ever being in memory all at once.

	api call: 'store' with: (CwReadableStream on: 'photo.jpg' asFileReference binaryReadStream).
	api call: 'count' with: (CwReadableStream chunks: #('one' 'two' 'three'))

`on:` reads a Pharo stream of bytes or characters, and closes it at the end. `chunks:` takes a collection and `chunksFrom:` a stream, such as a `Generator`, whose elements are the chunks. A chunk is any value that a call can send.

An exposed method gets me when the other side sends a stream, and reads me like this:

	stream do: [ :chunk | ... ].
	[ stream atEnd ] whileFalse: [ ... stream next ... ].
	stream bytes

`next` and `atEnd` wait until a chunk is there. When the stream breaks, they signal the error. I can be read once. Who does not read me to the end says `cancel`. A stub in a chunk belongs to the reader, who releases it.

Sending me gives me away: a process of its own reads me then. If I am released without having been read or sent, I am cancelled.

`source` answers to `nextOr:` and `cancel:`. `count` is the number of messages that hold me.
"
Class {
	#name : 'CwReadableStream',
	#superclass : 'Object',
	#instVars : [
		'source',
		'chunk',
		'hasChunk',
		'isAtEnd',
		'isStarted',
		'count'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwReadableStream class >> chunks: aCollection [
	"Answer a stream of the elements of aCollection."

	^ self chunksFrom: aCollection asArray readStream
]

{ #category : 'instance creation' }
CwReadableStream class >> chunksFrom: aStream [
	"Answer a stream of the elements of aStream, such as a Generator.

		CwReadableStream chunksFrom: (Generator on: [ :out | 1 to: 10 do: [ :i | out nextPut: i ] ])"

	^ self source: (CwChunkSource on: aStream chunkSize: nil)
]

{ #category : 'instance creation' }
CwReadableStream class >> on: aStream [
	"Answer a stream of what aStream holds, in chunks of 64 KB."

	^ self on: aStream chunkSize: 65536
]

{ #category : 'instance creation' }
CwReadableStream class >> on: aStream chunkSize: anInteger [

	^ self source: (CwChunkSource on: aStream chunkSize: anInteger)
]

{ #category : 'instance creation' }
CwReadableStream class >> source: anObject [

	^ self new
		  source: anObject;
		  yourself
]

{ #category : 'visiting' }
CwReadableStream >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitReadable: self
]

{ #category : 'testing' }
CwReadableStream >> atEnd [
	"Answer whether no chunk follows. This waits until a chunk or the end is there."

	self fill.
	^ isAtEnd
]

{ #category : 'reading' }
CwReadableStream >> bytes [
	"Answer all the bytes that are left. Strings count in UTF-8."

	^ [ ByteArray streamContents: [ :out | self do: [ :each | out nextPutAll: (CwChunkBytes new visit: each) ] ] ] ifCurtailed: [
		  self releaseChunk ]
]

{ #category : 'closing' }
CwReadableStream >> cancel [
	"I do not need the rest. Whoever writes gets an error."

	self cancel: (CwError message: 'The reader cancelled the stream.')
]

{ #category : 'closing' }
CwReadableStream >> cancel: anError [
	"A chunk that I have ready is lost too, with the stubs in it. I am at my end only when the source knows it: if my process is stopped before that, somebody can cancel me again."

	isStarted := true.
	hasChunk ifTrue: [
			hasChunk := false.
			chunk := nil.
			self releaseChunk ].
	isAtEnd ifTrue: [ ^ self ].
	[ source cancel: anError ]
		on: Error
		do: [ :error |
				isAtEnd := true.
				error pass ].
	isAtEnd := true
]

{ #category : 'closing' }
CwReadableStream >> discard: anError [
	"Cancel me when nobody gets the last chunk either, although it was read: give back the stubs in it too."

	self cancel: anError.
	self releaseChunk
]

{ #category : 'reading' }
CwReadableStream >> do: aBlock [
	"Run aBlock with each chunk that is left. If aBlock fails, cancel the rest."

	[ [ self atEnd ] whileFalse: [ aBlock value: self next ] ] ifCurtailed: [ self cancel ]
]

{ #category : 'private' }
CwReadableStream >> fill [
	"Have a chunk ready, or know that there is none."

	| next |
	isStarted := true.
	(hasChunk or: [ isAtEnd ]) ifTrue: [ ^ self ].
	next := source nextOr: [
			        isAtEnd := true.
			        ^ self ].
	chunk := next.
	hasChunk := true
]

{ #category : 'initialization' }
CwReadableStream >> initialize [

	super initialize.
	hasChunk := false.
	isAtEnd := false.
	isStarted := false.
	count := 0
]

{ #category : 'testing' }
CwReadableStream >> isStarted [
	"Answer whether somebody reads me, or read me already."

	^ isStarted
]

{ #category : 'reading' }
CwReadableStream >> next [
	"Answer the next chunk, or nil at the end. This waits until one of them is there."

	| next |
	self fill.
	next := chunk.
	chunk := nil.
	hasChunk := false.
	^ next
]

{ #category : 'printing' }
CwReadableStream >> printOn: aStream [

	super printOn: aStream.
	isAtEnd ifTrue: [ aStream nextPutAll: ' (at end)' ]
]

{ #category : 'references' }
CwReadableStream >> release [
	"One message less holds me. Closing a file is work of the application, so it does not happen in the turn."

	count := count - 1.
	(count = 0 and: [ isStarted not ]) ifTrue: [
			isStarted := true.
			CwTurn executor run: [ self cancel: (CwError message: 'ReadableStream RPC stub was disposed without being consumed') ] ]
]

{ #category : 'private' }
CwReadableStream >> releaseChunk [
	"Nobody uses the last chunk any more. If it came from another session, give back what is in it."

	source chunkPayload release
]

{ #category : 'references' }
CwReadableStream >> retain [

	count := count + 1
]

{ #category : 'initialization' }
CwReadableStream >> source: anObject [

	source := anObject
]

{ #category : 'reading' }
CwReadableStream >> start [
	"Somebody takes me for good. Signal an error if I am taken already."

	isStarted ifTrue: [ CwError typeError: 'Cannot serialize a ReadableStream that was read or sent already.' ].
	isStarted := true
]

{ #category : 'reading' }
CwReadableStream >> text [
	"Answer everything that is left as a string."

	^ self bytes utf8Decoded
]

{ #category : 'reading' }
CwReadableStream >> upToEnd [
	"Answer an array of all chunks that are left. If the stream breaks, nobody gets them, and so I give back what is in them."

	| payloads |
	payloads := OrderedCollection new.
	^ Array streamContents: [ :out |
			  [
				  self do: [ :each |
						  payloads add: source chunkPayload.
						  out nextPut: each ] ] ifCurtailed: [ payloads do: [ :each | each release ] ] ]
]
