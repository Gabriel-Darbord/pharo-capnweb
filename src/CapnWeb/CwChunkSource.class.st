"
I read the chunks of a `CwReadableStream` from a Pharo stream. With a `chunkSize`, a chunk is that many bytes or characters. Without one, each element of the stream is a chunk.

I close the stream at its end, or when nobody wants the rest.
"
Class {
	#name : 'CwChunkSource',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'chunkSize'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwChunkSource class >> on: aStream chunkSize: anIntegerOrNil [

	^ self new
		  stream: aStream chunkSize: anIntegerOrNil;
		  yourself
]

{ #category : 'reading' }
CwChunkSource >> cancel: anError [

	stream close
]

{ #category : 'reading' }
CwChunkSource >> chunkPayload [
	"What is in a chunk belongs to the application, so there is nothing to give back."

	^ CwPayload empty
]

{ #category : 'reading' }
CwChunkSource >> nextOr: aBlock [
	"Answer the next chunk, or the value of aBlock at the end."

	stream atEnd ifTrue: [
			stream close.
			^ aBlock value ].
	^ chunkSize ifNil: [ stream next ] ifNotNil: [ stream next: chunkSize ]
]

{ #category : 'initialization' }
CwChunkSource >> stream: aStream chunkSize: anIntegerOrNil [

	stream := aStream.
	chunkSize := anIntegerOrNil
]
