"
I turn the block of a `map:` into instructions that the other side can follow.

	users map: [ :user | api call: 'photoOf' with: user / 'id' ]

The block runs once, here, with a placeholder instead of a user. No call goes out meanwhile: I write each one down, and answer a placeholder for its result. The other side follows my `instructions` once for each user, so the whole takes one round trip.

An instruction names what it needs by a number. 0 is the element, 1 the result of the first instruction, and so on. What comes from outside of the block, such as `api`, is in `captures`: -1 is the first of them. `numbers` remembers the number of each. The last instruction is the result of the block.

A `map:` in the block of another one has a recorder of its own. `parent` is the outer one, and my captures are numbers of its.

For `CwSerializer` I take the place of the session.
"
Class {
	#name : 'CwRecorder',
	#superclass : 'Object',
	#instVars : [
		'parent',
		'captures',
		'numbers',
		'instructions'
	],
	#category : 'CapnWeb-Mapping',
	#package : 'CapnWeb',
	#tag : 'Mapping'
}

{ #category : 'private' }
CwRecorder >> add: anArray [

	instructions add: anArray.
	^ self placeholder: instructions size
]

{ #category : 'recording' }
CwRecorder >> addMapOver: anInteger path: anArray captures: anArrayOfNumbers instructions: anotherArray [

	^ self add: {
			  'remap'.
			  anInteger.
			  anArray.
			  (anArrayOfNumbers collect: [ :each |
					   {
						   'import'.
						   each } ]).
			  anotherArray }
]

{ #category : 'recording' }
CwRecorder >> call: aCwHook path: anArray with: aCwPayload [
	"Take note of a call, and answer a placeholder for its result."

	^ [
		  | arguments |
		  arguments := ((CwSerializer for: self) write: aCwPayload value) first.
		  self add: {
				  'pipeline'.
				  (self numberOf: aCwHook).
				  anArray.
				  arguments } ] ensure: [ aCwPayload release ]
]

{ #category : 'private' }
CwRecorder >> captureNumbers [
	"Answer the numbers that my captures have for the outer recorder."

	^ captures hooks collect: [ :each | parent numberOf: each ] as: Array
]

{ #category : 'exporting' }
CwRecorder >> errorToSend: aCwError [

	^ nil
]

{ #category : 'exporting' }
CwRecorder >> exportStub: aCwHook [
	"Every other object is a capture."

	aCwHook release.
	CwError signal: 'Cannot send WritableStream inside a mapper function.'
]

{ #category : 'recording' }
CwRecorder >> get: aCwHook path: anArray [

	^ self add: {
			  'pipeline'.
			  (self numberOf: aCwHook).
			  anArray }
]

{ #category : 'exporting' }
CwRecorder >> importIdOf: aCwHook [
	"To the serializer, everything is known already. So an object that is written in the block is a capture as well."

	^ self numberOf: aCwHook
]

{ #category : 'initialization' }
CwRecorder >> initialize [

	super initialize.
	parent := CwCurrentRecorder value.
	captures := CwPayload new.
	numbers := IdentityDictionary new.
	instructions := OrderedCollection new
]

{ #category : 'accessing' }
CwRecorder >> limits [

	^ CwLimits default
]

{ #category : 'recording' }
CwRecorder >> map: aCwHook path: anArray with: aBlock [
	"Answer a hook for what aBlock makes of the value at the path of aCwHook."

	| subject |
	subject := parent ifNotNil: [ parent numberOf: aCwHook ].
	^ [
		  self record: aBlock.
		  parent ifNil: [ self mapOver: aCwHook path: anArray ] ifNotNil: [
				  parent
					  addMapOver: subject
					  path: anArray
					  captures: self captureNumbers
					  instructions: instructions asArray ] ] ensure: [ captures release ]
]

{ #category : 'private' }
CwRecorder >> mapOver: aCwHook path: anArray [
	"The hook takes the captures over."

	| taken |
	taken := captures.
	captures := CwPayload new.
	^ CwTurn do: [ aCwHook mapPath: anArray captures: taken instructions: instructions asArray ]
]

{ #category : 'recording' }
CwRecorder >> numberOf: aCwHook [
	"Answer the number for aCwHook in my instructions. What is not mine becomes a capture."

	^ (aCwHook numberFor: self) ifNil: [
			  numbers at: aCwHook ifAbsentPut: [
					  captures addHook: (CwTurn do: [ aCwHook dup ]).
					  captures hooks size negated ] ]
]

{ #category : 'private' }
CwRecorder >> placeholder: anInteger [

	^ CwPlaceholderHook recorder: self number: anInteger
]

{ #category : 'exporting' }
CwRecorder >> pumpFor: aCwReadableStream [

	CwError signal: 'Cannot send ReadableStream inside a mapper function.'
]

{ #category : 'private' }
CwRecorder >> record: aBlock [

	| payload |
	payload := CwPayload copying: (CwCurrentRecorder value: self during: [ aBlock cull: (CwPromise hook: (self placeholder: 0)) ]).
	[ instructions add: ((CwSerializer for: self) write: payload value) ] ensure: [ payload release ]
]

{ #category : 'exporting' }
CwRecorder >> unexport: aCollection [
	"Nothing was exported."

	
]
