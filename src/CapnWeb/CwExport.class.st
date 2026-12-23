"
I am one entry in the table of what a session holds for the other side. `count` says how many times the other side got my number. When it gave all of them back, my hook is released.

`isPulled` is true once the other side asked for my value, which it does only once. `isReleasedWhenSent` is true for a write to a stream: nobody releases it.

`pipe` is there if I am the end of a pipe into which the other side writes. It gives the other end away once, and then `isClaimed`. `holding` counts the memory of the message that made me.
"
Class {
	#name : 'CwExport',
	#superclass : 'Object',
	#instVars : [
		'hook',
		'count',
		'isPulled',
		'isReleasedWhenSent',
		'pipe',
		'holding',
		'isClaimed'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'instance creation' }
CwExport class >> hook: aCwHook [

	^ self new
		  hook: aCwHook;
		  yourself
]

{ #category : 'accessing' }
CwExport >> bePulled [

	isPulled := true
]

{ #category : 'accessing' }
CwExport >> beReleasedWhenSent [

	isReleasedWhenSent := true
]

{ #category : 'references' }
CwExport >> claimPipe [
	"Answer my pipe to the one who reads it, or nil if I have none, or if it was given away before."

	isClaimed ifTrue: [ ^ nil ].
	isClaimed := true.
	^ pipe
]

{ #category : 'accessing' }
CwExport >> count [

	^ count
]

{ #category : 'references' }
CwExport >> end [
	"Nobody holds me any more."

	hook release.
	holding ifNotNil: [ holding release ]
]

{ #category : 'references' }
CwExport >> endWith: aCwError [
	"The session is over. Who reads my pipe learns why the rest is missing."

	pipe ifNotNil: [ pipe lost: aCwError ].
	self end
]

{ #category : 'references' }
CwExport >> giveBack: anInteger [
	"The other side gave my number back anInteger times."

	count := count - anInteger.
	count = 0 ifTrue: [ self end ]
]

{ #category : 'initialization' }
CwExport >> holding: aCwHolding [
	"The message that made me stays in memory as long as I do."

	holding := aCwHolding.
	holding retain
]

{ #category : 'accessing' }
CwExport >> hook [

	^ hook
]

{ #category : 'accessing' }
CwExport >> hook: aCwHook [

	hook := aCwHook
]

{ #category : 'initialization' }
CwExport >> initialize [

	super initialize.
	count := 1.
	isPulled := false.
	isReleasedWhenSent := false.
	isClaimed := false
]

{ #category : 'references' }
CwExport >> inputEnded: aCwError [
	"Nothing more is written into my pipe."

	pipe ifNotNil: [ pipe inputEnded: aCwError ]
]

{ #category : 'testing' }
CwExport >> isPulled [

	^ isPulled
]

{ #category : 'testing' }
CwExport >> isReleasedWhenSent [

	^ isReleasedWhenSent
]

{ #category : 'initialization' }
CwExport >> pipe: aCwPipe [
	"The other side writes into aCwPipe, and says later who reads it."

	pipe := aCwPipe
]
