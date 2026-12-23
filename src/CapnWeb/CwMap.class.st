"
I am a `Map` of JavaScript: keys of any type, in the order in which they were added.

A plain object of JavaScript has only strings as keys, and is an `OrderedDictionary` in Pharo. Use me for other keys.

	CwMap new
		at: 1 put: 'one';
		at: 2 put: 'two';
		yourself

I look for a key one by one. If I am large, use what `asDictionary` answers.
"
Class {
	#name : 'CwMap',
	#superclass : 'Object',
	#instVars : [
		'associations'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwMap class >> withAll: aCollectionOfAssociations [

	| map |
	map := self new.
	aCollectionOfAssociations do: [ :each | map add: each ].
	^ map
]

{ #category : 'comparing' }
CwMap >> = anObject [

	^ self species = anObject species and: [ associations = anObject associations ]
]

{ #category : 'visiting' }
CwMap >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitMap: self
]

{ #category : 'adding' }
CwMap >> add: anAssociation [
	"Add an entry at the end, even if an equal key is there. Two arrays with the same elements are two keys in JavaScript."

	^ associations add: anAssociation
]

{ #category : 'converting' }
CwMap >> asDictionary [
	"Of two equal keys, the last one wins."

	| dictionary |
	dictionary := OrderedDictionary new.
	self keysAndValuesDo: [ :key :value | dictionary at: key put: value ].
	^ dictionary
]

{ #category : 'accessing' }
CwMap >> associations [

	^ associations
]

{ #category : 'accessing' }
CwMap >> at: aKey [

	^ self at: aKey ifAbsent: [ KeyNotFound signalFor: aKey ]
]

{ #category : 'accessing' }
CwMap >> at: aKey ifAbsent: aBlock [

	^ (associations detect: [ :each | each key = aKey ] ifNone: [ ^ aBlock value ]) value
]

{ #category : 'accessing' }
CwMap >> at: aKey put: anObject [

	associations detect: [ :each | each key = aKey ] ifFound: [ :each | each value: anObject ] ifNone: [ self add: aKey -> anObject ].
	^ anObject
]

{ #category : 'comparing' }
CwMap >> hash [

	^ associations hash
]

{ #category : 'testing' }
CwMap >> includesKey: anObject [

	^ associations anySatisfy: [ :each | each key = anObject ]
]

{ #category : 'initialization' }
CwMap >> initialize [

	super initialize.
	associations := OrderedCollection new
]

{ #category : 'testing' }
CwMap >> isEmpty [

	^ associations isEmpty
]

{ #category : 'accessing' }
CwMap >> keys [

	^ associations collect: [ :each | each key ] as: Array
]

{ #category : 'enumerating' }
CwMap >> keysAndValuesDo: aBlock [

	associations do: [ :each | aBlock value: each key value: each value ]
]

{ #category : 'copying' }
CwMap >> postCopy [

	super postCopy.
	associations := associations collect: [ :each | each copy ]
]

{ #category : 'printing' }
CwMap >> printOn: aStream [

	super printOn: aStream.
	associations printElementsOn: aStream
]

{ #category : 'accessing' }
CwMap >> size [

	^ associations size
]

{ #category : 'accessing' }
CwMap >> values [

	^ associations collect: [ :each | each value ] as: Array
]
