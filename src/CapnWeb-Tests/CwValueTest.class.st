Class {
	#name : 'CwValueTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Values',
	#package : 'CapnWeb-Tests',
	#tag : 'Values'
}

{ #category : 'asserting' }
CwValueTest >> assert: anObject isWrittenAs: aString [

	self assert: (CapnWeb serialize: anObject) equals: aString
]

{ #category : 'asserting' }
CwValueTest >> assert: anObject isWrittenAs: aString andReadAs: anotherObject [

	self assert: anObject isWrittenAs: aString.
	self assert: (CapnWeb deserialize: aString) equals: anotherObject
]

{ #category : 'asserting' }
CwValueTest >> assertKept: anObject as: aString [

	self assert: anObject isWrittenAs: aString andReadAs: anObject
]

{ #category : 'asserting' }
CwValueTest >> assertRefused: anObject naming: aString [

	self
		should: [ CapnWeb serialize: anObject ]
		raise: CwError
		whoseDescriptionIncludes: aString
		description: aString
]

{ #category : 'asserting' }
CwValueTest >> assertUnreadable: aString because: anotherString [

	self
		should: [ CapnWeb deserialize: aString ]
		raise: CwError
		whoseDescriptionIncludes: anotherString
		description: aString
]

{ #category : 'private' }
CwValueTest >> nestedArrays: anInteger [

	^ String streamContents: [ :out |
			  anInteger timesRepeat: [ out nextPutAll: '[[' ].
			  out nextPut: $1.
			  anInteger timesRepeat: [ out nextPutAll: ']]' ] ]
]

{ #category : 'tests - reading' }
CwValueTest >> testBigIntLimit [

	| limits |
	limits := CwLimits new
		          maxBigIntDigits: 20;
		          yourself.
	self assert: (CapnWeb deserialize: '["bigint","12345678901234567890"]' limits: limits) equals: 12345678901234567890.
	self
		should: [ CapnWeb deserialize: '["bigint","123456789012345678901"]' limits: limits ]
		raise: CwError
		whoseDescriptionIncludes: 'Deserialized bigint exceeds maximum length of 20 digits.'
		description: 'digits'
]

{ #category : 'tests' }
CwValueTest >> testBlobNeedsASession [

	self assertRefused: (CwBlob type: 'text/plain' bytes: #[ 1 ]) naming: 'without an RPC session'.
	#( '["blob"]' '["blob","text/plain"]' '["blob",5,["readable",1]]' '["blob","text/plain",5]' ) do: [ :each |
		self should: [ CapnWeb deserialize: each ] raise: CwError ]
]

{ #category : 'tests - bytes' }
CwValueTest >> testBytes [

	self assertKept: #[  ] as: '["bytes",""]'.
	self assertKept: #[ 1 ] as: '["bytes","AQ"]'.
	self assertKept: #[ 1 2 ] as: '["bytes","AQI"]'.
	self assertKept: #[ 1 2 3 ] as: '["bytes","AQID"]'.
	self assert: (CapnWeb deserialize: '["bytes","AQ=="]') equals: #[ 1 ].
	self assert: (CapnWeb deserialize: '["bytes","AQ","Uint8Array"]') equals: #[ 1 ].
	self assertUnreadable: '["bytes","A*"]' because: 'unknown special value'
]

{ #category : 'tests' }
CwValueTest >> testBytesAreCopied [
	"Neither side of a copy sees what the other one does with it."

	| bytes typed blob key dictionary url copy |
	bytes := #[ 1 2 3 ] copy.
	typed := CwTypedArray type: 'Int8Array' bytes: #[ 1 2 3 ] copy.
	blob := CwBlob type: 'a/b' bytes: bytes.
	key := 'key' copy.
	dictionary := OrderedDictionary with: key -> 1.
	url := CwUrl text: 'https://example.org/' copy.
	copy := (CwPayload copying: {
			         typed.
			         blob.
			         dictionary.
			         url }) value.
	typed bytes at: 1 put: 9.
	bytes at: 1 put: 9.
	blob bytes at: 2 put: 9.
	key at: 1 put: $K.
	url text at: 1 put: $H.
	self assert: copy first bytes equals: #[ 1 2 3 ].
	self assert: copy second bytes equals: #[ 1 2 3 ].
	self assert: blob bytes equals: #[ 1 2 3 ].
	self assert: copy third keys asArray equals: #( 'key' ).
	self assert: copy fourth text equals: 'https://example.org/'
]

{ #category : 'tests - collections' }
CwValueTest >> testCycleIsAnError [

	| cycle |
	cycle := Array new: 1.
	cycle at: 1 put: cycle.
	self assertRefused: cycle naming: 'Serialization exceeded maximum allowed depth. (Does the message contain cycles?)'
]

{ #category : 'tests' }
CwValueTest >> testDateOfAnotherTimeZoneIsTheSameMoment [

	self
		assert: (DateAndTime
				 year: 1970
				 month: 1
				 day: 1
				 hour: 2
				 minute: 0
				 second: 1
				 offset: 2 hours)
		isWrittenAs: '["date",1000]'
]

{ #category : 'tests' }
CwValueTest >> testDateOutOfRangeIsInvalid [

	self assert: (CapnWeb deserialize: '["date",8640000000000001]') equals: CwInvalidDate default.
	self assert: (CapnWeb deserialize: '["date",1e400]') equals: CwInvalidDate default.
	self assert: (CapnWeb serialize: (CapnWeb deserialize: '["date",-8640000000000000]')) equals: '["date",-8640000000000000]'
]

{ #category : 'tests' }
CwValueTest >> testDates [

	self
		assertKept: (DateAndTime
				 year: 2026
				 month: 12
				 day: 23
				 hour: 10
				 minute: 30
				 second: 15
				 nanoSecond: 250000000
				 offset: 0 hours)
		as: '["date",1798021815250]'.
	self assertKept: DateAndTime unixEpoch as: '["date",0]'.
	self assert: DateAndTime unixEpoch - 1 milliSecond isWrittenAs: '["date",-1]'.
	self assertKept: CwInvalidDate default as: '["date",null]'
]

{ #category : 'tests - reading' }
CwValueTest >> testDepthLimit [
	"The deepest value stands at level 255, as in the reference."

	self assert: (CapnWeb deserialize: (self nestedArrays: 255)) isArray.
	self assertUnreadable: (self nestedArrays: 256) because: 'Deserialization exceeded maximum allowed message depth of 256.'
]

{ #category : 'tests - collections' }
CwValueTest >> testDictionaries [

	| dictionary |
	dictionary := OrderedDictionary newFromPairs: {
			              'b'.
			              1.
			              'a'.
			              #( 2 ) }.
	self assertKept: dictionary as: '{"b":1,"a":[[2]]}'.
	self assert: (Dictionary with: #key -> 1) isWrittenAs: '{"key":1}'.
	self
		assert: (SmallDictionary new
				 at: 'k' put: 1;
				 yourself)
		isWrittenAs: '{"k":1}'.
	self assertRefused: (Dictionary with: 1 -> 2) naming: 'Use a CwMap'
]

{ #category : 'tests' }
CwValueTest >> testElementsOfASet [
	"The same rule as for the keys of a map."

	| one set |
	one := Array with: 1.
	set := CwSet withAll: {
			       one.
			       Float nan.
			       2 }.
	self assert: (set includes: one).
	self deny: (set includes: { 1 }).
	self assert: (set includes: Float infinity - Float infinity).
	self assert: (set includes: 2.0).
	self deny: (set includes: (CwBigInt value: 2)).
	self should: [ set remove: { 1 } ] raise: NotFound.
	set remove: one.
	set remove: 2.
	self assert: set size equals: 1
]

{ #category : 'tests - errors' }
CwValueTest >> testErrorKeepsItsProperties [

	| error |
	error := CwError message: 'no'.
	error
		propertyAt: 'code' put: 5;
		propertyAt: 'bad' put: 3 @ 4;
		propertyAt: 'nested' put: { 1. $a };
		propertyAt: 'last' put: #( 1 ).
	self assert: error isWrittenAs: '["error","Error","no",null,{"code":5,"last":[[1]]}]'
]

{ #category : 'tests' }
CwValueTest >> testErrorWithErrors [
	"An `AggregateError` of JavaScript keeps its list, and a `cause` may be any value."

	| error |
	error := CapnWeb deserialize:
		         '["error","AggregateError","many",null,{"errors":[[["error","TypeError","one"],["error","RangeError","two"]]],"cause":"a word"}]'.
	self assert: ((error propertyAt: 'errors') collect: [ :each | each name ]) equals: #( 'TypeError' 'RangeError' ).
	self assert: (error propertyAt: 'cause') equals: 'a word'.
	error := CapnWeb deserialize: (CapnWeb serialize: error).
	self assert: (error propertyAt: 'errors') second messageText equals: 'two'
]

{ #category : 'tests' }
CwValueTest >> testErrorWithNamesOfJavaScript [
	"In JavaScript a hostile name could reach the prototype of every object. Here it is a name like the others."

	#( 'constructor' 'toString' '__proto__' 'hasOwnProperty' ) do: [ :name |
			| error |
			error := CapnWeb deserialize: ('["error","{1}","text",null,\{"{1}":true,"code":200\}]' format: { name }).
			self assert: error class equals: CwError.
			self assert: error name equals: name.
			self assert: error messageText equals: 'text'.
			self assert: (error propertyAt: 'code') equals: 200 ]
]

{ #category : 'tests - errors' }
CwValueTest >> testErrors [

	| error |
	self assert: (CwError range: 'no') isWrittenAs: '["error","RangeError","no"]'.
	error := CapnWeb deserialize: '["error","Special","no","at line 1",{"code":5,"cause":["error","TypeError","why"]}]'.
	self assert: error name equals: 'Special'.
	self assert: error messageText equals: 'no'.
	self assert: error stack equals: 'at line 1'.
	self assert: (error propertyAt: 'code') equals: 5.
	self assert: (error propertyAt: 'cause') messageText equals: 'why'.
	self assert: (error propertyAt: 'other') equals: CwUndefined default
]

{ #category : 'tests' }
CwValueTest >> testErrorsOfOlderPeers [
	"An error grew over time from three parts to five."

	| error |
	error := CapnWeb deserialize: '["error","TypeError","no"]'.
	self assert: error stack isNil.
	self assertEmpty: error properties.
	error := CapnWeb deserialize: '["error","TypeError","no","at line 1"]'.
	self assert: error stack equals: 'at line 1'.
	self assertEmpty: error properties
]

{ #category : 'tests - numbers' }
CwValueTest >> testFloatWithoutFractionBecomesInteger [
	"JavaScript has one kind of number, so 3.0 and 3 are the same there."

	self assert: 3.0 isWrittenAs: '3' andReadAs: 3.
	self assert: (CapnWeb deserialize: '3') isInteger
]

{ #category : 'tests - numbers' }
CwValueTest >> testFloats [

	self assertKept: 1.5 as: '1.5'.
	self assertKept: Float infinity as: '["inf"]'.
	self assertKept: Float negativeInfinity as: '["-inf"]'.
	self assert: Float nan isWrittenAs: '["nan"]'.
	self assert: (CapnWeb deserialize: '["nan"]') isNaN
]

{ #category : 'tests' }
CwValueTest >> testHalfACharacterAsBytes [
	"JavaScript writes a character that is only half of a pair as the replacement character."

	| text |
	text := 'a' , 16rD800 asCharacter asString , 'b'.
	self assert: (CwChunkBytes new visit: text) equals: #[ 97 239 191 189 98 ].
	self
		assert: (CwResponse new
				 body: text;
				 contents)
		equals: #[ 97 239 191 189 98 ].
	self assert: (CwJsonWriter write: text) equals: '"a\ud800b"'
]

{ #category : 'tests - web' }
CwValueTest >> testHeaders [

	| headers |
	headers := CwHeaders new.
	headers
		at: 'X-B' add: 'one';
		at: 'Set-Cookie' add: 'a=1';
		at: 'x-a' add: ' z ';
		at: 'x-b' add: 'two';
		at: 'set-cookie' add: 'b=2'.
	self assertKept: headers as: '["headers",[["set-cookie","a=1"],["set-cookie","b=2"],["x-a","z"],["x-b","one, two"]]]'.
	self assert: (headers at: 'X-B') equals: 'one, two'.
	self
		assert: (ZnHeaders new
				 at: 'Content-Type' put: 'text/plain';
				 yourself)
		isWrittenAs: '["headers",[["content-type","text/plain"]]]'
]

{ #category : 'tests - web' }
CwValueTest >> testHeadersCannotCarryAnotherHeader [

	self should: [ CwHeaders new at: 'a' add: 'b' , String crlf , 'c: d' ] raise: CwError.
	self should: [ CwHeaders new at: 'a b' add: 'c' ] raise: CwError.
	self assertUnreadable: '["headers",[["a","b\nc: d"]]]' because: 'Invalid header value.'
]

{ #category : 'tests - numbers' }
CwValueTest >> testIntegers [

	self assertKept: 0 as: '0'.
	self assertKept: -5 as: '-5'.
	self assertKept: 9007199254740991 as: '9007199254740991'.
	self assertKept: -9007199254740991 as: '-9007199254740991'
]

{ #category : 'tests' }
CwValueTest >> testKeysOfAMap [
	"JavaScript compares numbers, strings and booleans by their value, NaN is the same as NaN, and two objects are the same only if they are one."

	| one two map |
	one := Array with: 1.
	two := Array with: 1.
	map := CwMap new
		       at: one put: 'one';
		       at: two put: 'two';
		       at: Float nan put: 'nan';
		       at: 1 put: 'number';
		       at: (CwBigInt value: 1) put: 'bigint';
		       at: 'a' put: 'text';
		       at: (1 bitShift: 70) put: 'large';
		       at: nil put: 'null';
		       at: CwUndefined default put: 'undefined';
		       yourself.
	self assert: map size equals: 9.
	self assert: (map at: one) equals: 'one'.
	self assert: (map at: two) equals: 'two'.
	self assert: (map at: Float infinity - Float infinity ifAbsent: [ 'missing' ]) equals: 'nan'.
	self assert: (map at: 1.0) equals: 'number'.
	self assert: (map at: (CwBigInt value: 1)) equals: 'bigint'.
	self assert: (map at: 'a' copy) equals: 'text'.
	self assert: (map at: #a) equals: 'text'.
	self assert: (map at: (CwBigInt value: (1 bitShift: 70))) equals: 'large'.
	self assert: (map at: nil) equals: 'null'.
	self assert: (map at: CwUndefined default) equals: 'undefined'.
	self deny: (map includesKey: { 1 }).
	self deny: (map includesKey: (1 bitShift: 70) asFloat).
	self deny: (map includesKey: '1').
	self deny: (map includesKey: true).
	map at: 1 put: 'again'.
	self assert: map size equals: 9.
	self assert: (map at: 1) equals: 'again'.
	self assert: (map asDictionary at: { 1 }) equals: 'two'
]

{ #category : 'tests' }
CwValueTest >> testLargeBytes [

	| bytes |
	bytes := ByteArray new: 1048576 withAll: 61.
	self assert: (CapnWeb deserialize: (CapnWeb serialize: bytes)) equals: bytes
]

{ #category : 'tests - numbers' }
CwValueTest >> testLargeIntegers [
	"Beyond 2^53 - 1 a number of JavaScript would lose digits."

	self assertKept: 9007199254740992 as: '["bigint","9007199254740992"]'.
	self assertKept: (2 raisedTo: 200) negated as: '["bigint","-1606938044258990275541962092341162602522202993782792835301376"]'
]

{ #category : 'tests - errors' }
CwValueTest >> testMalformedErrors [

	#( '["error"]' '["error","Error"]' '["error",1,"x"]' '["error","Error","x",null,[1]]' '["error","Error","x",null,null]' ) do: [
		:each | self assertUnreadable: each because: 'unknown special value: ' , each ]
]

{ #category : 'tests - collections' }
CwValueTest >> testMaps [

	| map |
	map := CwMap new
		       at: 1 put: 'one';
		       at: #( 2 ) put: nil;
		       yourself.
	self assertKept: map as: '["map",[[1,"one"],[[[2]],null]]]'.
	self assert: (map at: 1) equals: 'one'.
	self assert: (map at: 3 ifAbsent: [ 'none' ]) equals: 'none'.
	self assert: map asDictionary keys asArray equals: #( 1 #( 2 ) ).
	self assertUnreadable: '["map",[[1]]]' because: 'Map entries must be serialized as key/value pairs.'.
	self assertRefused: (CwMap withAll: { ((CwBlob bytes: #[ 1 ]) -> 1) }) naming: 'Cannot serialize a Blob as a key of a Map.'
]

{ #category : 'tests' }
CwValueTest >> testNilAndUndefinedAreDifferent [

	self assertKept: nil as: 'null'.
	self assertKept: CwUndefined default as: '["undefined"]'.
	self
		assertKept: {
				nil.
				CwUndefined default }
		as: '[[null,["undefined"]]]'
]

{ #category : 'tests - errors' }
CwValueTest >> testPharoErrorKeepsItsSecrets [

	| error |
	error := [ 1 / 0 ]
		         on: ZeroDivide
		         do: [ :e | e ].
	self assert: error isWrittenAs: '["error","Error","Internal error"]'.
	self assert: (Error new messageText: 'the password is ...') isWrittenAs: '["error","Error","Internal error"]'
]

{ #category : 'tests - numbers' }
CwValueTest >> testRefuseOtherNumbers [

	self assertRefused: 1 / 3 naming: 'a Fraction'.
	self assertRefused: 1.5s2 naming: 'a ScaledDecimal'
]

{ #category : 'tests' }
CwValueTest >> testRefuseWhatPharoCannotSay [
	"Each error names the type. Nothing is sent as something else."

	{
		($a -> 'a Character').
		(Object new -> 'an Object').
		(3 @ 4 -> 'a Point').
		(#a -> 1 -> 'an Association').
		(#( 1 1 ) asBag -> 'a Bag').
		('bold' asText -> 'a Text').
		(Date today -> 'a Date').
		(Time now -> 'a Time').
		(3 seconds -> 'a Duration').
		(Object -> 'an Object class').
		(Semaphore new -> 'a Semaphore').
		(Object >> #yourself -> 'a CompiledMethod').
		('abc' readStream -> 'a ReadStream') } do: [ :each |
			self assertRefused: each key naming: 'Cannot serialize value: ' , each value.
			self
				assertRefused: {
						1.
						{ each key } }
				naming: each value ]
]

{ #category : 'tests - web' }
CwValueTest >> testRegularExpressions [

	self assertKept: (CwRegExp source: 'a+' flags: 'gi') as: '["regexp","a+","gi"]'.
	self assertKept: (CwRegExp source: 'a+') as: '["regexp","a+"]'.
	self assertUnreadable: '["regexp","a",1]' because: 'unknown special value'
]

{ #category : 'tests - web' }
CwValueTest >> testRequests [

	| request |
	request := (CwRequest url: 'https://example.com/')
		           method: 'POST';
		           headerAt: 'X-Foo' put: 'bar';
		           body: 'text';
		           optionAt: 'redirect' put: 'manual';
		           optionAt: 'mode' put: 'cors';
		           yourself.
	self
		assert: request
		isWrittenAs:
		'["request","https://example.com/",{"method":"POST","headers":[["x-foo","bar"]],"body":"text","duplex":"half","redirect":"manual"}]'.
	self assert: request asZnRequest method equals: #POST.
	self assert: (request asZnRequest headers at: 'X-Foo') equals: 'bar'.
	self assert: request asZnRequest contents equals: 'text' utf8Encoded
]

{ #category : 'tests - web' }
CwValueTest >> testResponses [

	| response |
	response := CwResponse new
		            status: 404;
		            statusText: 'Not Found';
		            body: #[ 1 ];
		            yourself.
	self assertKept: response as: '["response",["bytes","AQ"],{"status":404,"statusText":"Not Found"}]'.
	self assert: response asZnResponse code equals: 404.
	self assert: response asZnResponse contents equals: #[ 1 ].
	self assert: (CwResponse fromZnResponse: (ZnResponse ok: (ZnEntity text: 'hi'))) text equals: 'hi'.
	self assertUnreadable: '["response",[[1]],{}]' because: 'Response body must be of type ReadableStream.'.
	self assertUnreadable: '["response",null,{"status":1}]' because: 'status'
]

{ #category : 'tests - collections' }
CwValueTest >> testSequences [

	self assertKept: #(  ) as: '[[]]'.
	self assertKept: #( 1 #( 2 ) ) as: '[[1,[[2]]]]'.
	self assert: (OrderedCollection with: 1) isWrittenAs: '[[1]]' andReadAs: #( 1 ).
	self assert: (1 to: 3) isWrittenAs: '[[1,2,3]]'
]

{ #category : 'tests - collections' }
CwValueTest >> testSets [

	self assertKept: (CwSet withAll: #( 1 #( 2 ) #( 2 ) )) as: '["set",[1,[[2]],[[2]]]]'.
	self assert: (Set with: 7) isWrittenAs: '["set",[7]]'.
	self assert: (CapnWeb deserialize: '["set",[7]]') asSet equals: (Set with: 7).
	self assertRefused: (Set with: (CwBlob bytes: #[ 1 ])) naming: 'Cannot serialize a Blob as an element of a Set.'
]

{ #category : 'tests - numbers' }
CwValueTest >> testSmallBigIntKeepsItsKind [

	self assertKept: (CwBigInt value: 123) as: '["bigint","123"]'.
	self assert: (CapnWeb deserialize: '["bigint","-7"]') asInteger equals: -7
]

{ #category : 'tests' }
CwValueTest >> testStrings [

	self assertKept: '' as: '""'.
	self assertKept: 'hé "you"' as: '"hé \"you\""'.
	self assert: #symbol isWrittenAs: '"symbol"' andReadAs: 'symbol'
]

{ #category : 'tests - bytes' }
CwValueTest >> testTypedArrayElements [

	self assert: (CwTypedArray type: 'Int16Array' withAll: #( 1 -2 32767 )) bytes equals: #[ 1 0 254 255 255 127 ].
	{
		('Int8Array' -> #( -128 127 )).
		('Uint8ClampedArray' -> #( 0 255 )).
		('Int16Array' -> #( -32768 1 )).
		('Uint16Array' -> #( 65535 0 )).
		('Int32Array' -> #( -2147483648 7 )).
		('Uint32Array' -> #( 4294967295 )).
		('BigInt64Array' -> #( -9223372036854775808 5 )).
		('BigUint64Array' -> #( 18446744073709551615 )).
		('Float64Array' -> #( 0.1 -1.0e300 )) } do: [ :each |
		self assert: (CwTypedArray type: each key withAll: each value) elements equals: each value ].
	self should: [ CwTypedArray type: 'Uint16Array' withAll: #( 65536 ) ] raise: CwError.
	self should: [ CwTypedArray type: 'Int16Array' withAll: #( 1.5 ) ] raise: CwError
]

{ #category : 'tests - bytes' }
CwValueTest >> testTypedArrays [

	| array |
	array := CwTypedArray type: 'Float32Array' withAll: #( 1.5 -2 ).
	self assertKept: array as: '["bytes","AADAPwAAAMA","Float32Array"]'.
	self assert: array elements equals: #( 1.5 -2.0 ).
	self assertKept: (CwTypedArray type: 'ArrayBuffer' bytes: #[ 1 2 ]) as: '["bytes","AQI","ArrayBuffer"]'
]

{ #category : 'tests - reading' }
CwValueTest >> testUnknownInstructions [

	#( '[]' '[1]' '[null]' '["foo"]' '["perform:",1]' '[{}]' '["undefined",1]' '["bigint",5]' '["bigint","5x"]' '["bigint",""]'
	   '["date"]' '["date","x"]' '["set",5]' '["map",5]' '["url"]' '["headers",5]' '["request","http://a.b/"]'
	   '["response",null]' ) do: [ :each | self assertUnreadable: each because: 'unknown special value: ' , each ]
]

{ #category : 'tests - web' }
CwValueTest >> testUrls [

	self assertKept: (CwUrl text: 'https://example.com/a%20b?q=1#x') as: '["url","https://example.com/a%20b?q=1#x"]'.
	self assert: 'https://example.com/x' asZnUrl isWrittenAs: '["url","https://example.com/x"]'.
	self assertRefused: 'example/x' asZnUrl naming: 'Invalid URL'.
	self assertUnreadable: '["url","nothing"]' because: 'Invalid URL'
]

{ #category : 'tests - collections' }
CwValueTest >> testValueIsCopied [

	| original payload |
	original := OrderedDictionary new.
	original at: 'list' put: (OrderedCollection with: 'text' copy).
	payload := CwPayload copying: original.
	(original at: 'list') first at: 1 put: $n.
	(original at: 'list') add: 2.
	self assert: (payload value at: 'list') equals: #( 'text' )
]

{ #category : 'tests - bytes' }
CwValueTest >> testWrongTypedArrays [

	self assertUnreadable: '["bytes","AQ","Object"]' because: 'Unknown bytes type marker: Object'.
	self assertUnreadable: '["bytes","AQ",5]' because: 'Unknown bytes type marker'.
	self assertUnreadable: '["bytes","AQID","Int16Array"]' because: 'Invalid byte length 3 for Int16Array; expected a multiple of 2'
]

{ #category : 'tests - web' }
CwValueTest >> testZnRequest [

	| request |
	request := ZnRequest delete: 'http://example.com/a?b=1'.
	request headers removeKey: 'User-Agent'.
	self
		assert: request
		isWrittenAs: '["request","http://example.com/a?b=1",{"method":"DELETE","headers":[["accept","*/*"],["host","example.com"]]}]'
]
