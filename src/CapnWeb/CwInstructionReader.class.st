"
I read one instruction of a `CwMapping`. The same instruction is read again for each element. So I copy its strings, and count my work: a short message with a long array could ask for a lot of it.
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

{ #category : 'reading' }
CwInstructionReader >> read: anExpression into: aCwPayload placer: aBlock place: anObject [
	"Answer the value of anExpression, whose references belong to aCwPayload."

	payload := aCwPayload.
	placer := aBlock.
	place := anObject.
	^ self visit: anExpression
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
	^ super visit: anObject
]

{ #category : 'visiting' }
CwInstructionReader >> visitString: aString [

	self spendFor: aString.
	^ aString copy
]
