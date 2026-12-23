"
I read JSON text as RFC 8259 and JavaScript define it, and I refuse everything else.

	CwJsonReader parse: '{""a"":[1,2.5,null]}'

An object becomes a `CwRecord`, which is an `OrderedDictionary`, an array an `Array`, null becomes nil. A number becomes what `JSON.parse` makes of it, the nearest double. If that double is a safe integer (at most 2^53 - 1 in absolute value) I answer an `Integer`, otherwise a `Float`.

A short text can stand for much more memory: `{}` takes two characters, and an empty dictionary more than a hundred times as much. So with `parse:limits:` I count while I read, and stop at the first value that is too much. `steps` is my work, one step for each value and each key. `size` is about how many bytes my result takes. At `pause` I let the other processes run.

STON, which every Pharo image has, also reads JSON. I do not use it, because it also creates objects of any class that the text names, follows references, and has no limit on the depth. My text comes from a peer that nobody trusts.
"
Class {
	#name : 'CwJsonReader',
	#superclass : 'Object',
	#instVars : [
		'source',
		'position',
		'maxDepth',
		'depth',
		'steps',
		'size',
		'pause',
		'limits'
	],
	#category : 'CapnWeb-JSON',
	#package : 'CapnWeb',
	#tag : 'JSON'
}

