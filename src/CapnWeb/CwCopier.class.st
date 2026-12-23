"
I copy a value of the application into a `CwPayload`, and refuse what cannot be sent. So a wrong argument is an error where the call is made, before anything goes out.

	(CwPayload copying: { 1. #two -> 3 }) value ""an error: an Association cannot be sent""

The copy has fewer kinds of values than the original: every sequence is an `Array`, every dictionary an `OrderedDictionary` with strings as keys, every set a `CwSet`, every exception a `CwError`.
"
Class {
	#name : 'CwCopier',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'payload'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'copying' }
CwCopier >> copy: anObject [

	payload := CwPayload new.
	placer := [ :key :value | payload value: value ].
	payload value: (self visit: anObject).
	^ payload
]

{ #category : 'private' }
CwCopier >> keyOf: anAssociation [

	^ anAssociation key isString
		  ifTrue: [ anAssociation key asString ]
		  ifFalse: [ CwError typeError: 'Cannot serialize a dictionary with a key that is not a string. Use a CwMap.' ]
]

{ #category : 'private' }
CwCopier >> signalTooDeep [

	CwError signal: 'Serialization exceeded maximum allowed depth. (Does the message contain cycles?)'
]

{ #category : 'visiting - plain' }
CwCopier >> visitBigInt: aCwBigInt [

	^ aCwBigInt
]

{ #category : 'visiting - plain' }
CwCopier >> visitBlob: aCwBlob [

	placer ifNil: [ CwError typeError: ('Cannot serialize a Blob as {1}.' format: { place }) ].
	^ aCwBlob
]

{ #category : 'private' }
CwCopier >> visitBody: anObject [

	(anObject isNil or: [ anObject isString or: [ anObject isKindOf: ByteArray ] ]) ifFalse: [ self refuse: anObject ].
	^ self visit: anObject as: 'a body'
]

{ #category : 'visiting - plain' }
CwCopier >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting - plain' }
CwCopier >> visitBytes: aByteArray [

	^ aByteArray copy
]

{ #category : 'visiting - plain' }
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

{ #category : 'visiting - plain' }
CwCopier >> visitFloat: aFloat [

	^ aFloat
]

{ #category : 'visiting - plain' }
CwCopier >> visitHeaders: aCwHeaders [

	^ aCwHeaders copy
]

{ #category : 'visiting - plain' }
CwCopier >> visitInteger: anInteger [

	^ anInteger
]

{ #category : 'visiting - plain' }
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

{ #category : 'visiting - plain' }
CwCopier >> visitNil: anUndefinedObject [

	^ anUndefinedObject
]

{ #category : 'private' }
CwCopier >> visitProperty: anObject at: aString placer: aBlock [

	| level outerPlacer outerPlace |
	(#( 'name' 'message' 'stack' ) includes: aString) ifTrue: [ ^ self ].
	level := depth.
	outerPlacer := placer.
	outerPlace := place.
	[ aBlock value: aString value: (self visit: anObject at: aString placer: aBlock) ]
		on: CwError
		do: [
				depth := level.
				placer := outerPlacer.
				place := outerPlace ]
]

{ #category : 'visiting - plain' }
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

{ #category : 'visiting - plain' }
CwCopier >> visitString: aString [

	^ aString asString copy
]

{ #category : 'visiting - plain' }
CwCopier >> visitTypedArray: aCwTypedArray [

	^ aCwTypedArray
]

{ #category : 'visiting - plain' }
CwCopier >> visitUndefined: aCwUndefined [

	^ aCwUndefined
]

{ #category : 'visiting - plain' }
CwCopier >> visitUrl: aCwUrl [

	^ aCwUrl isAbsolute
		  ifTrue: [ aCwUrl ]
		  ifFalse: [ CwError typeError: 'Invalid URL. A URL without a scheme cannot be sent.' ]
]
