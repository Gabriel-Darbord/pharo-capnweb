"
I am the content of one message: the arguments of a call, or its result.

My `value` belongs to me. It shares nothing with the objects of the application, because the two sides of a call must not change the same collection, and because I put results into it.

`hooks` are the references that my value holds, which I give back when I am released. `holdings` count its memory until then, and `size` is about how much it is. `promises` are the places in my value where a result is still missing, as `CwMissingPart`s. `complete` waits for all of them, and puts the results in their places. `completion` is the `CwDeferred` that it answers.
"
Class {
	#name : 'CwPayload',
	#superclass : 'Object',
	#instVars : [
		'value',
		'promises',
		'completion',
		'hooks',
		'holdings',
		'size'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwPayload class >> copying: anObject [
	"Answer a payload with a copy of anObject. Signal a TypeError if it cannot be sent."

	^ CwCopier new copy: anObject
]

{ #category : 'instance creation' }
CwPayload class >> empty [
	"Answer the arguments of a call without arguments."

	^ self new
		  value: #(  );
		  yourself
]

{ #category : 'references' }
CwPayload >> addHook: aCwHook [

	^ hooks add: aCwHook
]

{ #category : 'references' }
CwPayload >> addPromise: aCwPromise placer: aBlock place: anObject [

	promises add: (CwMissingPart promise: aCwPromise placer: aBlock place: anObject).
	^ aCwPromise
]

{ #category : 'references' }
CwPayload >> adopt: aCwHook [
	"Let my value be nothing but a stub for aCwHook."

	value := CwStub hook: (self addHook: aCwHook)
]

{ #category : 'converting' }
CwPayload >> asHook [
	"Answer a hook for my value. If I am nothing but one stub, that is the hook of the stub."

	| reader |
	reader := CwPathReader new follow: #(  ) from: value.
	^ (reader stub isNotNil and: [ reader stub path isEmpty ])
		  ifTrue: [ reader stub liveHook ]
		  ifFalse: [ CwValueHook payload: self ]
]

{ #category : 'completing' }
CwPayload >> complete [
	"Answer a deferred that has me as its result, once every missing result is in its place. The first error is the error of the whole."

	completion ifNotNil: [ ^ completion ].
	completion := CwDeferred new.
	self fillMissingParts.
	^ completion
]

{ #category : 'completing' }
CwPayload >> completeFor: aCwExecutor [
	"The same as `complete`, but a call of aCwExecutor waits for it, and may not wait for ever."

	| limit |
	self complete isSettled ifTrue: [ ^ completion ].
	aCwExecutor callTimeout ifNil: [ ^ completion ].
	limit := CwDeadline after: aCwExecutor callTimeout do: [ completion reject: aCwExecutor timeoutError ].
	completion whenSettled: [ limit cancel ].
	^ completion
]

{ #category : 'references' }
CwPayload >> countFor: aCwExecutor [
	"Answer me. My value waits in memory for the other side of aCwExecutor until I am released. If that is too much, release me and signal an error."

	CwTurn do: [
			| holding |
			holding := aCwExecutor newHolding.
			self hold: holding.
			[ holding add: size ] ifCurtailed: [ self release ] ]
]

{ #category : 'copying' }
CwPayload >> duplicate [
	"Answer another payload with an equal value, which holds references of its own."

	^ CwCopier metered copy: value
]

{ #category : 'private' }
CwPayload >> fillMissingParts [
	"Ask for all results at once, then wait for each one."

	| missing |
	missing := promises size.
	missing = 0 ifTrue: [ ^ completion resolve: self ].
	promises do: [ :each |
			each result
				whenResolved: [ :payload |
						completion isSettled ifFalse: [
								self put: payload at: each.
								missing := missing - 1.
								missing = 0 ifTrue: [
										promises removeAll.
										completion resolve: self ] ] ]
				whenRejected: [ :error | completion reject: error ] ]
]

{ #category : 'testing' }
CwPayload >> hasReferences [

	^ hooks isNotEmpty
]

{ #category : 'references' }
CwPayload >> hold: aCwHolding [
	"I need the memory of aCwHolding until I am released."

	holdings add: aCwHolding.
	aCwHolding retain
]

{ #category : 'accessing' }
CwPayload >> holdings [

	^ holdings
]

{ #category : 'testing' }
CwPayload >> holds: aCwHook [

	^ hooks anySatisfy: [ :each | each == aCwHook ]
]

{ #category : 'accessing' }
CwPayload >> hooks [

	^ hooks
]

{ #category : 'initialization' }
CwPayload >> initialize [

	super initialize.
	hooks := OrderedCollection new.
	promises := OrderedCollection new.
	holdings := OrderedCollection new.
	size := 0
]

{ #category : 'testing' }
CwPayload >> isComplete [
	"Answer whether no result is missing in my value."

	^ promises isEmpty
]

{ #category : 'references' }
CwPayload >> letGo [
	"My value belongs to the application now, and does not count any longer as waiting."

	holdings do: [ :each | each release ].
	holdings removeAll
]

{ #category : 'references' }
CwPayload >> mark [
	"Answer where I am, for `undoTo:`."

	^ hooks size -> promises size
]

{ #category : 'accessing' }
CwPayload >> promiseHook [
	"If my value is nothing but a promise, answer its hook, otherwise nil."

	| reader |
	reader := CwPathReader new follow: #(  ) from: value.
	^ (reader isAtEnd or: [ reader stub path isNotEmpty ]) ifFalse: [ reader stub liveHook ]
]

{ #category : 'accessing' }
CwPayload >> promises [

	^ promises
]

{ #category : 'private' }
CwPayload >> put: aCwPayload at: aCwMissingPart [
	"aCwPayload belongs to the promise, which others may use too. So I take a copy. A promise whose result holds no reference has done its work, and I need it no longer."

	[
		| copy |
		copy := aCwPayload duplicate.
		hooks addAll: copy hooks.
		holdings addAll: copy holdings.
		aCwMissingPart put: copy value.
		copy hasReferences ifFalse: [ self releaseHook: aCwMissingPart hook ] ]
		on: CwError
		do: [ :error | completion reject: error ]
]

{ #category : 'references' }
CwPayload >> release [
	"Give back all the references in my value. Who still waits for a missing part gets an error."

	CwTurn do: [
			hooks do: [ :each | each release ].
			hooks removeAll.
			self letGo.
			completion ifNotNil: [ completion reject: (CwError message: 'RPC was canceled because the RpcPromise was disposed.') ] ]
]

{ #category : 'private' }
CwPayload >> releaseHook: aCwHook [

	hooks remove: aCwHook ifAbsent: [ ^ self ].
	aCwHook release
]

{ #category : 'accessing' }
CwPayload >> size [
	"Answer about how many bytes my value takes, without what was put into it later."

	^ size
]

{ #category : 'accessing' }
CwPayload >> size: anInteger [

	size := anInteger
]

{ #category : 'references' }
CwPayload >> undoTo: aMark [
	"Give back what I took since `mark` answered aMark."

	CwTurn do: [ [ hooks size > aMark key ] whileTrue: [ hooks removeLast release ] ].
	[ promises size > aMark value ] whileTrue: [ promises removeLast ]
]

{ #category : 'evaluating' }
CwPayload >> value [

	^ value
]

{ #category : 'accessing' }
CwPayload >> value: anObject [

	value := anObject
]
