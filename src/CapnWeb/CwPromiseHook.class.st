"
I stand for a result that is not there yet. `deferred` will hold the hook that I wait for.

What is called on me waits, and is passed on in the order in which it came. This holds even when the result is there already: a call never overtakes another one.
"
Class {
	#name : 'CwPromiseHook',
	#superclass : 'CwHook',
	#instVars : [
		'deferred'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwPromiseHook class >> on: aCwDeferred [

	^ self new
		  deferred: aCwDeferred;
		  yourself
]

{ #category : 'calling' }
CwPromiseHook >> callPath: anArray with: aCwPayload [

	^ self
		  protect: [ self chain: [ :hook | hook callPath: anArray with: aCwPayload ] orElse: [ aCwPayload release ] ]
		  releasing: aCwPayload
]

{ #category : 'private' }
CwPromiseHook >> chain: aBlock orElse: anotherBlock [
	"Answer a hook for the hook of aBlock, which takes the one that I wait for. If that never comes, run anotherBlock."

	| result executor |
	result := CwDeferred new.
	executor := CwTurn executor.
	executor callAdded.
	deferred
		whenResolved: [ :hook |
				executor callEnded.
				result resolve: ([ aBlock value: hook ]
						 on: Error
						 do: [ :error | CwErrorHook error: error asCapnWebError ]) ]
		whenRejected: [ :error |
				executor callEnded.
				anotherBlock value.
				result reject: error ].
	^ self class on: result
]

{ #category : 'accessing' }
CwPromiseHook >> deferred: aCwDeferred [

	deferred := aCwDeferred
]

{ #category : 'references' }
CwPromiseHook >> dup [

	^ deferred isResolved
		  ifTrue: [ deferred value dup ]
		  ifFalse: [ self chain: [ :hook | hook dup ] orElse: [ ] ]
]

{ #category : 'calling' }
CwPromiseHook >> flush [

	deferred isResolved ifTrue: [ deferred value flush ]
]

{ #category : 'calling' }
CwPromiseHook >> getPath: anArray [

	^ self chain: [ :hook | hook getPath: anArray ] orElse: [ ]
]

{ #category : 'calling' }
CwPromiseHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	^ self
		  protect: [
		  self chain: [ :hook | hook mapPath: anArray captures: aCwPayload instructions: anotherArray ] orElse: [ aCwPayload release ] ]
		  releasing: aCwPayload
]

{ #category : 'accessing' }
CwPromiseHook >> name: aString [

	deferred whenResolved: [ :hook | hook name: aString ] whenRejected: [ :error |  ]
]

{ #category : 'calling' }
CwPromiseHook >> pull [

	| result |
	result := CwDeferred new.
	deferred whenResolved: [ :hook | result follow: hook pull ] whenRejected: [ :error | result reject: error ].
	^ result
]

{ #category : 'private' }
CwPromiseHook >> releaseOnce [

	deferred whenResolved: [ :hook | hook release ] whenRejected: [ :error |  ]
]

{ #category : 'references' }
CwPromiseHook >> whenBroken: aCwBrokenCallback [

	deferred whenResolved: [ :hook | hook whenBroken: aCwBrokenCallback ] whenRejected: [ :error | aCwBrokenCallback fire: error ]
]
