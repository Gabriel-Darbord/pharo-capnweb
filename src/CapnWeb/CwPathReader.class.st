"
I follow a path through a value, as far as it is data.

	(CwPathReader new follow: #('user' 'name') from: value) value

An array takes only an index, and an object only the names of its own properties. Everything else has no property at all: I never ask an object of Pharo for something.

When the path meets a stub, I stop there. `stub` is that stub then, and `path` what is left of the path for it. Otherwise `stub` is nil and `value` is the value at the end.
"
Class {
	#name : 'CwPathReader',
	#superclass : 'CwValueVisitor',
	#instVars : [
		'path',
		'value',
		'stub'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'reading' }
CwPathReader >> follow: anArray from: anObject [

	path := anArray.
	value := anObject.
	[ path isEmpty or: [ stub isNotNil ] ] whileFalse: [ self visit: value ].
	stub ifNil: [ self visit: value ]
]

{ #category : 'testing' }
CwPathReader >> isAtEnd [
	"A promise is not a value yet, so a path that ends at one goes on behind it."

	^ path isEmpty and: [ stub isNil or: [ stub isPromise not ] ]
]

{ #category : 'accessing' }
CwPathReader >> path [

	^ path
]

{ #category : 'private' }
CwPathReader >> refuse: anObject [

	self step: [ :name | CwUndefined default ]
]

{ #category : 'private' }
CwPathReader >> refuse: aString named: aName [

	CwError typeError: ('Cannot read properties of {1} (reading ''{2}'')' format: {
				 aString.
				 aName })
]

{ #category : 'private' }
CwPathReader >> step: aBlock [
	"Go to the part of the value that aBlock answers for the next name."

	| name |
	path ifEmpty: [ ^ self ].
	name := path first.
	path := path allButFirst.
	value := aBlock value: name
]

{ #category : 'accessing' }
CwPathReader >> stub [

	^ stub
]

{ #category : 'evaluating' }
CwPathReader >> value [

	^ value
]

{ #category : 'visiting' }
CwPathReader >> visitDictionary: aDictionary [
	"The instructions of a `map:` can follow the same path again and again, so a long name has its price."

	self step: [ :name |
			| key |
			key := name asString.
			CwTurn executor spend: key size // 16.
			aDictionary at: key ifAbsent: [ CwUndefined default ] ]
]

{ #category : 'visiting' }
CwPathReader >> visitNil: anUndefinedObject [

	self step: [ :name | self refuse: 'null' named: name ]
]

{ #category : 'visiting' }
CwPathReader >> visitPromise: aCwPromise [

	stub := aCwPromise
]

{ #category : 'visiting' }
CwPathReader >> visitSequence: anArray [

	self step: [ :index |
			index isInteger
				ifTrue: [ anArray at: index + 1 ifAbsent: [ CwUndefined default ] ]
				ifFalse: [ CwUndefined default ] ]
]

{ #category : 'visiting' }
CwPathReader >> visitStub: aCwStub [

	stub := aCwStub
]

{ #category : 'visiting' }
CwPathReader >> visitUndefined: aCwUndefined [

	self step: [ :name | self refuse: 'undefined' named: name ]
]
