"
I let the application make a `CwPromise`, and give it a result later. An exposed method can answer such a promise, when the result comes from somewhere else.

	resolver := CwResolver new.
	button whenClickedDo: [ resolver resolve: 'clicked' ].
	^ resolver promise

The first `resolve:` or `reject:` counts. The value waits in memory for the session in whose call I was made, and `executor` counts it.
"
Class {
	#name : 'CwResolver',
	#superclass : 'Object',
	#instVars : [
		'promise',
		'deferred',
		'executor'
	],
	#category : 'CapnWeb-Stubs',
	#package : 'CapnWeb',
	#tag : 'Stubs'
}

{ #category : 'initialization' }
CwResolver >> initialize [
	"The value will wait in memory for the other side of the session in which I was made, if any."

	super initialize.
	executor := CwTurn do: [ CwTurn executor ].
	deferred := CwDeferred new.
	promise := CwPromise hook: (CwPromiseHook on: deferred)
]

{ #category : 'accessing' }
CwResolver >> promise [

	^ promise
]

{ #category : 'settling' }
CwResolver >> reject: anError [
	"anError is a `CwError`, or any other exception, which the other side sees as an internal error."

	CwTurn do: [ deferred isSettled ifFalse: [ deferred resolve: (CwErrorHook error: anError asCapnWebError countedFor: executor) ] ]
]

{ #category : 'settling' }
CwResolver >> resolve: anObject [
	"anObject is copied, as an argument of a call is. It may be another promise."

	| payload |
	payload := CwPayload copying: anObject.
	CwTurn do: [
			deferred isSettled ifTrue: [ ^ payload release ].
			[ deferred resolve: (CwValueHook payload: (payload countFor: executor)) ]
				on: CwError
				do: [ :error | deferred reject: error ] ]
]
