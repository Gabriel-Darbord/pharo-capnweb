"
I stand for a value that does not exist, inside of the block of a `map:`. `number` is the one that my `recorder` gave me. I can be called and passed on. I cannot be waited for, and mean nothing once the block is over.
"
Class {
	#name : 'CwPlaceholderHook',
	#superclass : 'CwHook',
	#instVars : [
		'recorder',
		'number'
	],
	#category : 'CapnWeb-Mapping',
	#package : 'CapnWeb',
	#tag : 'Mapping'
}

{ #category : 'instance creation' }
CwPlaceholderHook class >> recorder: aCwRecorder number: anInteger [

	^ self new
		  recorder: aCwRecorder number: anInteger;
		  yourself
]

{ #category : 'calling' }
CwPlaceholderHook >> callPath: anArray with: aCwPayload [
	"The recorder takes note of the calls in the block. This one comes too late."

	aCwPayload release.
	^ self misused
]

{ #category : 'references' }
CwPlaceholderHook >> dup [

	^ self
]

{ #category : 'calling' }
CwPlaceholderHook >> getPath: anArray [

	anArray ifEmpty: [ ^ self ].
	^ CwCurrentRecorder value ifNil: [ self misused ] ifNotNil: [ :current | current get: self path: anArray ]
]

{ #category : 'calling' }
CwPlaceholderHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	aCwPayload release.
	^ self misused
]

{ #category : 'private' }
CwPlaceholderHook >> misused [

	^ CwErrorHook error: (CwError message:
			   'Attempted to use an abstract placeholder from a mapper function. Please make sure your map function has no side effects.')
]

{ #category : 'references' }
CwPlaceholderHook >> numberFor: aCwRecorder [

	^ recorder == aCwRecorder ifTrue: [ number ]
]

{ #category : 'calling' }
CwPlaceholderHook >> pull [

	^ self misused pull
]

{ #category : 'accessing' }
CwPlaceholderHook >> recorder: aCwRecorder number: anInteger [

	recorder := aCwRecorder.
	number := anInteger
]

{ #category : 'references' }
CwPlaceholderHook >> release [
	"There is nothing to give back, and others may hold me too."

	
]

{ #category : 'private' }
CwPlaceholderHook >> releaseOnce [

	
]

{ #category : 'references' }
CwPlaceholderHook >> whenBroken: aCwBrokenCallback [

	self misused whenBroken: aCwBrokenCallback
]
