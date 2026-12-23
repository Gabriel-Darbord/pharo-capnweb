"
I stand for something that failed. Whatever is called on me fails with the same error.

If I am the result of a call, `holding` counts the memory of the error until the other side gives me back.
"
Class {
	#name : 'CwErrorHook',
	#superclass : 'CwHook',
	#instVars : [
		'error',
		'holding'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwErrorHook class >> error: aCwError [

	^ self new
		  error: aCwError;
		  yourself
]

{ #category : 'instance creation' }
CwErrorHook class >> error: aCwError countedFor: aCwExecutor [
	"Answer a hook for the result of a call that failed, which waits in memory for the other side of aCwExecutor."

	^ (self error: aCwError)
		  countFor: aCwExecutor;
		  yourself
]

{ #category : 'instance creation' }
CwErrorHook class >> released [
	"For what is called on something that was released."

	^ self error: (CwError message: 'Attempted to use RPC stub after it has been disposed.')
]

{ #category : 'calling' }
CwErrorHook >> callPath: anArray with: aCwPayload [

	aCwPayload release.
	^ self dup
]

{ #category : 'references' }
CwErrorHook >> countFor: aCwExecutor [
	"Count the memory of my error. If it is too much, aCwExecutor ends the session itself, and I stay what I am."

	self holding: aCwExecutor newHolding.
	[ holding add: (CwPayload copying: error) release size ]
		on: CwError
		do: [ :ignored |  ]
]

{ #category : 'references' }
CwErrorHook >> dup [

	^ self class new
		  error: error;
		  holding: holding;
		  yourself
]

{ #category : 'accessing' }
CwErrorHook >> error: aCwError [

	error := aCwError
]

{ #category : 'calling' }
CwErrorHook >> getPath: anArray [

	^ self dup
]

{ #category : 'accessing' }
CwErrorHook >> holding: aCwHoldingOrNil [
	"What counts the memory of my error, if it is the result of a call."

	holding := aCwHoldingOrNil.
	holding ifNotNil: [ holding retain ]
]

{ #category : 'calling' }
CwErrorHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	aCwPayload release.
	^ self dup
]

{ #category : 'calling' }
CwErrorHook >> pull [

	^ CwDeferred rejected: error
]

{ #category : 'private' }
CwErrorHook >> releaseOnce [

	holding ifNotNil: [ holding release ]
]

{ #category : 'references' }
CwErrorHook >> whenBroken: aCwBrokenCallback [

	aCwBrokenCallback fire: error
]
