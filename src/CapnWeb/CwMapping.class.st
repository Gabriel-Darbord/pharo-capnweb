"
I follow the instructions that a `CwRecorder` of the other side wrote, once for each element of an array. A value that is no array is one element, and null or undefined stay what they are.

	(CwMapping captures: aCwPayload instructions: anArray) map: #(1 2 3)

I answer the `result` as a `CwPayload`. `variables` holds a hook for the element and for the result of each instruction. The `captures` came with the instructions, as the references of a payload. `holding` counts the memory of what I write.

For `CwInstructionReader` I take the place of the session: a number in an instruction is one of my variables, or one of my captures if it is negative.
"
Class {
	#name : 'CwMapping',
	#superclass : 'CwValueVisitor',
	#instVars : [
		'captures',
		'instructions',
		'variables',
		'result',
		'holding'
	],
	#category : 'CapnWeb-Mapping',
	#package : 'CapnWeb',
	#tag : 'Mapping'
}

{ #category : 'instance creation' }
CwMapping class >> captures: aCwPayload instructions: anArray [

	^ self new
		  captures: aCwPayload instructions: anArray;
		  yourself
]

{ #category : 'private' }
CwMapping >> apply: anElement placer: aBlock place: anObject [
	"Follow the instructions for one element. aBlock puts the result at its place, now and again when a missing part has arrived."

	instructions ifEmpty: [ CwError signal: 'Invalid empty mapper function.' ].
	[
		variables add: (CwValueHook payload: (CwCopier metered copy: anElement)).
		instructions allButLastDo: [ :each | variables add: ((CwInstructionReader for: self) read: each) asHook ].
		aBlock value: anObject value: ((CwInstructionReader for: self)
				 read: instructions last
				 into: result
				 placer: aBlock
				 place: anObject) ] ensure: [
			variables do: [ :each | each release ].
			variables removeAll ]
]

{ #category : 'accessing' }
CwMapping >> captures: aCwPayload instructions: anArray [

	captures := aCwPayload.
	instructions := anArray
]

{ #category : 'importing' }
CwMapping >> claimPipe: anInteger [

	CwError signal: 'A mapper function cannot use pipe readables.'
]

{ #category : 'importing' }
CwMapping >> exportAt: anInteger [

	| hooks index |
	anInteger < 0
		ifTrue: [
				hooks := captures hooks.
				index := anInteger negated ]
		ifFalse: [
				hooks := variables.
				index := anInteger + 1 ].
	^ hooks at: index ifAbsent: [ CwError signal: 'no such entry on exports table: ' , anInteger asString ]
]

{ #category : 'accessing' }
CwMapping >> holding [

	^ holding
]

{ #category : 'importing' }
CwMapping >> importPromise: anInteger [

	^ self importStub: anInteger
]

{ #category : 'importing' }
CwMapping >> importStub: anInteger [

	CwError signal: 'A mapper function cannot refer to exports.'
]

{ #category : 'initialization' }
CwMapping >> initialize [

	super initialize.
	holding := CwTurn executor newHolding.
	result := CwPayload new
		          hold: holding;
		          yourself.
	variables := OrderedCollection new
]

{ #category : 'accessing' }
CwMapping >> limits [

	^ CwLimits default
]

{ #category : 'mapping' }
CwMapping >> map: anObject [
	"Answer the payload of what the instructions make of anObject."

	[ self visit: anObject ] ifCurtailed: [ result release ].
	^ result
]

{ #category : 'private' }
CwMapping >> refuse: anObject [
	"Everything that is no array is one element."

	self apply: anObject placer: [ :key :value | result value: value ] place: nil
]

{ #category : 'counting' }
CwMapping >> spend: anInteger [
	"Count work that an instruction causes."

	CwTurn executor spend: anInteger
]

{ #category : 'visiting' }
CwMapping >> visitNil: anUndefinedObject [

	result value: anUndefinedObject
]

{ #category : 'visiting' }
CwMapping >> visitSequence: anArray [

	| results putter |
	results := Array new: anArray size.
	putter := [ :index :value | results at: index put: value ].
	result value: results.
	anArray withIndexDo: [ :each :index | self apply: each placer: putter place: index ]
]

{ #category : 'visiting' }
CwMapping >> visitUndefined: aCwUndefined [

	result value: aCwUndefined
]
