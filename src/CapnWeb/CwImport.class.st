"
I am one entry in the table of what a session uses of the other side: an object over there, or the result of a call.

`localCount` is the number of `CwImportHook`s for me. When the last one is released, I tell the other side. `remoteCount` is how many times the other side gave my number out, which is what I tell it then.

When the result of a call arrives, `resolution` is the hook for it. From then on my number is not needed any more. The other side hears so at once, and everything goes to `resolution` instead.

`settled` is there once somebody waits for the result. `callbacks` are the blocks that want to know if I break.
"
Class {
	#name : 'CwImport',
	#superclass : 'Object',
	#instVars : [
		'session',
		'id',
		'localCount',
		'remoteCount',
		'isPromise',
		'isPulled',
		'settled',
		'resolution',
		'callbacks'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'instance creation' }
CwImport class >> session: aCwSession id: anInteger [

	^ self new
		  session: aCwSession id: anInteger;
		  yourself
]

{ #category : 'accessing' }
CwImport >> bePromise [
	"I am the result of a call. It comes only if I ask for it."

	isPromise := true
]

{ #category : 'accessing' }
CwImport >> bePulled [
	"The other side sends my result on its own."

	isPulled := true
]

{ #category : 'initialization' }
CwImport >> beReleasedByPeer [
	"I am the result of a write to a stream. The other side sends it on its own, and forgets it then."

	self bePromise.
	self bePulled.
	remoteCount := 0
]

{ #category : 'calling' }
CwImport >> callPath: anArray with: aCwPayload [

	resolution ifNil: [ ^ session callImport: id path: anArray with: aCwPayload ].
	CwTurn hop.
	^ resolution callPath: anArray with: aCwPayload
]

{ #category : 'settling' }
CwImport >> failWith: aCwError [

	resolution ifNotNil: [ ^ self ].
	resolution := CwErrorHook error: aCwError.
	callbacks removeAll.
	settled ifNotNil: [ settled reject: aCwError ]
]

{ #category : 'calling' }
CwImport >> getPath: anArray [

	resolution ifNil: [ ^ session getImport: id path: anArray ].
	CwTurn hop.
	^ resolution getPath: anArray
]

{ #category : 'private' }
CwImport >> giveBack [

	session releaseImport: id count: remoteCount.
	remoteCount := 0
]

{ #category : 'accessing' }
CwImport >> idFor: aCwSession [
	"Once I have my result, my number means nothing any more."

	^ (session == aCwSession and: [ resolution isNil ]) ifTrue: [ id ]
]

{ #category : 'initialization' }
CwImport >> initialize [

	super initialize.
	localCount := 0.
	remoteCount := 1.
	isPromise := false.
	isPulled := false.
	callbacks := OrderedCollection new
]

{ #category : 'settling' }
CwImport >> inputEnded: aCwError [
	"My result cannot come any more. I can still be passed on, and be called."

	(settled isNotNil and: [ resolution isNil ]) ifTrue: [ settled reject: aCwError ]
]

{ #category : 'calling' }
CwImport >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	resolution ifNil: [
			^ session
				  mapImport: id
				  path: anArray
				  captures: aCwPayload
				  instructions: anotherArray ].
	CwTurn hop.
	^ resolution mapPath: anArray captures: aCwPayload instructions: anotherArray
]

{ #category : 'streams' }
CwImport >> newFlow [

	^ resolution ifNil: [ session newFlow ] ifNotNil: [ resolution newFlow ]
]

{ #category : 'calling' }
CwImport >> pull [

	resolution ifNotNil: [ ^ resolution pull ].
	isPromise ifFalse: [ ^ CwDeferred rejected: (CwError message: 'Can''t pull this hook because it''s not a promise hook.') ].
	settled ifNotNil: [ ^ settled ].
	session inputEnd ifNotNil: [ :error | ^ settled := CwDeferred rejected: error ].
	settled := CwDeferred new.
	isPulled ifFalse: [ session pullImport: id ].
	^ settled
]

{ #category : 'references' }
CwImport >> release [

	localCount := localCount - 1.
	localCount = 0 ifFalse: [ ^ self ].
	resolution ifNotNil: [ ^ resolution release ].
	session forgetCallbacks: callbacks.
	self failWith: (CwError message: 'RPC was canceled because the RpcPromise was disposed.').
	self giveBack
]

{ #category : 'references' }
CwImport >> remoteCountAdded [
	"The other side gave my number out once more."

	remoteCount := remoteCount + 1
]

{ #category : 'settling' }
CwImport >> resolveWith: aCwHook [
	"The result has arrived. Blocks that wait for something to break now wait for the result, at the same place in the line."

	| waiting |
	resolution ifNotNil: [ ^ aCwHook release ].
	resolution := aCwHook.
	self giveBack.
	waiting := callbacks.
	callbacks := OrderedCollection new.
	session moveCallbacks: waiting to: aCwHook.
	settled ifNotNil: [ settled follow: aCwHook pull ]
]

{ #category : 'references' }
CwImport >> retain [

	localCount := localCount + 1
]

{ #category : 'accessing' }
CwImport >> session [

	^ session
]

{ #category : 'accessing' }
CwImport >> session: aCwSession id: anInteger [

	session := aCwSession.
	id := anInteger
]

{ #category : 'streams' }
CwImport >> streamPath: anArray with: aCwPayload [

	resolution ifNil: [ ^ session streamImport: id path: anArray with: aCwPayload ].
	CwTurn hop.
	^ resolution streamPath: anArray with: aCwPayload
]

{ #category : 'references' }
CwImport >> whenBroken: aCwBrokenCallback [

	resolution ifNotNil: [
			CwTurn hop.
			^ resolution whenBroken: aCwBrokenCallback ].
	callbacks add: aCwBrokenCallback.
	session addCallback: aCwBrokenCallback
]
