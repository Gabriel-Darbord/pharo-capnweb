"
I am a result that may not be there yet, inside of the library. The application sees a `CwPromise` instead.

	deferred := CwDeferred new.
	deferred
		whenResolved: [ :value | value traceCr ]
		whenRejected: [ :error | error messageText traceCr ].
	CwTurn do: [ deferred resolve: 42 ]

The first `resolve:` or `reject:` counts, the others do nothing. The callbacks run in the turn, in the order in which they came.
"
Class {
	#name : 'CwDeferred',
	#superclass : 'Object',
	#instVars : [
		'state',
		'value',
		'callbacks'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'instance creation' }
CwDeferred class >> rejected: anError [

	^ self new
		  reject: anError;
		  yourself
]

{ #category : 'instance creation' }
CwDeferred class >> resolved: anObject [

	^ self new
		  resolve: anObject;
		  yourself
]

{ #category : 'settling' }
CwDeferred >> follow: aCwDeferred [
	"Take the result of aCwDeferred when it is there."

	aCwDeferred whenResolved: [ :object | self resolve: object ] whenRejected: [ :error | self reject: error ]
]

{ #category : 'initialization' }
CwDeferred >> initialize [

	super initialize.
	state := #pending.
	callbacks := OrderedCollection new
]

{ #category : 'testing' }
CwDeferred >> isRejected [

	^ state == #rejected
]

{ #category : 'testing' }
CwDeferred >> isResolved [

	^ state == #resolved
]

{ #category : 'testing' }
CwDeferred >> isSettled [

	^ state ~~ #pending
]

{ #category : 'settling' }
CwDeferred >> reject: anError [

	self settle: #rejected with: anError
]

{ #category : 'settling' }
CwDeferred >> resolve: anObject [

	self settle: #resolved with: anObject
]

{ #category : 'private' }
CwDeferred >> schedule: aCallback [

	CwTurn
		later: [
				(self isResolved
					 ifTrue: [ aCallback first ]
					 ifFalse: [ aCallback second ]) cull: value ]
		for: aCallback third
]

{ #category : 'private' }
CwDeferred >> settle: aSymbol with: anObject [

	CwTurn do: [
			self isSettled ifFalse: [
					state := aSymbol.
					value := anObject.
					callbacks do: [ :each | self schedule: each ].
					callbacks := nil ] ]
]

{ #category : 'waiting' }
CwDeferred >> then: aBlock [
	"Answer the deferred result of aBlock, which takes my result. An error of mine or of aBlock is its error."

	| result |
	result := self class new.
	self
		whenResolved: [ :object |
				[ result resolve: (aBlock value: object) ]
					on: Error
					do: [ :error | result reject: error asCapnWebError ] ]
		whenRejected: [ :error | result reject: error ].
	^ result
]

{ #category : 'evaluating' }
CwDeferred >> value [
	"Answer the result, or the error."

	^ value
]

{ #category : 'waiting' }
CwDeferred >> wait: aDurationOrNil [
	"Let the current process wait until I have a result, and answer whether I have one. This is for the application: a turn cannot wait."

	self isSettled ifTrue: [ ^ true ].
	CwCurrentActivity value
		ifNil: [ self waitInPlainProcess: aDurationOrNil ]
		ifNotNil: [ :activity | activity waitFor: self atMost: aDurationOrNil ].
	^ self isSettled
]

{ #category : 'waiting' }
CwDeferred >> waitForStream [
	"Let the current process wait for a stream to go on, and answer my result or signal my error. A call that waits for a stream which moves is not late."

	self wait: nil.
	self isRejected ifTrue: [ value copy signal ].
	CwCurrentActivity value ifNotNil: [ :activity | activity renew ].
	^ value
]

{ #category : 'private' }
CwDeferred >> waitInPlainProcess: aDurationOrNil [

	| semaphore |
	semaphore := Semaphore new.
	self whenSettled: [ semaphore signal ].
	aDurationOrNil ifNil: [ semaphore wait ] ifNotNil: [ semaphore waitTimeoutMilliseconds: aDurationOrNil asMilliSeconds ]
]

{ #category : 'waiting' }
CwDeferred >> whenResolved: aBlock whenRejected: anotherBlock [
	"Run one of the blocks in a later step of a turn, with the result or with the error."

	CwTurn do: [
			| callback |
			callback := {
				            aBlock.
				            anotherBlock.
				            CwTurn executor }.
			self isSettled
				ifTrue: [ self schedule: callback ]
				ifFalse: [ callbacks add: callback ] ]
]

{ #category : 'waiting' }
CwDeferred >> whenSettled: aBlock [

	self whenResolved: aBlock whenRejected: aBlock
]
