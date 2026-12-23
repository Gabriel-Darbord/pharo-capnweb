"
I visit the values that Cap'n Web knows. A value answers `acceptCapnWebVisitor:` with the message of mine that says what it is, so nothing here asks for a class.

By default every visit is refused, with an error that names the class of the value. My subclasses define the visits they support.
"
Class {
	#name : 'CwValueVisitor',
	#superclass : 'Object',
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'private' }
CwValueVisitor >> refuse: anObject [
	"Name the class only. What the object prints may be long, or secret."

	| name |
	name := anObject class name.
	^ CwError typeError: (String streamContents: [ :out |
				   out
					   nextPutAll: 'Cannot serialize value: ';
					   nextPutAll: (name first isVowel
							    ifTrue: [ 'an ' ]
							    ifFalse: [ 'a ' ]);
					   nextPutAll: name ])
]

{ #category : 'visiting' }
CwValueVisitor >> visit: anObject [

	^ anObject acceptCapnWebVisitor: self
]

{ #category : 'visiting' }
CwValueVisitor >> visitBigInt: aCwBigInt [

	^ self refuse: aCwBigInt
]

{ #category : 'visiting' }
CwValueVisitor >> visitBlob: aCwBlob [

	^ self refuse: aCwBlob
]

{ #category : 'visiting' }
CwValueVisitor >> visitBlock: aBlock [

	^ self refuse: aBlock
]

{ #category : 'visiting' }
CwValueVisitor >> visitBoolean: aBoolean [

	^ self refuse: aBoolean
]

{ #category : 'visiting' }
CwValueVisitor >> visitBytes: aByteArray [

	^ self refuse: aByteArray
]

{ #category : 'visiting' }
CwValueVisitor >> visitDate: aDateAndTime [

	^ self refuse: aDateAndTime
]

{ #category : 'visiting' }
CwValueVisitor >> visitDictionary: aDictionary [

	^ self refuse: aDictionary
]

{ #category : 'visiting' }
CwValueVisitor >> visitException: anException [

	^ self refuse: anException
]

{ #category : 'visiting' }
CwValueVisitor >> visitFloat: aFloat [

	^ self refuse: aFloat
]

{ #category : 'visiting' }
CwValueVisitor >> visitHeaders: aCwHeaders [

	^ self refuse: aCwHeaders
]

{ #category : 'visiting' }
CwValueVisitor >> visitInteger: anInteger [

	^ self refuse: anInteger
]

{ #category : 'visiting' }
CwValueVisitor >> visitInvalidDate: aCwInvalidDate [

	^ self refuse: aCwInvalidDate
]

{ #category : 'visiting' }
CwValueVisitor >> visitMap: aCwMap [

	^ self refuse: aCwMap
]

{ #category : 'visiting' }
CwValueVisitor >> visitNil: anUndefinedObject [

	^ self refuse: anUndefinedObject
]

{ #category : 'visiting' }
CwValueVisitor >> visitObject: anObject [
	"Any object that none of my other messages describes."

	^ self refuse: anObject
]

{ #category : 'visiting' }
CwValueVisitor >> visitPromise: aCwPromise [

	^ self refuse: aCwPromise
]

{ #category : 'visiting' }
CwValueVisitor >> visitReadable: aCwReadableStream [

	^ self refuse: aCwReadableStream
]

{ #category : 'visiting' }
CwValueVisitor >> visitRegExp: aCwRegExp [

	^ self refuse: aCwRegExp
]

{ #category : 'visiting' }
CwValueVisitor >> visitRequest: aCwRequest [

	^ self refuse: aCwRequest
]

{ #category : 'visiting' }
CwValueVisitor >> visitResponse: aCwResponse [

	^ self refuse: aCwResponse
]

{ #category : 'visiting' }
CwValueVisitor >> visitSequence: aSequenceableCollection [

	^ self refuse: aSequenceableCollection
]

{ #category : 'visiting' }
CwValueVisitor >> visitSet: aCollection [

	^ self refuse: aCollection
]

{ #category : 'visiting' }
CwValueVisitor >> visitString: aString [

	^ self refuse: aString
]

{ #category : 'visiting' }
CwValueVisitor >> visitStub: aCwStub [

	^ self refuse: aCwStub
]

{ #category : 'visiting' }
CwValueVisitor >> visitTypedArray: aCwTypedArray [

	^ self refuse: aCwTypedArray
]

{ #category : 'visiting' }
CwValueVisitor >> visitUndefined: aCwUndefined [

	^ self refuse: aCwUndefined
]

{ #category : 'visiting' }
CwValueVisitor >> visitUrl: aCwUrl [

	^ self refuse: aCwUrl
]

{ #category : 'visiting' }
CwValueVisitor >> visitWritable: aCwWritableStream [

	^ self refuse: aCwWritableStream
]
