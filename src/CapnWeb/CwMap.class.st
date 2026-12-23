"
I am a `Map` of JavaScript: keys of any type, in the order in which they were added.

A plain object of JavaScript has only strings as keys, and is a `CwRecord` in Pharo, an `OrderedDictionary`. Use me for other keys.

	CwMap new
		at: 1 put: 'one';
		at: 2 put: 'two';
		yourself

I compare two keys as JavaScript does: a text by its characters, a number by its value, and everything else by identity. A bigint is never the same as a number. So `at:` finds an array or a date only if it gets the same object.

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

{ #category : 'comparing' }
CwMap class >> is: anObject sameKeyAs: anotherObject [
	"Compare two keys as a `Map` of JavaScript does: a text by its characters, a number by its value, and everything else by identity. A bigint and a number are never the same."

	anObject == anotherObject ifTrue: [ ^ true ].
	(anObject isString and: [ anotherObject isString ]) ifTrue: [ ^ anObject asString = anotherObject asString ].
	(self isBigInt: anObject) ifTrue: [ ^ (self isBigInt: anotherObject) and: [ anObject asInteger = anotherObject asInteger ] ].
	(self isBigInt: anotherObject) ifTrue: [ ^ false ].
	^ anObject isNumber and: [
		  anotherObject isNumber and: [ anObject = anotherObject or: [ anObject isNaN and: [ anotherObject isNaN ] ] ] ]
]

{ #category : 'comparing' }
CwMap class >> isBigInt: anObject [
	"An integer that no number of JavaScript can hold arrives there as a bigint."

	^ (anObject isKindOf: CwBigInt) or: [ anObject isInteger and: [ anObject abs > 9007199254740991 ] ]
]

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
	"Add an entry at the end, without a look at the keys that are there. So this is fast. `at:put:` replaces the entry with the same key."

	^ associations add: anAssociation
]

{ #category : 'converting' }
CwMap >> asDictionary [
	"A dictionary of Pharo compares its keys with `=`. Of two equal keys, the last one wins."

	| dictionary |
	dictionary := CwRecord new.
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

	^ (associations detect: [ :each | self class is: each key sameKeyAs: aKey ] ifNone: [ ^ aBlock value ]) value
]

{ #category : 'accessing' }
CwMap >> at: aKey put: anObject [

	associations
		detect: [ :each | self class is: each key sameKeyAs: aKey ]
		ifFound: [ :each | each value: anObject ]
		ifNone: [ self add: aKey -> anObject ].
	^ anObject
]

{ #category : 'comparing' }
CwMap >> hash [

	^ associations hash
]

{ #category : 'testing' }
CwMap >> includesKey: anObject [

	^ associations anySatisfy: [ :each | self class is: each key sameKeyAs: anObject ]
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
