Class {
	#name : 'CwJsonTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Values',
	#package : 'CapnWeb-Tests',
	#tag : 'Values'
}

{ #category : 'asserting' }
CwJsonTest >> assert: aString isWrittenAgainAs: anotherString [

	self assert: (CwJsonWriter write: (CwJsonReader parse: aString)) equals: anotherString
]

{ #category : 'asserting' }
CwJsonTest >> assertInvalid: aString [

	self
		should: [ CwJsonReader parse: aString ]
		raise: CwError
		whoseDescriptionIncludes: 'Invalid JSON'
		description: aString
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadConstants [

	self assert: (CwJsonReader parse: ' [ null , true,	false ] ') equals: { nil. true. false }
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadLongNumberRoundsWithAllItsDigits [
	"Exactly half way between two doubles, and a very little more."

	| half |
	half := '9007199254740993'.
	self assert: (CwJsonReader parse: half , '.0') equals: 9007199254740992.0.
	self assert: (CwJsonReader parse: half , '.' , (String new: 2000 withAll: $0) , '1') equals: 9007199254740994.0
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadNumbers [

	self
		assert: (CwJsonReader parse: '[0,-0,5,5.0,-12,1e3,2.5e-1,9007199254740991]')
		equals: { 0. 0. 5. 5. -12. 1000. 0.25. 9007199254740991 }.
	self assert: (CwJsonReader parse: '9007199254740993') equals: 9007199254740992.0.
	self assert: (CwJsonReader parse: '9007199254740992') isFloat.
	self assert: (CwJsonReader parse: '5e-324') equals: Float fminDenormalized.
	self assert: (CwJsonReader parse: '1.7976931348623157e308') equals: Float fmax
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadNumbersOutOfRange [

	self assert: (CwJsonReader parse: '1e400') equals: Float infinity.
	self assert: (CwJsonReader parse: '-1e99999999999999999999') equals: Float negativeInfinity.
	self assert: (CwJsonReader parse: '1e-400') equals: 0.
	self assert: (CwJsonReader parse: '0e99999999999999999999') equals: 0
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadObjectKeepsOrder [

	| object |
	object := CwJsonReader parse: '{"b":1,"a":{},"c":[]}'.
	self assert: object keys asArray equals: #( 'b' 'a' 'c' ).
	self assertEmpty: (object at: 'a').
	self assertEmpty: (object at: 'c')
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadRepeatedKeyKeepsTheLastValue [

	self assert: '{"a":1,"a":2}' isWrittenAgainAs: '{"a":2}'
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadStrings [

	self assert: (CwJsonReader parse: '"a\"\\\/\b\f\n\r\t\u00e9z"') asArray equals: {
			$a.
			$".
			$\.
			$/.
			Character backspace.
			Character newPage.
			Character lf.
			Character cr.
			Character tab.
			(Character value: 16rE9).
			$z }
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadSurrogatePairs [

	self assert: (CwJsonReader parse: '"\ud83d\ude00"') equals: (Character value: 16r1F600) asString.
	self assert: '"\ud83d"' isWrittenAgainAs: '"\ud83d"'.
	self assert: '"\ud83dx"' isWrittenAgainAs: '"\ud83dx"'.
	self assert: '"\ud83d\n"' isWrittenAgainAs: '"\ud83d\n"'.
	self assert: '"\ud83d\ud83d\ude00"' isWrittenAgainAs: '"\ud83d' , (Character value: 16r1F600) asString , '"'.
	self assert: '"\ude00"' isWrittenAgainAs: '"\ude00"'
]

{ #category : 'tests - reading' }
CwJsonTest >> testReadVeryLongNumberIsFast [
	"The time to make a number of n digits grows with the square of n, so a peer must not be able to ask for it."

	| text |
	text := '0.' , (String new: 1000000 withAll: $7).
	self should: [ self assert: (CwJsonReader parse: text) equals: 0.7777777777777778 ] notTakeMoreThan: 3 seconds
]

{ #category : 'tests - reading' }
CwJsonTest >> testRefuseDeepText [
	"With a depth of 28 for values, the text may have a hundred levels."

	| nested limits |
	nested := [ :depth | (String new: depth withAll: $[) , (String new: depth withAll: $]) ].
	limits := CwLimits new
		          maxDepth: 28;
		          yourself.
	self assert: (CwJsonReader parse: (nested value: 100) limits: limits) size equals: 1.
	self
		should: [ CwJsonReader parse: (nested value: 101) limits: limits ]
		raise: CwError
		whoseDescriptionIncludes: 'nested too deeply'
		description: 'depth'.
	self should: [ CwJsonReader parse: (String new: 1000000 withAll: $[) ] raise: CwError
]

{ #category : 'tests - reading' }
CwJsonTest >> testRefuseInvalidText [

	#( '' ' ' 'nul' 'nulll' 'True' '[1' '[1,]' '[,1]' '[1 2]' '{"a"}' '{"a":}' '{a:1}' '{"a":1,}' '"a' '"\x"' '"\u12"' '"\u12g4"'
	   '01' '-' '1.' '.5' '+1' '1e' '1e+' '0x10' '[1]x' '1 2' '/**/1' 'Point[1,2]' '#a' '''a''' 'NaN' 'Infinity' '@1' ) do: [ :each |
		self assertInvalid: each ].
	self assertInvalid: '"a' , String lf , '"'.
	self assertInvalid: '"' , (Character value: 0) asString , '"'
]

{ #category : 'tests - reading' }
CwJsonTest >> testRefuseTooManyValues [
	"Every value and every key is one step."

	| limits |
	limits := CwLimits new
		          maxSteps: 5;
		          yourself.
	self assert: (CwJsonReader parse: '[1,2,3,4]' limits: limits) size equals: 4.
	self assert: (CwJsonReader parse: '{"a":1,"b":2}' limits: limits) size equals: 2.
	#( '[1,2,3,4,5]' '{"a":1,"b":2,"c":3}' '[[],[],[],[],[]]' ) do: [ :each |
			self
				should: [ CwJsonReader parse: each limits: limits ]
				raise: CwError
				whoseDescriptionIncludes: 'too much work'
				description: each ]
]

{ #category : 'tests - reading' }
CwJsonTest >> testRefuseTooMuchMemory [
	"What counts is the memory of the objects, not the length of the text."

	| limits text |
	limits := CwLimits new
		          maxWaitingBytes: 10000;
		          yourself.
	text := [ :value :count | '[{1}]' format: { (',' join: (Array new: count withAll: value)) } ].
	self assert: (CwJsonReader parse: (text value: '1' value: 1000) limits: limits) size equals: 1000.
	self assert: (CwJsonReader parse: (text value: '{}' value: 20) limits: limits) size equals: 20.
	self
		should: [ CwJsonReader parse: (text value: '{}' value: 1000) limits: limits ]
		raise: CwError
		whoseDescriptionIncludes: '10000 bytes wait in memory'
		description: 'memory'
]

{ #category : 'tests - writing' }
CwJsonTest >> testRefuseWhatIsNotJson [

	{
		Float nan.
		Float infinity.
		(1 / 3).
		$a.
		DateAndTime now.
		Object new } do: [ :each | self should: [ CwJsonWriter write: each ] raise: CwError ]
]

{ #category : 'tests - writing' }
CwJsonTest >> testWriteFloatBetweenTwoNumbers [
	"The exact value ends with 364.25, so 364.2 and 364.3 are equally near."

	self assert: '1370504951050364.2' isWrittenAgainAs: '1370504951050364.2'.
	self assert: '87318587331973.12' isWrittenAgainAs: '87318587331973.12'
]

{ #category : 'tests - writing' }
CwJsonTest >> testWriteFloats [

	{
		(1.0 -> '1').
		(-0.0 -> '0').
		(0.1 -> '0.1').
		(-2.5 -> '-2.5').
		(100.0 -> '100').
		(123456.789 -> '123456.789').
		(1.0e-6 -> '0.000001').
		(1.0e-7 -> '1e-7').
		(1.25e-7 -> '1.25e-7').
		(1.0e20 -> '100000000000000000000').
		(1.0e21 -> '1e+21').
		(1.5e300 -> '1.5e+300').
		(Float fminDenormalized -> '5e-324').
		(Float fmax -> '1.7976931348623157e+308').
		(9007199254740992.0 -> '9007199254740992') } do: [ :each |
		self assert: (CwJsonWriter write: each key asFloat) equals: each value ]
]

{ #category : 'tests - writing' }
CwJsonTest >> testWriteOnlyTheBeginning [

	| value |
	self
		assert: (CwJsonWriter beginningOf: {
					 1.
					 'a'.
					 { ('b' -> 2) } asDictionary })
		equals: '[1,"a",{"b":2}]'.
	value := Array new: 1000000 withAll: 'abc'.
	self assert: (CwJsonWriter beginningOf: value) equals: ((CwJsonWriter write: (value first: 1000)) first: 1000).
	self assert: (CwJsonWriter beginningOf: (String new: 5000 withAll: $a)) size equals: 1000
]

{ #category : 'tests - writing' }
CwJsonTest >> testWriteStrings [

	self assert: (CwJsonWriter write: '') equals: '""'.
	self assert: (CwJsonWriter write: 'a"b\c/') equals: '"a\"b\\c/"'.
	self
		assert: (CwJsonWriter write: (#( 0 8 9 10 12 13 31 127 ) collect: [ :each | Character value: each ] as: String))
		equals: '"\u0000\b\t\n\f\r\u001f' , (Character value: 127) asString , '"'.
	self assert: (CwJsonWriter write: 'été') equals: '"été"'
]

{ #category : 'tests - writing' }
CwJsonTest >> testWriteStructures [

	self
		assert: (CwJsonWriter write: {
					 1.
					 nil.
					 true.
					 #(  ).
					 (OrderedDictionary newFromPairs: {
							  'a'.
							  #( 2 ).
							  'b'.
							  OrderedDictionary new }) })
		equals: '[1,null,true,[],{"a":[2],"b":{}}]'
]
