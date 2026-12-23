"
I copy a value of the application into a `CwPayload`, and refuse what cannot be sent. So a wrong argument is an error where the call is made, before anything goes out.

	(CwPayload copying: { 1. #two -> 3 }) value ""an error: an Association cannot be sent""

The copy has fewer kinds of values than the original: every sequence is an `Array`, every dictionary an `OrderedDictionary` with strings as keys, every set a `CwSet`, every exception a `CwError`. An object with exposed methods and a block are a `CwStub`.

A stub in the value stays with the application, and the copy holds a reference of its own. It is different for the answer of an exposed method: a stub that is answered goes to the caller for good. Only if it came in the `arguments` of the same call it is copied, because these are released at the end of the call.

If `isMetered` is true I work for the other side, and count what I copy.
"
Class {
	#name : 'CwCopier',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'payload',
		'arguments',
		'isAnswer',
		'isMetered'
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
CwCopier >> hookOf: aCwStub [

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
	isMetered := false
]

{ #category : 'accessing' }
CwCopier >> isMetered: aBoolean [

	isMetered := aBoolean
]

{ #category : 'private' }
CwCopier >> keyOf: anAssociation [

	^ anAssociation key isString
		  ifTrue: [ anAssociation key asString ]
		  ifFalse: [ CwError typeError: 'Cannot serialize a dictionary with a key that is not a string. Use a CwMap.' ]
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

	isMetered ifTrue: [ CwTurn executor spend: aCollection size // 16 ]
]

{ #category : 'private' }
CwCopier >> takes: aCwStub [
	"Answer whether the hook of aCwStub goes over to the caller. It can go only once."

	| hook |
	isAnswer ifFalse: [ ^ false ].
	hook := aCwStub liveHook.
	^ aCwStub path isEmpty and: [ (arguments holds: hook) not and: [ (payload holds: hook) not ] ]
]

{ #category : 'visiting' }
CwCopier >> visit: anObject [

	isMetered ifTrue: [ CwTurn executor spend: 1 ].
	^ super visit: anObject
]

{ #category : 'visiting' }
CwCopier >> visitBigInt: aCwBigInt [

	^ aCwBigInt
]

{ #category : 'visiting' }
CwCopier >> visitBlob: aCwBlob [

	placer ifNil: [ CwError typeError: ('Cannot serialize a Blob as {1}.' format: { place }) ].
	^ aCwBlob
]

{ #category : 'visiting' }
CwCopier >> visitBlock: aBlock [

	^ CwStub hook: (payload addHook: (CwTargetHook on: (CwBlockTarget on: aBlock)))
]

{ #category : 'private' }
CwCopier >> visitBody: anObject [

	(anObject isNil or: [ anObject isString or: [ anObject isKindOf: ByteArray ] ]) ifFalse: [ self refuse: anObject ].
	^ self visit: anObject as: 'a body'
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
	result := error withoutProperties.
	putter := [ :key :value | result propertyAt: key put: value ].
	error properties keysAndValuesDo: [ :key :value | self visitProperty: value at: key placer: putter ].
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitFloat: aFloat [

	^ aFloat
]

{ #category : 'visiting' }
CwCopier >> visitHeaders: aCwHeaders [

	^ aCwHeaders copy
]

{ #category : 'visiting' }
CwCopier >> visitInteger: anInteger [

	^ anInteger
]

{ #category : 'visiting' }
CwCopier >> visitInvalidDate: aCwInvalidDate [

	^ aCwInvalidDate
]

{ #category : 'visiting' }
CwCopier >> visitMap: aCwMap [

	| result |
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
CwCopier >> visitRegExp: aCwRegExp [

	^ aCwRegExp
]

{ #category : 'visiting' }
CwCopier >> visitRequest: aCwRequest [

	| result |
	result := aCwRequest copy.
	(CwUrl text: result url asString) isAbsolute ifFalse: [ CwError typeError: 'Invalid URL. A URL without a scheme cannot be sent.' ].
	result body: (self visitBody: aCwRequest body).
	^ result
]

{ #category : 'visiting' }
CwCopier >> visitResponse: aCwResponse [

	^ aCwResponse copy
		  body: (self visitBody: aCwResponse body);
		  yourself
]

{ #category : 'visiting' }
CwCopier >> visitSequence: aSequenceableCollection [

	^ self visitEach: aSequenceableCollection
]

{ #category : 'visiting' }
CwCopier >> visitSet: aCollection [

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

	^ aCwTypedArray
]

{ #category : 'visiting' }
CwCopier >> visitUndefined: aCwUndefined [

	^ aCwUndefined
]

{ #category : 'visiting' }
CwCopier >> visitUrl: aCwUrl [

	^ aCwUrl isAbsolute
		  ifTrue: [ aCwUrl ]
		  ifFalse: [ CwError typeError: 'Invalid URL. A URL without a scheme cannot be sent.' ]
]
