"
I am an object that the other side can call. The `CwInterface` of its class says under which names, and nothing else can be reached.
"
Class {
	#name : 'CwObjectTarget',
	#superclass : 'CwTarget',
	#instVars : [
		'object',
		'interface'
	],
	#category : 'CapnWeb-Exposure',
	#package : 'CapnWeb',
	#tag : 'Exposure'
}

{ #category : 'instance creation' }
CwObjectTarget class >> on: anObject interface: aCwInterface [

	^ self new
		  object: anObject interface: aCwInterface;
		  yourself
]

{ #category : 'calling' }
CwObjectTarget >> callableAt: anArray [

	anArray ifEmpty: [ ^ nil ].
	^ (interface callNamed: anArray first) ifNotNil: [ :method | [ :arguments | self run: method with: arguments ] ]
]

{ #category : 'references' }
CwObjectTarget >> lastReferenceReleased [

	interface releaseMethod ifNotNil: [ :method | CwTurn executor run: [ self run: method with: #(  ) ] ]
]

{ #category : 'accessing' }
CwObjectTarget >> object: anObject interface: aCwInterface [

	object := anObject.
	interface := aCwInterface
]

{ #category : 'calling' }
CwObjectTarget >> property: aName of: aCwTargetHook [

	(interface propertyNamed: aName) ifNotNil: [ :method |
			^ aCwTargetHook
				  protect: [ aCwTargetHook run: [ :arguments | self run: method with: arguments ] with: CwPayload empty ]
				  releasing: CwPayload empty ].
	(interface callNamed: aName) ifNotNil: [
		^ CwValueHook payload: (CwPayload empty adopt: (CwTargetHook on: (CwMethodTarget name: aName of: self))) ].
	^ super property: aName of: aCwTargetHook
]

{ #category : 'private' }
CwObjectTarget >> run: aCompiledMethod with: anArray [
	"The selector is the one of a method that says itself that it is exposed. A method that has nothing to answer answers its receiver, which is undefined in JavaScript."

	| arguments answer |
	arguments := Array new: aCompiledMethod numArgs.
	arguments
		replaceFrom: 1
		to: (arguments size min: anArray size)
		with: anArray
		startingAt: 1.
	answer := object perform: aCompiledMethod selector withArguments: arguments.
	^ answer == object
		  ifTrue: [ CwUndefined default ]
		  ifFalse: [ answer ]
]
