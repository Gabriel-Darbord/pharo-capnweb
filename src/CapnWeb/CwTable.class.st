"
I am a dictionary for keys that somebody else chooses.

	CwTable new at: 'name' put: 'Ada'; at: 'name'

The hash of a string in Pharo is the same in every image, and easy to compute backwards. So a program can make thousands of strings with one hash. In a `Dictionary` they all want the same place, and each access compares its key with all the others.

I compute another hash for a string, with a number that nobody outside of this image knows. Nobody can tell then which keys want the same place, so an access takes the same short time for all of them. The number changes when the image starts. Each table keeps the one that it began with.

A key that is not a string has the hash that it gives itself. `CwIdTable` is for numbers.
"
Class {
	#name : 'CwTable',
	#superclass : 'Dictionary',
	#instVars : [
		'multiplier'
	],
	#classVars : [
		'Secret'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'class initialization' }
CwTable class >> initialize [

	Secret := nil.
	SessionManager default registerUserClassNamed: self name
]

{ #category : 'accessing' }
CwTable class >> prime [
	"The largest prime below 2^30. The square of a smaller number is still a small integer."

	^ 1073741789
]

{ #category : 'accessing' }
CwTable class >> secret [
	"Answer a number that nobody can guess. It is large, so that already a second character changes the whole hash."

	^ Secret ifNil: [
			  | random |
			  random := Random new.
			  random useUnixRandomGeneratorSeed.
			  Secret := random nextIntegerBetween: 16r1000000 and: self prime - 1 ]
]

{ #category : 'system startup' }
CwTable class >> startUp: isImageStarting [
	"The copies of a saved image must not share the secret."

	isImageStarting ifTrue: [ Secret := nil ]
]

{ #category : 'private' }
CwTable >> hashOf: anObject [

	^ anObject isString
		  ifTrue: [ self hashOfString: anObject ]
		  ifFalse: [ anObject hash ]
]

{ #category : 'private' }
CwTable >> hashOfString: aString [
	"The characters are the coefficients of a polynomial, and the secret is the place where I compute it. Two strings have the same hash for a few secrets only, whatever they are."

	| prime result |
	prime := self class prime.
	result := 1.
	1 to: aString size do: [ :index | result := result * multiplier + (aString at: index) asInteger \\ prime ].
	^ result
]

{ #category : 'initialization' }
CwTable >> initialize: aCapacity [

	super initialize: aCapacity.
	multiplier := self class secret
]

{ #category : 'private' }
CwTable >> mix: anInteger [
	"Spread numbers that follow each other. Otherwise whole rows of them would meet in the table."

	| result |
	result := anInteger bitAnd: 16r3FFFFFFF.
	result := (result bitXor: (result bitShift: -15)) * 16r2C1B3C6D bitAnd: 16r3FFFFFFF.
	result := (result bitXor: (result bitShift: -12)) * 16r297A2D39 bitAnd: 16r3FFFFFFF.
	^ result bitXor: (result bitShift: -15)
]

{ #category : 'private' }
CwTable >> rehash [
	"What I inherit asks my species for a new table, and that one puts the keys at other places."

	self growTo: self capacity
]

{ #category : 'private' }
CwTable >> scanFor: anObject [
	"Answer the place of the key anObject, or the free place where it belongs. There is always a free one, because I grow in time."

	| index element |
	index := (self mix: (self hashOf: anObject)) \\ array size + 1.
	[ (element := array at: index) isNil or: [ element key = anObject ] ] whileFalse: [ index := index \\ array size + 1 ].
	^ index
]

{ #category : 'private' }
CwTable >> scanForEmptySlotFor: anObject [
	"The key is not there yet, so this is the same."

	^ self scanFor: anObject
]

{ #category : 'private' }
CwTable >> species [
	"I am equal to any other dictionary with the same entries."

	^ Dictionary
]
