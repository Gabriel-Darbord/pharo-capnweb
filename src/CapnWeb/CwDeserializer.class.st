"
I turn an expression of the protocol, as `CwJsonReader` read it, into a `CwPayload`.

	((CwDeserializer for: CwNoSession new) read: #('date' 1234)) value

An array that starts with a string is an instruction, such as `[""date"",1234]`. A plain array is wrapped in another one. My class side maps the name of each instruction to a method of mine. No name from the network is ever used as a selector.

`importer` is the session, which knows the objects that the expression refers to. The JSON reader counted the values already. I tell the importer only what costs more than that.

I run in a turn, while everybody waits. So I make no second copy of the arrays and dictionaries in the expression: they become a part of my result. Who needs the expression again uses `CwInstructionReader`.
"
Class {
	#name : 'CwDeserializer',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'importer',
		'payload'
	],
	#classInstVars : [
		'readers'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwDeserializer class >> for: aSession [

	^ self new
		  importer: aSession;
		  yourself
]

{ #category : 'class initialization' }
CwDeserializer class >> initialize [
	"Forget the table when I am loaded again."

	readers := nil
]

{ #category : 'accessing' }
CwDeserializer class >> readers [
	"The message that reads each instruction of the protocol, by its name on the wire."

	^ readers ifNil: [
			  readers := Dictionary newFromPairs:
				             #( 'undefined' #readUndefined: 'inf' #readInfinity: '-inf' #readNegativeInfinity: 'nan' #readNaN: 'bigint'
				                #readBigInt: 'date' #readDate: 'bytes' #readBytes: 'regexp' #readRegExp: 'url' #readUrl: 'set' #readSet:
				                'map' #readMap: 'error' #readError: 'headers' #readHeaders: 'request' #readRequest: 'response' #readResponse:
				                'import' #readImport: 'pipeline' #readPipeline: 'export' #readExport: 'promise' #readPromise: 'remap' #readRemap:
				                'writable' #readWritable: 'readable' #readReadable: 'blob' #readBlob: ) ]
]

{ #category : 'private' }
CwDeserializer >> addPromise: aCwHook [

	^ payload addPromise: (CwPromise hook: (payload addHook: aCwHook)) placer: placer place: place
]

{ #category : 'private' }
CwDeserializer >> argumentsFrom: anArray [
	"The arguments get a payload of their own, because the call takes it over."

	^ (self class for: importer)
		  depth: depth;
		  read: { anArray }
]

{ #category : 'private' }
CwDeserializer >> arrayAt: anInteger of: anArray [

	| value |
	value := anArray at: anInteger ifAbsent: [ nil ].
	^ value isArray
		  ifTrue: [ value ]
		  ifFalse: [ self refuseExpression: anArray ]
]

{ #category : 'private' }
CwDeserializer >> base64At: anInteger of: anArray [

	| text |
	text := self stringAt: anInteger of: anArray.
	importer spend: text size // 64.
	^ [ CwBase64 decode: text ]
		  on: Error
		  do: [ self refuseExpression: anArray ]
]

{ #category : 'private' }
CwDeserializer >> capturesFrom: anArray [
	"Answer a payload with the references that the instructions of a `map:` use."

	| captures |
	captures := CwPayload new.
	[ anArray do: [ :each | captures addHook: (self hookOfCapture: each) ] ] ifCurtailed: [ captures release ].
	^ captures
]

{ #category : 'private' }
CwDeserializer >> check: anArray hasSize: anInteger [

	anArray size = anInteger ifFalse: [ self refuseExpression: anArray ]
]

{ #category : 'private' }
CwDeserializer >> checkPlaceForPromise [

	placer ifNil: [ CwError typeError: ('Cannot deserialize a promise as {1}.' format: { place }) ]
]

{ #category : 'private' }
CwDeserializer >> headersFrom: aCollectionOfPairs [

	(aCollectionOfPairs isArray and: [
		 aCollectionOfPairs allSatisfy: [ :each |
			 each isArray and: [ each size = 2 and: [ each allSatisfy: [ :part | part isString ] ] ] ] ]) ifFalse: [
		CwError typeError: 'Request headers must be serialized as an array of pairs.' ].
	aCollectionOfPairs do: [ :each | importer spend: each first size // 8 + (each second size // 16) ].
	^ CwHeaders withPairs: aCollectionOfPairs
]

{ #category : 'private' }
CwDeserializer >> hookOfCapture: anObject [

	| kind |
	(anObject isArray and: [ anObject size = 2 and: [ anObject second isInteger ] ]) ifTrue: [
			kind := anObject first.
			kind = 'import' ifTrue: [ ^ (importer exportAt: anObject second) dup ].
			kind = 'export' ifTrue: [ ^ importer importStub: anObject second ] ].
	CwError typeError: 'unknown map capture: ' , (CwJsonWriter beginningOf: anObject)
]

{ #category : 'private' }
CwDeserializer >> idAt: anInteger of: anArray [

	| id |
	id := anArray at: anInteger ifAbsent: [ nil ].
	^ id isInteger
		  ifTrue: [ id ]
		  ifFalse: [ self refuseExpression: anArray ]
]

{ #category : 'initialization' }
CwDeserializer >> importer: aSession [

	importer := aSession.
	limits := aSession limits.
	aSession holding ifNotNil: [ :holding | payload hold: holding ]
]

{ #category : 'initialization' }
CwDeserializer >> initialize [

	super initialize.
	payload := CwPayload new.
	placer := [ :key :value | payload value: value ]
]

{ #category : 'private' }
CwDeserializer >> isInteger: aString [

	| digits |
	digits := (aString beginsWith: '-')
		          ifTrue: [ aString allButFirst ]
		          ifFalse: [ aString ].
	^ digits isNotEmpty and: [ digits allSatisfy: [ :each | each between: $0 and: $9 ] ]
]

{ #category : 'testing' }
CwDeserializer >> isObject: anObject [
	"The JSON reader makes nothing else that has associations."

	^ anObject isKindOf: OrderedDictionary
]

{ #category : 'private' }
CwDeserializer >> keyFrom: aString [

	^ aString
]

{ #category : 'private' }
CwDeserializer >> pathAt: anInteger of: anArray [

	| path |
	path := self arrayAt: anInteger of: anArray.
	(path allSatisfy: [ :each | each isString or: [ each isNumber ] ]) ifFalse: [ self refuseExpression: anArray ].
	^ path
]

{ #category : 'reading' }
CwDeserializer >> read: anExpression [
	"Answer the payload. If the expression is wrong, give back what it already took, and signal the error."

	[ payload value: (self visit: anExpression) ] ifCurtailed: [ payload release ].
	^ payload
]

{ #category : 'reading - plain' }
CwDeserializer >> readBigInt: anArray [
	"The work grows with the square of the length, here and when the number is sent back."

	| digits integer |
	digits := self stringAt: 2 of: anArray.
	digits size > limits maxBigIntDigits ifTrue: [
		CwError typeError: ('Deserialized bigint exceeds maximum length of {1} digits.' format: { limits maxBigIntDigits }) ].
	importer spend: digits size // 10 + (digits size squared // 20000).
	(self isInteger: digits) ifFalse: [ self refuseExpression: anArray ].
	integer := digits asInteger.
	^ integer abs <= 9007199254740991
		  ifTrue: [ CwBigInt value: integer ]
		  ifFalse: [ integer ]
]

{ #category : 'reading - references' }
CwDeserializer >> readBlob: anArray [
	"`['blob', type, ['readable', id]]`: the blob is there when the pipe is at its end."

	| type content |
	self check: anArray hasSize: 3.
	type := self stringAt: 2 of: anArray.
	content := anArray third.
	(content isArray and: [ content size = 2 and: [ content first = 'readable' ] ]) ifFalse: [
		CwError typeError: 'Blob content must be serialized as a ReadableStream.' ].
	self checkPlaceForPromise.
	^ self addPromise: (CwBlobCollector collect: (importer claimPipe: (self idAt: 2 of: content)) type: type)
]

{ #category : 'private' }
CwDeserializer >> readBody: anExpression of: aString [

	| body |
	body := self visit: anExpression as: 'a body'.
	(body isNil or: [ body isString or: [ (body isKindOf: ByteArray) or: [ body isKindOf: CwReadableStream ] ] ]) ifFalse: [
		CwError typeError: aString , ' body must be of type ReadableStream.' ].
	^ body
]

{ #category : 'reading - plain' }
CwDeserializer >> readBytes: anArray [

	| bytes |
	bytes := self base64At: 2 of: anArray.
	anArray size = 2 ifTrue: [ ^ bytes ].
	anArray third isString ifFalse: [ CwError typeError: 'Unknown bytes type marker.' ].
	^ anArray third = 'Uint8Array'
		  ifTrue: [ bytes ]
		  ifFalse: [ CwTypedArray type: (self stringAt: 3 of: anArray) bytes: bytes ]
]

{ #category : 'reading - plain' }
CwDeserializer >> readDate: anArray [
	"JavaScript has no date further than 100 million days from 1970."

	| time |
	anArray size < 2 ifTrue: [ self refuseExpression: anArray ].
	time := anArray second ifNil: [ ^ CwInvalidDate default ].
	time isNumber ifFalse: [ self refuseExpression: anArray ].
	(time isInfinite or: [ time abs > 8640000000000000 ]) ifTrue: [ ^ CwInvalidDate default ].
	^ DateAndTime unixEpoch + (Duration milliSeconds: time truncated)
]

{ #category : 'reading' }
CwDeserializer >> readError: anArray [

	| error |
	error := CwError name: (self stringAt: 2 of: anArray) message: (self stringAt: 3 of: anArray).
	(anArray at: 4 ifAbsent: [ nil ]) ifNotNil: [ :stack | stack isString ifTrue: [ error stack: stack ] ].
	anArray size > 4 ifTrue: [ self readPropertiesOf: error from: anArray ].
	^ error
]

{ #category : 'reading - references' }
CwDeserializer >> readExport: anArray [

	^ CwStub hook: (payload addHook: (importer importStub: (self idAt: 2 of: anArray)))
]

{ #category : 'reading - plain' }
CwDeserializer >> readHeaders: anArray [

	self check: anArray hasSize: 2.
	^ self headersFrom: (self arrayAt: 2 of: anArray)
]

{ #category : 'reading - references' }
CwDeserializer >> readImport: anArray [

	^ CwStub hook: (payload addHook: (self referenceIn: anArray))
]

{ #category : 'reading - plain' }
CwDeserializer >> readInfinity: anArray [

	^ Float infinity
]

{ #category : 'reading' }
CwDeserializer >> readMap: anArray [

	| map |
	self check: anArray hasSize: 2.
	map := CwMap new.
	(self arrayAt: 2 of: anArray) do: [ :pair |
			| entry |
			(pair isArray and: [ pair size = 2 ]) ifFalse: [ CwError typeError: 'Map entries must be serialized as key/value pairs.' ].
			entry := map add: (self visit: pair first as: 'a key of a Map') -> nil.
			entry value: (self visit: pair second at: nil placer: [ :ignored :value | entry value: value ]) ].
	^ map
]

{ #category : 'reading - plain' }
CwDeserializer >> readNaN: anArray [

	^ Float nan
]

{ #category : 'reading - plain' }
CwDeserializer >> readNegativeInfinity: anArray [

	^ Float negativeInfinity
]

{ #category : 'reading - references' }
CwDeserializer >> readPipeline: anArray [

	self checkPlaceForPromise.
	^ self addPromise: (self referenceIn: anArray)
]

{ #category : 'reading - references' }
CwDeserializer >> readPromise: anArray [

	self checkPlaceForPromise.
	^ self addPromise: (importer importPromise: (self idAt: 2 of: anArray))
]

{ #category : 'private' }
CwDeserializer >> readPropertiesOf: aCwError from: anArray [

	| putter |
	(self isObject: anArray fifth) ifFalse: [ self refuseExpression: anArray ].
	putter := [ :key :value | aCwError propertyAt: key put: value ].
	anArray fifth keysAndValuesDo: [ :name :value |
			(#( 'name' 'message' 'stack' ) includes: name) ifFalse: [
					| key |
					key := self keyFrom: name.
					aCwError propertyAt: key put: (self visit: value at: key placer: putter) ] ]
]

{ #category : 'reading - references' }
CwDeserializer >> readReadable: anArray [

	| stream |
	stream := CwReadableStream source: (importer claimPipe: (self idAt: 2 of: anArray)).
	payload addHook: (CwReadableHook on: stream).
	^ stream
]

{ #category : 'reading - plain' }
CwDeserializer >> readRegExp: anArray [

	anArray size = 2 ifTrue: [ ^ CwRegExp source: (self stringAt: 2 of: anArray) ].
	self check: anArray hasSize: 3.
	^ CwRegExp source: (self stringAt: 2 of: anArray) flags: (self stringAt: 3 of: anArray)
]

{ #category : 'reading - references' }
CwDeserializer >> readRemap: anArray [
	"`['remap', id, path, captures, instructions]`: a `map:` of the other side."

	| hook path instructions |
	self check: anArray hasSize: 5.
	self checkPlaceForPromise.
	hook := importer exportAt: (self idAt: 2 of: anArray).
	path := self pathAt: 3 of: anArray.
	instructions := self arrayAt: 5 of: anArray.
	^ self addPromise: (hook mapPath: path captures: (self capturesFrom: (self arrayAt: 4 of: anArray)) instructions: instructions)
]

{ #category : 'reading' }
CwDeserializer >> readRequest: anArray [

	| request settings |
	self check: anArray hasSize: 3.
	request := CwRequest url: (self stringAt: 2 of: anArray).
	settings := anArray third.
	(self isObject: settings) ifFalse: [ self refuseExpression: anArray ].
	(settings includesKey: 'signal') ifTrue: [
		CwError typeError: 'A Request with a signal cannot be read: Pharo has no AbortSignal.' ].
	settings keysAndValuesDo: [ :key :value |
			(#( 'method' 'headers' 'body' 'duplex' ) includes: key) ifFalse: [
				request optionAt: (self keyFrom: key) put: (self settingFrom: value) ] ].
	request method: (self stringSetting: 'method' of: settings default: 'GET').
	settings at: 'headers' ifPresent: [ :pairs | request headers: (self headersFrom: pairs) ].
	request body: (self readBody: (settings at: 'body' ifAbsent: [ nil ]) of: 'Request').
	^ request
]

{ #category : 'reading' }
CwDeserializer >> readResponse: anArray [

	| response settings |
	self check: anArray hasSize: 3.
	response := CwResponse new.
	response body: (self readBody: anArray second of: 'Response').
	settings := anArray third.
	(self isObject: settings) ifFalse: [ self refuseExpression: anArray ].
	response status: (settings at: 'status' ifAbsent: [ 200 ]).
	(response status isInteger and: [ response status between: 200 and: 599 ]) ifFalse: [
		CwError rangeError: 'The status of a response must be from 200 to 599.' ].
	response statusText: (self stringSetting: 'statusText' of: settings default: '').
	settings at: 'headers' ifPresent: [ :pairs | response headers: (self headersFrom: pairs) ].
	^ response
]

{ #category : 'reading' }
CwDeserializer >> readSet: anArray [

	self check: anArray hasSize: 2.
	^ CwSet withAll: ((self arrayAt: 2 of: anArray) collect: [ :each | self visit: each as: 'an element of a Set' ])
]

{ #category : 'reading - plain' }
CwDeserializer >> readUndefined: anArray [

	self check: anArray hasSize: 1.
	^ CwUndefined default
]

{ #category : 'reading - plain' }
CwDeserializer >> readUrl: anArray [
	"The scheme is all that I look at."

	| url |
	self check: anArray hasSize: 2.
	url := CwUrl text: (self stringAt: 2 of: anArray).
	importer spend: (url text indexOf: $:) // 8.
	url isAbsolute ifFalse: [ CwError typeError: 'Invalid URL' ].
	^ url
]

{ #category : 'reading - references' }
CwDeserializer >> readWritable: anArray [

	^ CwWritableStream hook: (payload addHook: (importer importStub: (self idAt: 2 of: anArray)))
]

{ #category : 'private' }
CwDeserializer >> referenceIn: anArray [
	"Answer a hook for something that this side exported, or for what comes out of it: `[name, id, path?, arguments?]`."

	| hook path |
	hook := importer exportAt: (self idAt: 2 of: anArray).
	anArray size = 2 ifTrue: [
			^ anArray first = 'import'
				  ifTrue: [ hook dup ]
				  ifFalse: [ hook getPath: #(  ) ] ].
	path := self pathAt: 3 of: anArray.
	anArray size = 3 ifTrue: [ ^ hook getPath: path ].
	self check: anArray hasSize: 4.
	^ hook callPath: path with: (self argumentsFrom: (self arrayAt: 4 of: anArray))
]

{ #category : 'private' }
CwDeserializer >> refuseExpression: anArray [

	CwError typeError: 'unknown special value: ' , (CwJsonWriter beginningOf: anArray)
]

{ #category : 'private' }
CwDeserializer >> settingFrom: anObject [
	"The setting of a request is plain JSON."

	^ anObject
]

{ #category : 'private' }
CwDeserializer >> signalTooDeep [

	CwError typeError: ('Deserialization exceeded maximum allowed message depth of {1}.' format: { limits maxDepth })
]

{ #category : 'private' }
CwDeserializer >> stringAt: anInteger of: anArray [

	| value |
	value := anArray at: anInteger ifAbsent: [ nil ].
	^ value isString
		  ifTrue: [ value ]
		  ifFalse: [ self refuseExpression: anArray ]
]

{ #category : 'private' }
CwDeserializer >> stringSetting: aString of: aDictionary default: anotherString [

	| value |
	value := aDictionary at: aString ifAbsent: [ anotherString ].
	value isString ifFalse: [ CwError typeError: 'Invalid ' , aString ].
	^ self visitString: value
]

{ #category : 'visiting' }
CwDeserializer >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
CwDeserializer >> visitDictionary: aDictionary [
	"The JSON reader made it for this message only, so it can hold the result."

	| putter |
	putter := [ :key :value | aDictionary at: key put: value ].
	aDictionary associationsDo: [ :each | each value: (self visit: each value at: each key placer: putter) ].
	^ aDictionary
]

{ #category : 'visiting' }
CwDeserializer >> visitEach: anArray [
	"The JSON reader made it for this message only, so it can hold the result."

	^ self visitEach: anArray into: anArray
]

{ #category : 'visiting' }
CwDeserializer >> visitFloat: aFloat [

	^ aFloat
]

{ #category : 'visiting' }
CwDeserializer >> visitInteger: anInteger [

	^ anInteger
]

{ #category : 'visiting' }
CwDeserializer >> visitNil: anUndefinedObject [

	^ anUndefinedObject
]

{ #category : 'visiting' }
CwDeserializer >> visitSequence: anArray [
	"What an instruction stands for costs more than a plain value."

	| tag reader |
	(anArray size = 1 and: [ anArray first isArray ]) ifTrue: [ ^ self visitEach: anArray first ].
	tag := anArray ifEmpty: [ nil ] ifNotEmpty: [ anArray first ].
	reader := self class readers at: tag ifAbsent: [ self refuseExpression: anArray ].
	importer spend: 4.
	^ self perform: reader with: anArray
]

{ #category : 'visiting' }
CwDeserializer >> visitString: aString [

	^ aString
]
