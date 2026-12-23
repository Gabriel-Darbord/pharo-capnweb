"
I let the application make a `CwPromise`, and give it a result later. An exposed method can answer such a promise, when the result comes from somewhere else.

	resolver := CwResolver new.
	button whenClickedDo: [ resolver resolve: 'clicked' ].
	^ resolver promise

The first `resolve:` or `reject:` counts.
"
Class {
	#name : 'CwResolver',
	#superclass : 'Object',
	#instVars : [
		'promise',
		'deferred'
	],
	#category : 'CapnWeb-Stubs',
	#package : 'CapnWeb',
	#tag : 'Stubs'
}

{ #category : 'initialization' }
CwResolver >> initialize [

	super initialize.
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

	deferred reject: anError asCapnWebError
]

{ #category : 'settling' }
CwResolver >> resolve: anObject [
	"anObject is copied, as an argument of a call is. It may be another promise."

	| payload |
	payload := CwPayload copying: anObject.
	CwTurn do: [
			deferred isSettled
				ifTrue: [ payload release ]
				ifFalse: [ deferred resolve: (CwValueHook payload: payload) ] ]
]
