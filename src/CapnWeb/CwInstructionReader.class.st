"
I read one instruction of a `CwMapping`. The same instruction is read again for each element. So I leave it as it is, copy all that somebody could change, and count my work: a short message with a long array could ask for a lot of it.
"
Class {
	#name : 'CwInstructionReader',
	#superclass : 'CwDeserializer',
	#category : 'CapnWeb-Mapping',
	#package : 'CapnWeb',
	#tag : 'Mapping'
}

{ #category : 'private' }
CwInstructionReader >> headersFrom: aCollectionOfPairs [

	self spendFor: aCollectionOfPairs.
	^ super headersFrom: aCollectionOfPairs
]

{ #category : 'private' }
CwInstructionReader >> keyFrom: aString [

	self spendFor: aString.
	^ aString copy
]

{ #category : 'reading' }
CwInstructionReader >> read: anExpression into: aCwPayload placer: aBlock place: anObject [
	"Answer the value of anExpression, whose references belong to aCwPayload."

	payload := aCwPayload.
	placer := aBlock.
	place := anObject.
	^ self visit: anExpression
]

{ #category : 'private' }
CwInstructionReader >> settingFrom: anObject [

	| copy |
	copy := CwCopier metered copy: anObject.
	importer holding add: copy size.
	copy release.
	^ copy value
]

{ #category : 'private' }
CwInstructionReader >> spendFor: aCollection [
	"A copy takes time and memory."

	CwTurn executor spend: aCollection size // 16.
	importer holding add: aCollection size
]

{ #category : 'private' }
CwInstructionReader >> stringAt: anInteger of: anArray [

	| string |
	string := super stringAt: anInteger of: anArray.
	self spendFor: string.
	^ string copy
]

{ #category : 'visiting' }
CwInstructionReader >> visit: anObject [

	CwTurn executor spend: 1.
	importer holding add: CwHolding sizeOfValue.
	^ super visit: anObject
]

{ #category : 'visiting' }
CwInstructionReader >> visitDictionary: aDictionary [

	| result putter |
	importer holding add: CwHolding sizeOfDictionary.
	result := OrderedDictionary new.
	putter := [ :key :value | result at: key put: value ].
	aDictionary keysAndValuesDo: [ :name :value |
			| key |
			key := self keyFrom: name.
			result at: key put: (self visit: value at: key placer: putter) ].
	^ result
]

{ #category : 'visiting' }
CwInstructionReader >> visitEach: anArray [

	^ self visitEach: anArray into: (Array new: anArray size)
]

{ #category : 'visiting' }
CwInstructionReader >> visitString: aString [

	self spendFor: aString.
	^ aString copy
]
