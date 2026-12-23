"
I am a `bigint` of JavaScript that is small enough to be a normal number too.

JavaScript does not mix the two kinds: `1n + 1` is an error there. Pharo has one kind of integer. An integer beyond 2^53 - 1 is always written as a bigint, and needs no help from me. A smaller one is written as a number, unless I hold it.

	(CwBigInt value: 5) asInteger

A small bigint that arrives also becomes one of me, so that it goes back as it came.
"
Class {
	#name : 'CwBigInt',
	#superclass : 'Object',
	#instVars : [
		'asInteger'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwBigInt class >> value: anInteger [

	^ self new
		  asInteger: anInteger;
		  yourself
]

{ #category : 'comparing' }
CwBigInt >> = anObject [

	^ self species = anObject species and: [ asInteger = anObject asInteger ]
]

{ #category : 'visiting' }
CwBigInt >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitBigInt: self
]

{ #category : 'converting' }
CwBigInt >> asInteger [

	^ asInteger
]

{ #category : 'initialization' }
CwBigInt >> asInteger: anInteger [

	asInteger := anInteger
]

{ #category : 'comparing' }
CwBigInt >> hash [

	^ asInteger hash
]

{ #category : 'printing' }
CwBigInt >> printOn: aStream [

	aStream
		print: asInteger;
		nextPut: $n
]
