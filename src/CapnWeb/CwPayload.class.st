"
I am the content of one message: the arguments of a call, or its result.

My `value` belongs to me. It shares nothing with the objects of the application, because the two sides of a call must not change the same collection, and because I put results into it.

`hooks` are the references that my value holds, which I give back when I am released. `promises` are the places in my value where a result is still missing.
"
Class {
	#name : 'CwPayload',
	#superclass : 'Object',
	#instVars : [
		'value',
		'hooks',
		'promises'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwPayload class >> copying: anObject [
	"Answer a payload with a copy of anObject. Signal a TypeError if it cannot be sent."

	^ CwCopier new copy: anObject
]

{ #category : 'testing' }
CwPayload >> hasReferences [

	^ hooks isNotEmpty or: [ promises isNotEmpty ]
]

{ #category : 'accessing' }
CwPayload >> hooks [

	^ hooks
]

{ #category : 'initialization' }
CwPayload >> initialize [

	super initialize.
	hooks := OrderedCollection new.
	promises := OrderedCollection new
]

{ #category : 'accessing' }
CwPayload >> promises [

	^ promises
]

{ #category : 'accessing' }
CwPayload >> value [

	^ value
]

{ #category : 'accessing' }
CwPayload >> value: anObject [

	value := anObject
]
