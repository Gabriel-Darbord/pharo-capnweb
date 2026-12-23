"
I am the reference of a message to a `CwReadableStream`. Nothing can be called on me. I exist to be released: a stream that nobody read or sent by then is cancelled.
"
Class {
	#name : 'CwReadableHook',
	#superclass : 'CwHook',
	#instVars : [
		'stream'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwReadableHook class >> on: aCwReadableStream [

	^ self new
		  stream: aCwReadableStream;
		  yourself
]

{ #category : 'calling' }
CwReadableHook >> callPath: anArray with: aCwPayload [

	aCwPayload release.
	^ CwErrorHook error: (CwError message: 'Cannot call methods on a ReadableStream stub')
]

{ #category : 'references' }
CwReadableHook >> dup [

	^ self class on: stream
]

{ #category : 'calling' }
CwReadableHook >> getPath: anArray [

	^ CwErrorHook error: (CwError message: 'Cannot access properties on a ReadableStream stub')
]

{ #category : 'calling' }
CwReadableHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	aCwPayload release.
	^ CwErrorHook error: (CwError message: 'Cannot use map() on a ReadableStream')
]

{ #category : 'calling' }
CwReadableHook >> pull [

	^ CwDeferred rejected: (CwError message: 'Cannot pull a ReadableStream stub')
]

{ #category : 'private' }
CwReadableHook >> releaseOnce [

	stream release
]

{ #category : 'initialization' }
CwReadableHook >> stream: aCwReadableStream [

	stream := aCwReadableStream.
	stream retain
]

{ #category : 'references' }
CwReadableHook >> whenBroken: aCwBrokenCallback [
	"Who reads the stream hears of its end there."

	
]
