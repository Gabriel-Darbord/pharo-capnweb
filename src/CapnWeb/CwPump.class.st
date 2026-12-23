"
I bring the chunks of a `CwReadableStream` of this side through a pipe to the other side. A session makes me when it sends such a stream. `id` is the number of the pipe.

I have a process of my own, because reading may wait for a file or for a socket. When one side breaks, I tell the other one. When the session ends, it stops me.
"
Class {
	#name : 'CwPump',
	#superclass : 'Object',
	#instVars : [
		'session',
		'id',
		'stream',
		'writer',
		'process'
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

	[ stream atEnd ] whileFalse: [
			writer nextPut: stream next.
			stream releaseChunk ].
	writer close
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
	"What was read before the error still arrives."

	writer waitForAnswers.
	stream cancel: anError.
	writer abort: (session errorFrom: anError)
]

{ #category : 'accessing' }
CwPump >> id [

	^ id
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
	"The session is over, or the message that needed me cannot be sent."

	process ifNotNil: [ CwTurn stop: process ].
	CwTurn executor run: [ stream cancel ]
]