{ #category : 'reading' }
CwJsonReader class >> on: aString limits: aCwLimits [
	"Answer a reader, for those who also ask what it was to `read` the text."

	^ self new
		  source: aString;
		  limits: aCwLimits;
		  yourself
]

{ #category : 'reading' }
CwJsonReader class >> parse: aString [

	^ self new
		  source: aString;
		  read
]

{ #category : 'reading' }
CwJsonReader class >> parse: aString limits: aCwLimits [
	"Refuse a text that is nested too deeply, takes too much work, or needs too much memory."

	^ (self on: aString limits: aCwLimits) read
]

{ #category : 'private' }
CwJsonReader >> fail: aString [

	^ CwError syntaxError: (String streamContents: [ :out |
				   out
					   nextPutAll: 'Invalid JSON at position ';
					   print: position;
					   nextPutAll: ': ';
					   nextPutAll: aString ])
]

{ #category : 'initialization' }
CwJsonReader >> initialize [

	super initialize.
	position := 1.
	depth := 0.
	maxDepth := 1024.
	steps := 0.
	size := 0.
	pause := 1000.
	limits := CwLimits unlimited
]

{ #category : 'accessing' }
CwJsonReader >> limits: aCwLimits [

	limits := aCwLimits.
	maxDepth := aCwLimits maxJsonDepth
]

{ #category : 'private' }
CwJsonReader >> nest: aBlock [

	| value |
	depth := depth + 1.
	depth > maxDepth ifTrue: [ CwError typeError: 'The JSON text is nested too deeply.' ].
	value := aBlock value.
	depth := depth - 1.
	^ value
]

{ #category : 'reading - numbers' }
CwJsonReader >> numberFrom: aString exponent: anInteger [
	"Answer the number whose digits are aString, times ten to the power anInteger, rounded to the nearest double.
	770 digits decide how a double is rounded, together with whether anything follows them. So the work has a limit, however many digits a peer sends. It still is much more work than a short number."

	| digits exponent magnitude float |
	self spend: aString size // 16 + ((anInteger abs min: 400) // 40) size: 0.
	digits := aString trimLeft: [ :each | each = $0 ].
	digits isEmpty ifTrue: [ ^ 0 ].
	magnitude := digits size + anInteger.
	magnitude > 310 ifTrue: [ ^ Float infinity ].
	magnitude < -330 ifTrue: [ ^ 0 ].
	exponent := anInteger.
	digits size > 770 ifTrue: [
			exponent := exponent + digits size - 771.
			digits := (digits first: 770) , ((digits allButFirst: 770) detectMax: [ :each | each ]) asString ].
	float := (digits asInteger * (10 raisedTo: exponent)) asFloat.
	^ (float isFinite and: [ float abs <= 9007199254740991.0 and: [ float fractionPart = 0.0 ] ])
		  ifTrue: [ float asInteger ]
		  ifFalse: [ float ]
]

{ #category : 'private' }
CwJsonReader >> peekCode [
	"Answer the code of the current character, or 0 at the end. A real 0 is never valid outside a string, so the two need no distinction."

	^ position > source size
		  ifTrue: [ 0 ]
		  ifFalse: [ (source at: position) asInteger ]
]

{ #category : 'reading' }
CwJsonReader >> read [

	| value |
	self skipSpaces.
	value := self readValue.
	self skipSpaces.
	position > source size ifFalse: [ self fail: 'text after the value' ].
	^ value
]

{ #category : 'reading' }
CwJsonReader >> readArray [

	self spend: 0 size: CwHolding sizeOfArray.
	^ Array streamContents: [ :out | self readItemsUntil: $] do: [ out nextPut: self readValue ] ]
]

{ #category : 'reading - numbers' }
CwJsonReader >> readDigits [

	| start |
	start := position.
	[ self peekCode between: 48 and: 57 ] whileTrue: [ position := position + 1 ].
	position = start ifTrue: [ self fail: 'a digit was expected' ].
	^ source copyFrom: start to: position - 1
]

{ #category : 'reading - strings' }
CwJsonReader >> readEscape [

	| code index |
	code := self peekCode.
	position := position + 1.
	code = 117 ifTrue: [ ^ self readUnicodeEscape ].
	index := #[ 34 92 47 98 102 110 114 116 ] indexOf: code.
	index = 0 ifTrue: [ self fail: 'unknown escape' ].
	^ Character value: (#[ 34 92 47 8 12 10 13 9 ] at: index)
]

{ #category : 'reading - strings' }
CwJsonReader >> readEscapedStringFrom: start [
	"The text from start to the current position holds nothing special."

	| code |
	^ String streamContents: [ :out |
			  out next: position - start putAll: source startingAt: start.
			  [ (code := self peekCode) = 34 ] whileFalse: [
					  code < 32 ifTrue: [ self fail: 'a string holds a control character or has no end' ].
					  position := position + 1.
					  out nextPut: (code = 92
							   ifTrue: [ self readEscape ]
							   ifFalse: [ Character value: code ]) ].
			  position := position + 1 ]
]

{ #category : 'reading - numbers' }
CwJsonReader >> readExponent [
	"More than ten digits say no more than that the number is infinite or zero."

	| negative value |
	position := position + 1.
	negative := self peekCode = 45.
	(negative or: [ self peekCode = 43 ]) ifTrue: [ position := position + 1 ].
	value := ((self readDigits trimLeft: [ :each | each = $0 ]) truncateTo: 10) asInteger ifNil: [ 0 ].
	^ negative
		  ifTrue: [ value negated ]
		  ifFalse: [ value ]
]

{ #category : 'reading - strings' }
CwJsonReader >> readHexadecimal [

	| value digit code |
	value := 0.
	4 timesRepeat: [
			code := self peekCode.
			digit := code < 128
				         ifTrue: [ (Character value: code) asUppercase digitValue ]
				         ifFalse: [ -1 ].
			(digit between: 0 and: 15) ifFalse: [ self fail: 'four hexadecimal digits were expected' ].
			value := value * 16 + digit.
			position := position + 1 ].
	^ value
]

{ #category : 'reading' }
CwJsonReader >> readItemsUntil: aCharacter do: aBlock [

	position := position + 1.
	self skipSpaces.
	self peekCode = aCharacter asInteger ifTrue: [
			position := position + 1.
			^ self ].
	[
		aBlock value.
		self skipSpaces.
		self peekCode = 44 ] whileTrue: [
			position := position + 1.
			self skipSpaces ].
	self skip: aCharacter orFail: 'a comma or the end was expected'
]

{ #category : 'reading - numbers' }
CwJsonReader >> readNumber [

	| negative whole fraction exponent value |
	negative := self peekCode = 45.
	negative ifTrue: [ position := position + 1 ].
	whole := self readDigits.
	(whole size > 1 and: [ whole first = $0 ]) ifTrue: [ self fail: 'a number starts with 0' ].
	fraction := self peekCode = 46
		            ifTrue: [
				            position := position + 1.
				            self readDigits ]
		            ifFalse: [ '' ].
	exponent := ('eE' includes: (Character value: self peekCode))
		            ifTrue: [ self readExponent ]
		            ifFalse: [ 0 ].
	value := (fraction isEmpty and: [ exponent = 0 and: [ whole size < 16 ] ])
		         ifTrue: [ whole asInteger ]
		         ifFalse: [ self numberFrom: whole , fraction exponent: exponent - fraction size ].
	^ negative
		  ifTrue: [ value negated ]
		  ifFalse: [ value ]
]

{ #category : 'reading' }
CwJsonReader >> readObject [

	| object key |
	self spend: 0 size: CwHolding sizeOfDictionary.
	object := CwRecord new.
	self readItemsUntil: $} do: [
			self peekCode = 34 ifFalse: [ self fail: 'a key was expected' ].
			key := self readString.
			self spend: 1 size: (CwHolding sizeOfKey: key).
			self skipSpaces.
			self skip: $: orFail: 'a colon was expected'.
			self skipSpaces.
			object at: key put: self readValue ].
	^ object
]

{ #category : 'reading - strings' }
CwJsonReader >> readString [

	| start code |
	position := position + 1.
	start := position.
	[
		code := self peekCode.
		code < 32 or: [ code = 34 or: [ code = 92 ] ] ] whileFalse: [ position := position + 1 ].
	code = 34 ifFalse: [ ^ self readEscapedStringFrom: start ].
	position := position + 1.
	^ source copyFrom: start to: position - 2
]

{ #category : 'reading' }
CwJsonReader >> readStringValue [

	| string |
	string := self readString.
	self spend: 0 size: (CwHolding sizeOfString: string).
	^ string
]

{ #category : 'reading - strings' }
CwJsonReader >> readUnicodeEscape [
	"JSON writes a character beyond 16rFFFF as two escapes, a high and a low surrogate. One that stands alone is kept as it is."

	| high low start |
	high := self readHexadecimal.
	(high between: 16rD800 and: 16rDBFF) ifFalse: [ ^ Character value: high ].
	start := position.
	(self peekCode = 92 and: [
			 position := position + 1.
			 self peekCode = 117 ]) ifTrue: [
			position := position + 1.
			low := self readHexadecimal.
			(low between: 16rDC00 and: 16rDFFF) ifTrue: [ ^ Character value: high - 16rD800 * 16r400 + (low - 16rDC00) + 16r10000 ] ].
	position := start.
	^ Character value: high
]

{ #category : 'reading' }
CwJsonReader >> readValue [

	| code |
	self spend: 1 size: CwHolding sizeOfValue.
	code := self peekCode.
	code = 34 ifTrue: [ ^ self readStringValue ].
	code = 91 ifTrue: [ ^ self nest: [ self readArray ] ].
	code = 123 ifTrue: [ ^ self nest: [ self readObject ] ].
	(code = 45 or: [ code between: 48 and: 57 ]) ifTrue: [ ^ self readNumber ].
	code = 110 ifTrue: [ ^ self readWord: 'null' as: nil ].
	code = 116 ifTrue: [ ^ self readWord: 'true' as: true ].
	code = 102 ifTrue: [ ^ self readWord: 'false' as: false ].
	^ self fail: 'a value was expected'
]

{ #category : 'reading' }
CwJsonReader >> readWord: aString as: anObject [

	aString do: [ :each | self skip: each orFail: aString , ' was expected' ].
	^ anObject
]

{ #category : 'accessing' }
CwJsonReader >> size [
	"About how many bytes the value takes in memory."

	^ size
]

{ #category : 'private' }
CwJsonReader >> skip: aCharacter orFail: aString [

	self peekCode = aCharacter asInteger ifFalse: [ self fail: aString ].
	position := position + 1
]

{ #category : 'private' }
CwJsonReader >> skipSpaces [

	| code |
	[
		code := self peekCode.
		code = 32 or: [ code = 10 or: [ code = 13 or: [ code = 9 ] ] ] ] whileTrue: [ position := position + 1 ]
]

{ #category : 'accessing' }
CwJsonReader >> source: aString [

	source := aString
]

{ #category : 'private' }
CwJsonReader >> spend: anInteger size: anotherInteger [
	"Count some work, and some memory for the result. Who sends a long message may not stop the others meanwhile."

	steps := steps + anInteger.
	steps > limits maxSteps ifTrue: [ limits tooMuchWork signal ].
	size := size + anotherInteger.
	size > limits maxWaitingBytes ifTrue: [ limits tooMuchMemory signal ].
	steps < pause ifTrue: [ ^ self ].
	pause := steps + 1000.
	Processor yield
]

{ #category : 'accessing' }
CwJsonReader >> steps [
	"How much work it was to read the value."

	^ steps
]
