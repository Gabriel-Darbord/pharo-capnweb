"
I am some memory that this image keeps for the other side of a session: a message that came in, a copy of a value, a blob that arrives. The `executor` of the session adds up all of us, and the session ends when we are too many.

`count` is the number of messages that need the memory. When the last one releases me, the memory counts no longer.
"
Class {
	#name : 'CwHolding',
	#superclass : 'Object',
	#instVars : [
		'executor',
		'size',
		'count'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'estimating' }
CwHolding class >> sizeOfArray [
	"About how many bytes an array takes, without its elements."

	^ 16
]

{ #category : 'estimating' }
CwHolding class >> sizeOfDictionary [
	"About how many bytes an empty dictionary takes. The first entries find their place in it."

	^ 280
]

{ #category : 'estimating' }
CwHolding class >> sizeOfKey: aString [
	"About how many bytes the entry of a dictionary takes, with its key and without its value."

	^ (self sizeOfString: aString) + 24
]

{ #category : 'estimating' }
CwHolding class >> sizeOfString: aString [
	"About how many bytes a string takes. A character counts as one, as it does in the limit for the size of a message."

	^ aString size + 16
]

{ #category : 'estimating' }
CwHolding class >> sizeOfValue [
	"How many bytes the place of a value takes. A number needs no more than that."

	^ 8
]

{ #category : 'counting' }
CwHolding >> add: anInteger [
	"Count more memory. If it is too much, signal an error: the session is about to end."

	size := size + anInteger.
	executor hold: anInteger
]

{ #category : 'initialization' }
CwHolding >> executor: aCwExecutor [

	executor := aCwExecutor
]

{ #category : 'initialization' }
CwHolding >> initialize [

	super initialize.
	size := 0.
	count := 0
]

{ #category : 'references' }
CwHolding >> release [

	count := count - 1.
	count > 0 ifTrue: [ ^ self ].
	executor letGo: size.
	size := 0
]

{ #category : 'references' }
CwHolding >> retain [

	count := count + 1
]
