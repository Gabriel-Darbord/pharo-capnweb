"
I stand for something that failed. Whatever is called on me fails with the same error.
"
Class {
	#name : 'CwErrorHook',
	#superclass : 'CwHook',
	#instVars : [
		'error'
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
CwErrorHook >> dup [

	^ self class error: error
]

{ #category : 'accessing' }
CwErrorHook >> error: aCwError [

	error := aCwError
]

{ #category : 'calling' }
CwErrorHook >> getPath: anArray [

	^ self dup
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
	"I hold nothing."

	
]

{ #category : 'references' }
CwErrorHook >> whenBroken: aCwBrokenCallback [

	aCwBrokenCallback fire: error
]
