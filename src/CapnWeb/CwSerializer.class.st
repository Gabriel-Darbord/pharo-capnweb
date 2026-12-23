"
I turn the value of a `CwPayload` into an expression of the protocol: a tree of arrays, dictionaries, strings, numbers, booleans and nil, which `CwJsonWriter` writes.

	(CwSerializer for: CwNoSession new) visit: DateAndTime now

`exporter` is the session. It gives a number to each reference that goes out. I remember these numbers, and give them back if the value turns out to be impossible to send.
"
Class {
	#name : 'CwSerializer',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'exporter',
		'exports',
		'pumps'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwSerializer class >> for: aSession [

	^ self new
		  exporter: aSession;
		  yourself
]

{ #category : 'private' }
CwSerializer >> addOptionsOf: aCwRequest to: aDictionary [

	| options defaults |
	options := aCwRequest options.
	defaults := aCwRequest class optionDefaults.
	defaults keysAndValuesDo: [ :key :default |
		options at: key ifPresent: [ :value | value = default ifFalse: [ aDictionary at: key put: value ] ] ].
	options keysAndValuesDo: [ :key :value | (defaults includesKey: key) ifFalse: [ aDictionary at: key put: value ] ]
]

{ #category : 'private' }
CwSerializer >> base64: aByteArray [

	^ (ZnBase64Encoder new encode: aByteArray) trimRight: [ :each | each = $= ]
]

{ #category : 'private' }
CwSerializer >> bigInt: anInteger [

	^ {
		  'bigint'.
		  anInteger printString }
]

{ #category : 'private' }
CwSerializer >> exported: anInteger [

	^ exports add: anInteger
]

{ #category : 'initialization' }
CwSerializer >> exporter: aSession [

	exporter := aSession.
	limits := aSession limits
]

{ #category : 'initialization' }
CwSerializer >> initialize [

	super initialize.
	exports := OrderedCollection new.
	pumps := OrderedCollection new
]

{ #category : 'private' }
CwSerializer >> pipeFor: aCwReadableStream [
	"The stream goes through a pipe, and the message holds the number of it."

	^ {
		  'readable'.
		  (pumps add: (exporter pumpFor: aCwReadableStream)) id }
]

{ #category : 'private' }
CwSerializer >> signalTooDeep [

	CwError signal: 'Serialization exceeded maximum allowed depth. (Does the message contain cycles?)'
]

{ #category : 'private' }
CwSerializer >> undo [

	exporter unexport: exports.
	pumps do: [ :each | each drop ]
]

{ #category : 'visiting' }
CwSerializer >> visitBigInt: aCwBigInt [

	^ self bigInt: aCwBigInt asInteger
]

{ #category : 'visiting' }
CwSerializer >> visitBlob: aCwBlob [
	"The bytes follow as a stream, because there may be many of them."

	^ {
		  'blob'.
		  aCwBlob type.
		  (self pipeFor: (CwReadableStream on: aCwBlob bytes readStream)) }
]

{ #category : 'visiting' }
CwSerializer >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
CwSerializer >> visitBytes: aByteArray [

	^ {
		  'bytes'.
		  (self base64: aByteArray) }
]

{ #category : 'visiting' }
CwSerializer >> visitDate: aDateAndTime [
	"JavaScript counts milliseconds, and has no time zone in a date."

	^ {
		  'date'.
		  (aDateAndTime - DateAndTime unixEpoch) asMilliSeconds floor }
]

{ #category : 'visiting' }
CwSerializer >> visitDictionary: aDictionary [

	| result |
	result := OrderedDictionary new.
	aDictionary associations do: [ :each | result at: each key put: (self visit: each value as: each key) ].
	^ result
]

{ #category : 'visiting' }
CwSerializer >> visitException: aCwError [
	"The session may replace the error by another one, which then may carry a stack."

	| replacement error properties |
	replacement := exporter errorToSend: aCwError.
	error := replacement ifNil: [ aCwError ] ifNotNil: [ (CwErrorCopier new copy: replacement) value ].
	properties := OrderedDictionary new.
	error properties keysAndValuesDo: [ :key :value | properties at: key put: (self visit: value as: key) ].
	^ Array streamContents: [ :out |
			  | stack |
			  stack := replacement ifNotNil: [ error stack ].
			  out
				  nextPut: 'error';
				  nextPut: error name;
				  nextPut: error messageText.
			  properties ifEmpty: [ stack ifNotNil: [ out nextPut: stack ] ] ifNotEmpty: [
					  out
						  nextPut: stack;
						  nextPut: properties ] ]
]

{ #category : 'visiting' }
CwSerializer >> visitFloat: aFloat [

	aFloat isNaN ifTrue: [ ^ #( 'nan' ) ].
	aFloat isInfinite ifFalse: [ ^ aFloat ].
	^ aFloat > 0
		  ifTrue: [ #( 'inf' ) ]
		  ifFalse: [ #( '-inf' ) ]
]

{ #category : 'visiting' }
CwSerializer >> visitHeaders: aCwHeaders [

	^ {
		  'headers'.
		  aCwHeaders pairs }
]

{ #category : 'visiting' }
CwSerializer >> visitInteger: anInteger [
	"A number of JavaScript is a double. Beyond 2^53 - 1 it has no longer every integer."

	^ anInteger abs <= 9007199254740991
		  ifTrue: [ anInteger ]
		  ifFalse: [ self bigInt: anInteger ]
]

{ #category : 'visiting' }
CwSerializer >> visitInvalidDate: aCwInvalidDate [

	^ #( 'date' nil )
]

{ #category : 'visiting' }
CwSerializer >> visitMap: aCwMap [

	^ {
		  'map'.
		  (aCwMap associations
			   collect: [ :each |
					   {
						   (self visit: each key as: 'a key of a Map').
						   (self visit: each value as: 'a value of a Map') } ]
			   as: Array) }
]

{ #category : 'visiting' }
CwSerializer >> visitNil: anUndefinedObject [

	^ anUndefinedObject
]

{ #category : 'visiting' }
CwSerializer >> visitPromise: aCwPromise [

	| hook path |
	hook := aCwPromise liveHook.
	path := aCwPromise path.
	(exporter importIdOf: hook) ifNotNil: [ :id |
			^ path
				  ifEmpty: [
						  {
							  'pipeline'.
							  id } ]
				  ifNotEmpty: [
						  {
							  'pipeline'.
							  id.
							  path } ] ].
	hook := path ifEmpty: [ hook dup ] ifNotEmpty: [ hook getPath: path ].
	^ {
		  'promise'.
		  (self exported: (exporter exportPromise: hook)) }
]

{ #category : 'visiting' }
CwSerializer >> visitReadable: aCwReadableStream [

	^ self pipeFor: aCwReadableStream
]

{ #category : 'visiting' }
CwSerializer >> visitRegExp: aCwRegExp [

	^ aCwRegExp flags
		  ifEmpty: [
				  {
					  'regexp'.
					  aCwRegExp source } ]
		  ifNotEmpty: [ :flags |
				  {
					  'regexp'.
					  aCwRegExp source.
					  flags } ]
]

{ #category : 'visiting' }
CwSerializer >> visitRequest: aCwRequest [

	| settings |
	settings := OrderedDictionary new.
	aCwRequest method = 'GET' ifFalse: [ settings at: 'method' put: aCwRequest method asString ].
	aCwRequest headers isEmpty ifFalse: [ settings at: 'headers' put: aCwRequest headers pairs ].
	aCwRequest body ifNotNil: [ :body |
			settings
				at: 'body' put: (self visit: body as: 'a body');
				at: 'duplex' put: 'half' ].
	self addOptionsOf: aCwRequest to: settings.
	^ {
		  'request'.
		  aCwRequest url asString.
		  settings }
]

{ #category : 'visiting' }
CwSerializer >> visitResponse: aCwResponse [

	| settings |
	settings := OrderedDictionary new.
	aCwResponse status = 200 ifFalse: [ settings at: 'status' put: aCwResponse status ].
	aCwResponse statusText isEmptyOrNil ifFalse: [ settings at: 'statusText' put: aCwResponse statusText ].
	aCwResponse headers isEmpty ifFalse: [ settings at: 'headers' put: aCwResponse headers pairs ].
	^ {
		  'response'.
		  (self visit: aCwResponse body as: 'a body').
		  settings }
]

{ #category : 'visiting' }
CwSerializer >> visitSequence: anArray [

	^ { (self visitEach: anArray) }
]

{ #category : 'visiting' }
CwSerializer >> visitSet: aCwSet [

	^ {
		  'set'.
		  (self visitEach: aCwSet elements) }
]

{ #category : 'visiting' }
CwSerializer >> visitString: aString [

	^ aString
]

{ #category : 'visiting' }
CwSerializer >> visitStub: aCwStub [
	"An object of the other side goes home under its own number. Any other object gets one."

	| hook |
	hook := aCwStub liveHook.
	(exporter importIdOf: hook) ifNotNil: [ :id |
			^ {
				  'import'.
				  id } ].
	^ {
		  'export'.
		  (self exported: (exporter exportStub: hook dup)) }
]

{ #category : 'visiting' }
CwSerializer >> visitTypedArray: aCwTypedArray [

	aCwTypedArray typeName = 'Uint8Array' ifTrue: [ ^ self visitBytes: aCwTypedArray bytes ].
	^ {
		  'bytes'.
		  (self base64: aCwTypedArray bytes).
		  aCwTypedArray typeName }
]

{ #category : 'visiting' }
CwSerializer >> visitUndefined: aCwUndefined [

	^ #( 'undefined' )
]

{ #category : 'visiting' }
CwSerializer >> visitUrl: aCwUrl [

	^ {
		  'url'.
		  aCwUrl text }
]

{ #category : 'visiting' }
CwSerializer >> visitWritable: aCwWritableStream [

	^ {
		  'writable'.
		  (self exported: (exporter exportStub: aCwWritableStream liveHook dup)) }
]

{ #category : 'writing' }
CwSerializer >> write: anObject [
	"Answer the expression for anObject. If it cannot be sent, take back the numbers that I gave out, and signal the error."

	| expression |
	expression := [ self visit: anObject ] ifCurtailed: [ self undo ].
	pumps do: [ :each | each start ].
	^ expression
]

{ #category : 'writing' }
CwSerializer >> writeCaptures: aCollectionOfHooks [
	"Answer the expressions for what the instructions of a `map:` use from elsewhere. The hooks stay with who gave them."

	^ [
		  aCollectionOfHooks
			  collect: [ :each |
				  (exporter importIdOf: each)
					  ifNotNil: [ :id |
						  {
							  'import'.
							  id } ]
					  ifNil: [
						  {
							  'export'.
							  (self exported: (exporter exportStub: each dup)) } ] ]
			  as: Array ] ifCurtailed: [ exporter unexport: exports ]
]
