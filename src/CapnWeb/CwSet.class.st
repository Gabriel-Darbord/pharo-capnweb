"
I am a `Set` of JavaScript. I keep the order of my elements, as it does, and I never merge two of them.

A `Set` of Pharo merges what is equal, and two arrays with the same elements are equal in Pharo but are two elements in JavaScript. So a set that arrives is one of me. `includes:` and `remove:` compare as the keys of a `CwMap` do. A `Set` of Pharo can be sent as it is.

	(CwSet withAll: #(1 2)) asSet
"
Class {
	#name : 'CwSet',
	#superclass : 'Collection',
	#instVars : [
		'elements'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwSet class >> new: anInteger [
	"The collections of Pharo ask for a size when they are filled. I grow as needed."

	^ self new
]

{ #category : 'comparing' }
CwSet >> = anObject [

	^ self species = anObject species and: [ elements = anObject elements ]
]

{ #category : 'visiting' }
CwSet >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitSet: self
]

{ #category : 'adding' }
CwSet >> add: anObject [

	^ elements add: anObject
]

{ #category : 'enumerating' }
CwSet >> do: aBlock [

	elements do: aBlock
]

{ #category : 'accessing' }
CwSet >> elements [

	^ elements
]

{ #category : 'comparing' }
CwSet >> hash [

	^ elements hash
]

{ #category : 'testing' }
CwSet >> includes: anObject [

	^ elements anySatisfy: [ :each | CwMap is: each sameKeyAs: anObject ]
]

{ #category : 'initialization' }
CwSet >> initialize [

	super initialize.
	elements := OrderedCollection new
]

{ #category : 'copying' }
CwSet >> postCopy [

	super postCopy.
	elements := elements copy
]

{ #category : 'removing' }
CwSet >> remove: anObject ifAbsent: aBlock [

	| index |
	index := elements findFirst: [ :each | CwMap is: each sameKeyAs: anObject ].
	index = 0 ifTrue: [ ^ aBlock value ].
	^ elements removeAt: index
]

{ #category : 'accessing' }
CwSet >> size [

	^ elements size
]
