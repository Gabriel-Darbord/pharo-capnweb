"
I copy a value of the application into a `CwPayload`, and refuse what cannot be sent. So a wrong argument is an error where the call is made, before anything goes out.

	(CwPayload copying: { 1. #two -> 3 }) value ""an error: an Association cannot be sent""

The copy has fewer kinds of values than the original: every sequence is an `Array`, every dictionary an `OrderedDictionary` with strings as keys, every set a `CwSet`, every exception a `CwError`. An object with exposed methods and a block are a `CwStub`.

A stub in the value stays with the application, and the copy holds a reference of its own. So it is for the value of a property, which can be read again. It is different for the answer of a call: a stub that is answered goes to the caller for good. Only if it came in the `arguments` of the same call it is copied, because these are released at the end of the call.

`copiedSize` is about how much memory the copy takes, which its payload then knows. If `isMetered` is true I work for the other side: the executor of the current turn counts that memory, and my work.
"
Class {
	#name : 'CwCopier',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'payload',
		'arguments',
		'isAnswer',
		'isMetered',
		'copiedSize'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwCopier class >> metered [
	"Answer a copier that counts its work for the current executor."

	^ self new
		  isMetered: true;
		  yourself
]

{ #category : 'copying' }
CwCopier >> copy: anObject [

	payload := CwPayload new.
	placer := [ :key :value | payload value: value ].
	[ payload value: (self visit: anObject) ] ifCurtailed: [ payload release ].
	payload size: copiedSize.
	isMetered ifTrue: [ payload countFor: CwTurn executor ].
	^ payload
]

{ #category : 'copying' }
CwCopier >> copyAnswer: anObject arguments: aCwPayload [
	"Copy what an exposed method answered to a call with the arguments in aCwPayload."

	arguments := aCwPayload.
	isAnswer := true.
	^ self copy: anObject
]

{ #category : 'private' }
CwCopier >> count: aString [
	"Count a string that I copy, and answer it."

	self countSize: (CwHolding sizeOfString: aString).
	^ aString
]

{ #category : 'private' }
CwCopier >> countSize: anInteger [
	"Count memory that the copy takes."

	copiedSize := copiedSize + anInteger
]

{ #category : 'private' }
CwCopier >> countValue [
	"Each value takes at least the place of a reference, and some work."

	self countSize: CwHolding sizeOfValue.
	isMetered ifTrue: [ CwTurn executor spend: 1 ]
]

{ #category : 'private' }
CwCopier >> hookOf: aCwStub [
	"Answer a reference for the payload."

	^ CwTurn do: [
			  | hook |
			  hook := aCwStub liveHook.
			  (self takes: aCwStub)
				  ifTrue: [ hook ]
				  ifFalse: [ hook dup ] ]
]

{ #category : 'initialization' }
CwCopier >> initialize [

	super initialize.
	isAnswer := false.
	isMetered := false.
	copiedSize := 0
]

{ #category : 'accessing' }
CwCopier >> isMetered: aBoolean [

	isMetered := aBoolean
]

{ #category : 'private' }
CwCopier >> keyOf: anAssociation [

	| key |
	key := anAssociation key.
	key isString ifFalse: [ CwError typeError: 'Cannot serialize a dictionary with a key that is not a string. Use a CwMap.' ].
	self countSize: (CwHolding sizeOfKey: key).
	^ key asString copy
]

{ #category : 'private' }
CwCopier >> signalNoPlaceForPromise [

	CwError typeError: ('Cannot serialize a promise as {1}. Await the value before {2}.' format: {
				 place.
				 (place = 'a key of a Map'
					  ifTrue: [ 'using it as a key' ]
					  ifFalse: [ 'adding it to the Set' ]) })
]

{ #category : 'private' }
CwCopier >> signalTooDeep [

	CwError signal: 'Serialization exceeded maximum allowed depth. (Does the message contain cycles?)'
]

{ #category : 'private' }
CwCopier >> spendFor: aCollection [

	self count: aCollection.
	isMetered ifTrue: [ CwTurn executor spend: aCollection size // 16 ]
]

{ #category : 'private' }
CwCopier >> takes: aCwStub [
	"Answer whether its hook goes over to the caller. It can go only once."

	| hook |
	isAnswer ifFalse: [ ^ false ].
	hook := aCwStub liveHook.
	^ aCwStub path isEmpty and: [ (arguments holds: hook) not and: [ (payload holds: hook) not ] ]
]

{ #category : 'visiting' }
CwCopier >> visit: anObject [

	self countValue.
	^ super visit: anObject
]

{ #category : 'visiting' }
CwCopier >> visitBigInt: aCwBigInt [

	^ aCwBigInt
]

{ #category : 'visiting' }
CwCopier >> visitBlob: aCwBlob [
	"The bytes of a blob never change, so its copy has the same ones. They stay in memory because of me, though."

	placer ifNil: [ CwError typeError: ('Cannot serialize a Blob as {1}.' format: { place }) ].
	self countSize: aCwBlob size.
	^ aCwBlob copy
]

{ #category : 'visiting' }
CwCopier >> visitBlock: aBlock [

	^ CwStub hook: (payload addHook: (CwTargetHook on: (CwBlockTarget on: aBlock)))
]

{ #category : 'private' }
CwCopier >> visitBody: aBody [

	(aBody isNil or: [ aBody isString or: [ (aBody isKindOf: ByteArray) or: [ aBody isKindOf: CwReadableStream ] ] ]) ifFalse: [
		self refuse: aBody ].
	^ self visit: aBody as: 'a body'
]

{ #category : 'visiting' }
CwCopier >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
CwCopier >> visitBytes: aByteArray [

	self spendFor: aByteArray.
	^ aByteArray copy
]

{ #category : 'visiting' }
CwCopier >> visitDate: aDateAndTime [

	^ aDateAndTime
]

{ #category : 'visiting' }
CwCopier >> visitDictionary: aDictionary [

	| result putter |
	self countSize: CwHolding sizeOfDictionary.
	result := OrderedDictionary new.
	putter := [ :key :value | result at: key put: value ].
	aDictionary associations do: [ :each |
			| key |
			key := self keyOf: each.
			result at: key put: (self visit: each value at: key placer: putter) ].
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitException: anException [
	"A property that cannot be sent is left out, so that the error itself always arrives."

	| error result putter |
	error := anException asCapnWebError.
	self
		count: error name;
		count: error messageText;
		count: (error stack ifNil: [ '' ]).
	result := error withoutProperties.
	putter := [ :key :value | result propertyAt: key put: value ].
	error properties associations do: [ :each | self visitProperty: each value at: each key copy placer: putter ].
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitFloat: aFloat [

	^ aFloat
]

{ #category : 'visiting' }
CwCopier >> visitHeaders: aCwHeaders [

	aCwHeaders pairs do: [ :each | each do: [ :text | self count: text ] ].
	^ aCwHeaders copy
]

{ #category : 'visiting' }
CwCopier >> visitInteger: anInteger [

	self countSize: anInteger bytesCount.
	^ anInteger
]

{ #category : 'visiting' }
CwCopier >> visitInvalidDate: aCwInvalidDate [

	^ aCwInvalidDate
]

{ #category : 'visiting' }
CwCopier >> visitMap: aCwMap [

	| result |
	self countSize: CwHolding sizeOfDictionary.
	result := CwMap new.
	aCwMap keysAndValuesDo: [ :key :value |
			| entry |
			entry := result add: (self visit: key as: 'a key of a Map') -> nil.
			entry value: (self visit: value at: nil placer: [ :ignored :object | entry value: object ]) ].
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitNil: anUndefinedObject [

	^ anUndefinedObject
]

{ #category : 'visiting' }
CwCopier >> visitObject: anObject [

	| interface |
	interface := CwInterface of: anObject class.
	interface isEmpty ifTrue: [ ^ self refuse: anObject ].
	^ CwStub hook: (payload addHook: (CwTargetHook on: (CwObjectTarget on: anObject interface: interface)))
]

{ #category : 'visiting' }
CwCopier >> visitPromise: aCwPromise [
	"The path stays as it is. So a property of a result that did not arrive costs no message of its own."

	placer ifNil: [ self signalNoPlaceForPromise ].
	^ payload
		  addPromise: (CwPromise hook: (payload addHook: (self hookOf: aCwPromise)) path: aCwPromise path)
		  placer: placer
		  place: place
]

{ #category : 'private' }
CwCopier >> visitProperty: anObject at: aString placer: aBlock [

	| level outerPlacer outerPlace mark |
	(#( 'name' 'message' 'stack' ) includes: aString) ifTrue: [ ^ self ].
	level := depth.
	outerPlacer := placer.
	outerPlace := place.
	mark := payload mark.
	[ aBlock value: aString value: (self visit: anObject at: aString placer: aBlock) ]
		on: CwError
		do: [
				depth := level.
				placer := outerPlacer.
				place := outerPlace.
				payload undoTo: mark ]
]

{ #category : 'visiting' }
CwCopier >> visitReadable: aCwReadableStream [
	"There is only one of it, which goes from hand to hand."

	isMetered ifTrue: [ CwError signal: 'Can''t copy a ReadableStream.' ].
	aCwReadableStream isStarted ifTrue: [ CwError typeError: 'Cannot serialize a ReadableStream that was read or sent already.' ].
	payload addHook: (CwTurn do: [ CwReadableHook on: aCwReadableStream ]).
	^ aCwReadableStream
]

{ #category : 'visiting' }
CwCopier >> visitRegExp: aCwRegExp [

	self
		count: aCwRegExp source;
		count: aCwRegExp flags.
	^ aCwRegExp copy
]

{ #category : 'visiting' }
CwCopier >> visitRequest: aCwRequest [
	"The settings are plain JSON, however deep. They get a copier of their own, which takes nothing else."

	| result |
	result := aCwRequest copy.
	(CwUrl text: (self count: result url asString)) isAbsolute ifFalse: [
		CwError typeError: 'Invalid URL. A URL without a scheme cannot be sent.' ].
	self count: aCwRequest method.
	result
		headers: (self visitHeaders: aCwRequest headers);
		body: (self visitBody: aCwRequest body);
		options: ((CwSettingCopier for: self) visitDictionary: aCwRequest options).
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitResponse: aCwResponse [

	self count: (aCwResponse statusText ifNil: [ '' ]).
	^ aCwResponse copy
		  headers: (self visitHeaders: aCwResponse headers);
		  body: (self visitBody: aCwResponse body);
		  yourself
]

{ #category : 'visiting' }
CwCopier >> visitSequence: aSequenceableCollection [

	self countSize: CwHolding sizeOfArray.
	^ self visitEach: aSequenceableCollection
]

{ #category : 'visiting' }
CwCopier >> visitSet: aCollection [

	self countSize: CwHolding sizeOfDictionary.
	^ CwSet withAll: (aCollection collect: [ :each | self visit: each as: 'an element of a Set' ] as: Array)
]

{ #category : 'visiting' }
CwCopier >> visitString: aString [

	self spendFor: aString.
	^ aString asString copy
]

{ #category : 'visiting' }
CwCopier >> visitStub: aCwStub [

	^ CwStub hook: (payload addHook: (self hookOf: aCwStub))
]

{ #category : 'visiting' }
CwCopier >> visitTypedArray: aCwTypedArray [

	self spendFor: aCwTypedArray bytes.
	^ aCwTypedArray copy
]

{ #category : 'visiting' }
CwCopier >> visitUndefined: aCwUndefined [

	^ aCwUndefined
]

{ #category : 'visiting' }
CwCopier >> visitUrl: aCwUrl [

	aCwUrl isAbsolute ifFalse: [ CwError typeError: 'Invalid URL. A URL without a scheme cannot be sent.' ].
	self count: aCwUrl text.
	^ aCwUrl copy
]

{ #category : 'visiting' }
CwCopier >> visitWritable: aCwWritableStream [
	"It goes to the other side for good: when nobody holds it there, it is aborted."

	| hook |
	hook := aCwWritableStream liveHook.
	hook isReleased ifTrue: [ CwError typeError: 'Cannot serialize a WritableStream that was closed or sent already.' ].
	^ CwWritableStream hook: (payload addHook: (isMetered
				    ifTrue: [ hook dup ]
				    ifFalse: [ hook ]))
]
