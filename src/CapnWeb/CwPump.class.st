"
I bring the chunks of a `CwReadableStream` of this side through a pipe to the other side. A session makes me when it sends such a stream. `id` is the number of the pipe.

I have a process of my own, because reading may wait for a file or for a socket. When one side breaks, I tell the other one, and the chunk that I was writing is given back with its stubs. When the session ends, it stops me.

Only one process may use the stream at a time. A `Generator` exchanges the stack of its block with that of its reader, and loses one of them if somebody closes it in between. So when I am stopped, my process ends at the next chunk, or where it waits, and only then the stream is closed.
"
Class {
	#name : 'CwPump',
	#superclass : 'Object',
	#instVars : [
		'session',
		'id',
		'stream',
		'writer',
		'process',
		'isStopped'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwPump class >> session: aCwSession id: anInteger stream: aCwReadableStream writer: aCwWritableStream [

	^ self new
		  session: aCwSession
		  id: anInteger
		  stream: aCwReadableStream
		  writer: aCwWritableStream;
		  yourself
]

{ #category : 'private' }
CwPump >> copyChunks [

	[ isStopped or: [ stream atEnd ] ] whileFalse: [
			writer nextPut: stream next.
			stream releaseChunk ].
	isStopped ifFalse: [ writer close ]
]

{ #category : 'private' }
CwPump >> discardStreamIn: aCwExecutor [
	"Closing a stream is work of the application."

	aCwExecutor run: [ stream discard: (CwError message: 'The reader is gone.') ]
]

{ #category : 'running' }
CwPump >> drop [
	"The message that needed me cannot be sent."

	writer abort.
	self stop.
	session pumpEnded: self
]

{ #category : 'private' }
CwPump >> failWith: anError [
	"What was read before the error still arrives, except for the chunk that could not be written. If I am stopped, who stopped me takes care of the stream."

	isStopped ifTrue: [ ^ self ].
	writer flush.
	stream discard: anError.
	writer abort: (session errorFrom: anError)
]

{ #category : 'accessing' }
CwPump >> id [

	^ id
]

{ #category : 'initialization' }
CwPump >> initialize [

	super initialize.
	isStopped := false
]

{ #category : 'private' }
CwPump >> run [
	"This is the whole life of my process."

	[ self copyChunks ]
		on: Warning , (Exception - Notification)
		do: [ :error | self failWith: error ].
	session pumpEnded: self
]

{ #category : 'initialization' }
CwPump >> session: aCwSession id: anInteger stream: aCwReadableStream writer: aCwWritableStream [

	session := aCwSession.
	id := anInteger.
	stream := aCwReadableStream.
	writer := aCwWritableStream
]

{ #category : 'running' }
CwPump >> start [

	process := [ self run ] forkAt: Processor userBackgroundPriority named: 'Cap''n Web stream'
]

{ #category : 'running' }
CwPump >> stop [
	"The session is over, or the message that needed me cannot be sent. My process may stop while a chunk waits for room. If it is busy for longer than a second, the block of a stream does not come to its next chunk, and has to end where it is."

	| executor |
	isStopped := true.
	executor := CwTurn executor.
	process ifNil: [ ^ self discardStreamIn: executor ].
	CwTurn stop: process patience: 1000 then: [ self discardStreamIn: executor ]
]
