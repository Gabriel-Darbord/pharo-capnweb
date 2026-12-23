"
I am the `Headers` of JavaScript: names in lower case, sorted, and the values of one name joined with a comma. Only `set-cookie` keeps its values apart.

	CwHeaders new
		at: 'Content-Type' add: 'text/plain';
		at: 'content-type'

`ZnHeaders` can also be sent as they are.
"
Class {
	#name : 'CwHeaders',
	#superclass : 'Object',
	#instVars : [
		'pairs'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwHeaders class >> fromZnHeaders: aZnHeaders [

	| headers |
	headers := self new.
	aZnHeaders headersDo: [ :name :value | headers at: name add: value asString ].
	^ headers
]

{ #category : 'instance creation' }
CwHeaders class >> withPairs: aCollection [

	| headers |
	headers := self new.
	aCollection do: [ :each | headers at: each first add: each second ].
	^ headers
]

{ #category : 'comparing' }
CwHeaders >> = anObject [

	^ self species = anObject species and: [ self pairs = anObject pairs ]
]

{ #category : 'visiting' }
CwHeaders >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitHeaders: self
]

{ #category : 'converting' }
CwHeaders >> asZnHeaders [

	| headers |
	headers := ZnHeaders new.
	pairs do: [ :each | headers at: each first add: each second ].
	^ headers
]

{ #category : 'accessing' }
CwHeaders >> at: aString [

	^ self at: aString ifAbsent: [ KeyNotFound signalFor: aString ]
]

{ #category : 'accessing' }
CwHeaders >> at: aString add: aValue [
	"Refuse what would end the line of a header, as JavaScript does: a header must not be able to carry another one."

	| value |
	value := aValue trimBoth.
	(self isValidName: aString) ifFalse: [ CwError typeError: 'Invalid header name.' ].
	(value includesAny: {
			 Character cr.
			 Character lf.
			 Character null }) ifTrue: [ CwError typeError: 'Invalid header value.' ].
	pairs add: {
			aString asLowercase.
			value }.
	^ aValue
]

{ #category : 'accessing' }
CwHeaders >> at: aString ifAbsent: aBlock [

	| values |
	values := self valuesAt: aString.
	values ifEmpty: [ ^ aBlock value ].
	^ ', ' join: values
]

{ #category : 'accessing' }
CwHeaders >> at: aString put: aValue [

	self removeName: aString.
	^ self at: aString add: aValue
]

{ #category : 'comparing' }
CwHeaders >> hash [

	^ self pairs hash
]

{ #category : 'testing' }
CwHeaders >> includesName: aString [

	^ (self valuesAt: aString) isNotEmpty
]

{ #category : 'initialization' }
CwHeaders >> initialize [

	super initialize.
	pairs := OrderedCollection new
]

{ #category : 'testing' }
CwHeaders >> isEmpty [

	^ pairs isEmpty
]

{ #category : 'testing' }
CwHeaders >> isValidName: aString [

	^ aString isNotEmpty and: [
		  aString allSatisfy: [ :each | each asInteger < 128 and: [ each isAlphaNumeric or: [ '!#$%&''*+-.^_`|~' includes: each ] ] ] ]
]

{ #category : 'accessing' }
CwHeaders >> pairs [
	"Answer the names and values as JavaScript lists them. Sorting brings equal names together, and keeps their order."

	| result |
	result := OrderedCollection new.
	(pairs asArray sort: [ :a :b | a first <= b first ]) do: [ :each |
			(result isNotEmpty and: [ result last first = each first and: [ each first ~= 'set-cookie' ] ])
				ifTrue: [ result last second add: each second ]
				ifFalse: [
						result add: {
								each first.
								(OrderedCollection with: each second) } ] ].
	^ result
		  collect: [ :each |
				  {
					  each first.
					  (', ' join: each second) } ]
		  as: Array
]

{ #category : 'copying' }
CwHeaders >> postCopy [

	super postCopy.
	pairs := pairs collect: [ :each |
			         {
				         each first copy.
				         each second copy } ]
]

{ #category : 'printing' }
CwHeaders >> printOn: aStream [

	super printOn: aStream.
	self pairs printElementsOn: aStream
]

{ #category : 'removing' }
CwHeaders >> removeName: aString [

	| name |
	name := aString asLowercase.
	pairs removeAllSuchThat: [ :each | each first = name ]
]

{ #category : 'accessing' }
CwHeaders >> valuesAt: aString [

	| name |
	name := aString asLowercase.
	^ pairs select: [ :each | each first = name ] thenCollect: [ :each | each second ]
]
