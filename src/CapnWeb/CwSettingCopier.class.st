"
I copy a setting of a `CwRequest`, such as `cf`. JavaScript writes it into the message as plain JSON. So I refuse everything that JSON does not have, and no reference can hide in it.

	(CwRequest url: 'https://example.com/')
		optionAt: 'cf' put: { 'tags' -> #('a' 'b') } asDictionary;
		yourself

`copier` works on the message with the request. It counts what I copy.
"
Class {
	#name : 'CwSettingCopier',
	#superclass : 'CwTreeVisitor',
	#instVars : [
		'copier'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwSettingCopier class >> for: aCwCopier [

	^ self new
		  copier: aCwCopier;
		  yourself
]

{ #category : 'initialization' }
CwSettingCopier >> copier: aCwCopier [

	copier := aCwCopier
]

{ #category : 'private' }
CwSettingCopier >> signalTooDeep [

	copier signalTooDeep
]

{ #category : 'visiting' }
CwSettingCopier >> visit: anObject [

	copier countValue.
	^ super visit: anObject
]

{ #category : 'visiting' }
CwSettingCopier >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
CwSettingCopier >> visitDictionary: aDictionary [

	| result |
	copier countSize: CwHolding sizeOfDictionary.
	result := OrderedDictionary new.
	aDictionary associations do: [ :each | result at: (copier keyOf: each) put: (self visit: each value as: 'a setting') ].
	^ result
]

{ #category : 'visiting' }
CwSettingCopier >> visitFloat: aFloat [

	^ aFloat isFinite
		  ifTrue: [ aFloat ]
		  ifFalse: [ self refuse: aFloat ]
]

{ #category : 'visiting' }
CwSettingCopier >> visitInteger: anInteger [

	^ copier visitInteger: anInteger
]

{ #category : 'visiting' }
CwSettingCopier >> visitNil: anUndefinedObject [

	^ anUndefinedObject
]

{ #category : 'visiting' }
CwSettingCopier >> visitSequence: aSequenceableCollection [

	copier countSize: CwHolding sizeOfArray.
	^ self visitEach: aSequenceableCollection
]

{ #category : 'visiting' }
CwSettingCopier >> visitString: aString [

	^ copier visitString: aString
]
