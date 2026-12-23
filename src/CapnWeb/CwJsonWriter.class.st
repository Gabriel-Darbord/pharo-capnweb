"
I write nil, booleans, numbers, strings, sequences and dictionaries as JSON, with the same text as `JSON.stringify` in JavaScript.

	CwJsonWriter write: { 1. 2.5. 'text'. nil }

A surrogate that has no partner is written as an escape, because UTF-8 cannot carry it.

An error shows only the beginning of a wrong message. `beginningOf:` stops there: once I have written more than `limit` characters, I run `whenFull` before the next element.
"
Class {
	#name : 'CwJsonWriter',
	#superclass : 'CwValueVisitor',
	#instVars : [
		'stream',
		'limit',
		'whenFull'
	],
	#category : 'CapnWeb-JSON',
	#package : 'CapnWeb',
	#tag : 'JSON'
}

{ #category : 'writing' }
CwJsonWriter class >> beginningOf: anObject [
	"Answer the first characters of the text for anObject, for an error. A wrong message may be long, and nobody needs the rest."

	| limit |
	limit := 1000.
	^ (String streamContents: [ :out |
			   [ :exit |
				   anObject acceptCapnWebVisitor: (self new
						    stream: out;
						    limit: limit whenFull: exit;
						    yourself) ] valueWithExit ]) truncateTo: limit
]

{ #category : 'writing' }
CwJsonWriter class >> write: anObject [

	^ String streamContents: [ :out | self write: anObject on: out ]
]

{ #category : 'writing' }
CwJsonWriter class >> write: anObject on: aStream [

	anObject acceptCapnWebVisitor: (self new
			 stream: aStream;
			 yourself)
]

{ #category : 'private' }
CwJsonWriter >> checkLimit [

	stream position > limit ifTrue: [ whenFull value ]
]

{ #category : 'private' }
CwJsonWriter >> evenDigits: aString of: aFloat point: anInteger [
	"If aFloat is exactly between two numbers with as many digits, JavaScript writes the even one, and Pharo the greater one. Both read back as aFloat."

	| digits exact |
	digits := aString asInteger.
	digits even ifTrue: [ ^ aString ].
	exact := aFloat asTrueFraction * (10 raisedTo: aString size - anInteger).
	^ digits - exact = (1 / 2)
		  ifTrue: [ (digits - 1) printString ]
		  ifFalse: [ aString ]
]

{ #category : 'initialization' }
CwJsonWriter >> initialize [

	super initialize.
	limit := Float infinity.
	whenFull := [ ]
]

{ #category : 'accessing' }
CwJsonWriter >> limit: anInteger whenFull: aBlock [

	limit := anInteger.
	whenFull := aBlock
]

{ #category : 'testing' }
CwJsonWriter >> mustEscape: anInteger [

	^ anInteger < 32 or: [ anInteger = 34 or: [ anInteger = 92 or: [ anInteger between: 16rD800 and: 16rDFFF ] ] ]
]

{ #category : 'accessing' }
CwJsonWriter >> stream: aStream [

	stream := aStream
]

{ #category : 'visiting' }
CwJsonWriter >> visitBoolean: aBoolean [

	stream print: aBoolean
]

{ #category : 'visiting' }
CwJsonWriter >> visitDictionary: aDictionary [

	stream nextPut: ${.
	aDictionary associations
		do: [ :each |
				self checkLimit.
				self visitString: each key.
				stream nextPut: $:.
				each value acceptCapnWebVisitor: self ]
		separatedBy: [ stream nextPut: $, ].
	stream nextPut: $}
]

{ #category : 'visiting' }
CwJsonWriter >> visitFloat: aFloat [

	aFloat isFinite ifFalse: [ self refuse: aFloat ].
	aFloat = 0.0 ifTrue: [ ^ stream nextPut: $0 ].
	aFloat < 0.0 ifTrue: [ stream nextPut: $- ].
	self writePositiveFloat: aFloat abs
]

{ #category : 'visiting' }
CwJsonWriter >> visitInteger: anInteger [

	anInteger printOn: stream base: 10
]

{ #category : 'visiting' }
CwJsonWriter >> visitNil: anUndefinedObject [

	stream nextPutAll: 'null'
]

{ #category : 'visiting' }
CwJsonWriter >> visitSequence: aSequenceableCollection [

	stream nextPut: $[.
	aSequenceableCollection
		do: [ :each |
				self checkLimit.
				each acceptCapnWebVisitor: self ]
		separatedBy: [ stream nextPut: $, ].
	stream nextPut: $]
]

{ #category : 'visiting' }
CwJsonWriter >> visitString: aString [

	| start |
	stream nextPut: $".
	start := 1.
	aString withIndexDo: [ :each :index |
			(self mustEscape: each asInteger) ifTrue: [
					stream next: index - start putAll: aString startingAt: start.
					self writeEscaped: each asInteger.
					start := index + 1 ] ].
	stream
		next: aString size - start + 1 putAll: aString startingAt: start;
		nextPut: $"
]

{ #category : 'private' }
CwJsonWriter >> writeDigits: aString exponent: anInteger [

	self writeDigits: aString point: 1.
	stream nextPut: $e.
	anInteger > 0 ifTrue: [ stream nextPut: $+ ].
	stream print: anInteger
]

{ #category : 'private' }
CwJsonWriter >> writeDigits: aString point: anInteger [
	"The decimal point comes after the first anInteger digits."

	anInteger <= 0 ifTrue: [
			^ stream
				  nextPutAll: '0.';
				  next: anInteger negated put: $0;
				  nextPutAll: aString ].
	anInteger >= aString size ifTrue: [
			^ stream
				  nextPutAll: aString;
				  next: anInteger - aString size put: $0 ].
	stream
		next: anInteger putAll: aString startingAt: 1;
		nextPut: $.;
		next: aString size - anInteger putAll: aString startingAt: anInteger + 1
]

{ #category : 'private' }
CwJsonWriter >> writeEscaped: anInteger [

	| index |
	stream nextPut: $\.
	index := #[ 34 92 8 12 10 13 9 ] indexOf: anInteger.
	index > 0 ifTrue: [ ^ stream nextPut: ('"\bfnrt' at: index) ].
	stream
		nextPut: $u;
		nextPutAll: (anInteger printStringBase: 16 length: 4 padded: true) asLowercase
]

{ #category : 'private' }
CwJsonWriter >> writePositiveFloat: aFloat [
	"Write the shortest digits that read back as aFloat, as JavaScript lays them out. Pharo finds these digits too, and writes them in another way."

	| parts mantissa digits point |
	parts := aFloat printString splitOn: $e.
	mantissa := parts first splitOn: $..
	point := mantissa first size.
	parts size > 1 ifTrue: [ point := point + parts second asInteger ].
	digits := mantissa first , mantissa second.
	[ digits first = $0 ] whileTrue: [
			digits := digits allButFirst.
			point := point - 1 ].
	digits := digits trimRight: [ :each | each = $0 ].
	digits := self evenDigits: digits of: aFloat point: point.
	(point between: -5 and: 21)
		ifTrue: [ self writeDigits: digits point: point ]
		ifFalse: [ self writeDigits: digits exponent: point - 1 ]
]
