"
I am something of this image that the other side can call. My subclasses say what it answers to.

`count` is the number of references to me. When the last one is released, I say so to the object.
"
Class {
	#name : 'CwTarget',
	#superclass : 'Object',
	#instVars : [
		'count'
	],
	#category : 'CapnWeb-Exposure',
	#package : 'CapnWeb',
	#tag : 'Exposure'
}

{ #category : 'calling' }
CwTarget >> callableAt: anArray [
	"anArray holds a name, or nothing if I am called myself. Answer a block that takes the array of the arguments and runs outside of a turn, or nil if there is nothing to call."

	^ self subclassResponsibility
]

{ #category : 'initialization' }
CwTarget >> initialize [

	super initialize.
	count := 0
]

{ #category : 'references' }
CwTarget >> lastReferenceReleased [
	"By default nobody needs to know."

	
]

{ #category : 'calling' }
CwTarget >> property: aName of: aCwTargetHook [
	"Answer a hook for my property. What I do not expose is undefined, as if it did not exist."

	^ CwValueHook value: CwUndefined default
]

{ #category : 'references' }
CwTarget >> release [

	count := count - 1.
	count = 0 ifTrue: [ self lastReferenceReleased ]
]

{ #category : 'references' }
CwTarget >> retain [

	count := count + 1
]
