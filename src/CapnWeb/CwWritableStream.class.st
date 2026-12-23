"
I am a `WritableStream` of JavaScript: a place for chunks, on one side, which the other side fills.

	file := 'copy.jpg' asFileReference binaryWriteStream.
	(api call: 'download' with: 'photo.jpg' with: (CwWritableStream on: file)) wait.

	CwWritableStream do: [ :chunk | chunk traceCr ]

`on:` writes the chunks to a Pharo stream, and closes it at the end. `do:` gives each chunk to a block. The blocks run one at a time, in the order of the chunks, among the calls of the session. Exactly one of the two last blocks of `do:whenClosed:whenAborted:` runs at the end: the second one if the writer stopped, was lost, or if a chunk could not be written.

An exposed method gets me when the other side sends a stream, and writes like this:

	stream nextPut: 'a chunk'; nextPut: #[1 2 3]; close

`nextPut:` waits only if too much is on its way. So an error over there is signalled by a later `nextPut:`, or by `close`, which waits until everything arrived. `flush` waits too, and leaves me open. `abort:` ends without the rest. Whoever forgets to close me aborts me: this happens when the method returns.

Sending me gives me away. A stub in a chunk that comes to a block is released when the block ends: `dup` keeps it.

`writer` is a `CwHookWriter`. It decides how many chunks may be on their way.
"
Class {
	#name : 'CwWritableStream',
	#superclass : 'Object',
	#instVars : [
		'writer'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwWritableStream class >> do: aBlock [
	"Answer a stream that gives each chunk to aBlock."

	^ self do: aBlock whenClosed: [ ] whenAborted: [ :error |  ]
]

{ #category : 'instance creation' }
CwWritableStream class >> do: aBlock whenClosed: closeBlock whenAborted: abortBlock [
	"aBlock takes each chunk. At the end one of the two others runs: abortBlock takes the reason, an error or what the writer gave."

	^ self hook: (CwWritableHook on: (CwApplicationSink write: aBlock close: closeBlock abort: abortBlock))
]

{ #category : 'instance creation' }
CwWritableStream class >> hook: aCwHook [
	"Answer a stream for the reference that came in a message. For the library itself."

	^ self writer: (CwHookWriter on: aCwHook)
]

{ #category : 'instance creation' }
CwWritableStream class >> on: aStream [
	"Answer a stream that writes each chunk to a Pharo stream, and closes it at the end in any case. A binary stream takes byte arrays, and a stream of characters takes strings."

	^ self do: [ :chunk | self write: chunk on: aStream ] whenClosed: [ aStream close ] whenAborted: [ :error | aStream close ]
]

{ #category : 'instance creation' }
CwWritableStream class >> write: aChunk on: aStream [
	"A file could take a number as a byte, or an array as characters. That is never what is meant."

	(aChunk isString or: [ aChunk isKindOf: ByteArray ]) ifTrue: [ ^ aStream nextPutAll: aChunk ].
	aStream nextPutAll: (CwChunkBytes new visit: aChunk)
]

{ #category : 'instance creation' }
CwWritableStream class >> writer: anObject [

	^ self new
		  writer: anObject;
		  yourself
]

{ #category : 'closing' }
CwWritableStream >> abort [

	self abort: (CwError message: 'WritableStream was aborted')
]

{ #category : 'closing' }
CwWritableStream >> abort: aReason [
	"End me without the rest. aReason is an error, or a string. This does not wait."

	writer abort: aReason
]

{ #category : 'visiting' }
CwWritableStream >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitWritable: self
]

{ #category : 'closing' }
CwWritableStream >> close [
	"Wait until every chunk has arrived, then end me. If one of them could not be written, signal the error."

	writer close
]

{ #category : 'writing' }
CwWritableStream >> flush [
	"Wait until every chunk has arrived. If one of them could not be written, signal the error."

	writer waitForAnswers
]

{ #category : 'references' }
CwWritableStream >> liveHook [
	"A reference for a message. For the library itself."

	^ writer liveHook
]

{ #category : 'writing' }
CwWritableStream >> nextPut: aChunk [
	"Write any value that a call can send. This waits if much is on its way."

	writer write: aChunk.
	^ aChunk
]

{ #category : 'initialization' }
CwWritableStream >> writer: anObject [

	writer := anObject
]
