"
I am a result that may not have arrived yet.

	promise := api call: 'square' with: 7.
	promise wait. ""49""

`wait` answers the result, or signals the error of the other side as a `CwError`. `onSuccessDo:` and `onFailureDo:` take blocks instead.

There is no need to wait before the next call. Everything that can be called on a stub can be called on me, and I can be an argument:

	user := api call: 'getUser' with: 42.
	friends := api call: 'friendsOf' with: user / 'id'.
	(friends / 0 / 'name') wait

These calls go out together, and take one round trip.

My result belongs to me. If there are stubs in it, `release` releases them all.

`path` is what is left to read from my hook. `result` is the `CwDeferred` of my result, once somebody asked for it, and `ownHook` the hook that was made for it.
"
Class {
	#name : 'CwPromise',
	#superclass : 'CwStub',
	#instVars : [
		'path',
		'result',
		'ownHook'
	],
	#category : 'CapnWeb-Stubs',
	#package : 'CapnWeb',
	#tag : 'Stubs'
}

{ #category : 'instance creation' }
CwPromise class >> do: aBlock [
	"Run aBlock in a process of its own, and answer a promise for its value. It is a call on this side:

		(CwPromise do: [ 1 second wait. 42 ]) wait

	An exposed method that takes long can answer me, and the other calls of its session go on. No time limit ends aBlock, and it runs to its end even if the session is over. Its value counts as what the method answers itself."

	^ CwTurn do: [
			  | deferred owner |
			  deferred := CwDeferred new.
			  owner := CwTurn executor.
			  CwExecutor unlimited
				  perform: [ (CwCopier new copyAnswer: aBlock value arguments: CwPayload empty) countFor: owner ]
				  then: [ :payload | deferred resolve: (CwValueHook payload: payload) ]
				  failing: [ :error | deferred resolve: (CwErrorHook error: error countedFor: owner) ].
			  self hook: (CwPromiseHook on: deferred) ]
]

{ #category : 'instance creation' }
CwPromise class >> hook: aCwHook [

	^ self hook: aCwHook path: #(  )
]

{ #category : 'instance creation' }
CwPromise class >> hook: aCwHook path: anArray [

	^ self new
		  hook: aCwHook;
		  path: anArray;
		  yourself
]

{ #category : 'waiting' }
CwPromise class >> waitAll: aCollection [
	"Wait for all promises at once, and answer their results in the same order. The first error is signalled."

	aCollection do: [ :each | each fetch ].
	^ aCollection collect: [ :each | each wait ]
]

{ #category : 'visiting' }
CwPromise >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitPromise: self
]

{ #category : 'references' }
CwPromise >> dup [
	"Answer another promise for the same result, to be released on its own."

	^ CwTurn do: [ self class hook: (path ifEmpty: [ self liveHook dup ] ifNotEmpty: [ self liveHook getPath: path ]) ]
]

{ #category : 'waiting' }
CwPromise >> fetch [
	"Tell the other side that I need the result, without waiting for it. In a batch, everything that nobody asked for when the request goes out is lost."

	CwTurn do: [ self result ]
]

{ #category : 'testing' }
CwPromise >> isPromise [

	^ true
]

{ #category : 'testing' }
CwPromise >> isReady [
	"Answer whether the result was asked for, and is there. An error is a result too."

	^ result isNotNil and: [ result isSettled ]
]

{ #category : 'waiting' }
CwPromise >> onFailureDo: aBlock [
	"Run aBlock with the error if the call fails, in a process of its own."

	self whenResolved: [ :value |  ] whenRejected: aBlock
]

{ #category : 'waiting' }
CwPromise >> onSuccessDo: aBlock [
	"Run aBlock with the result when it is there, in a process of its own."

	self whenResolved: aBlock whenRejected: [ :error |  ]
]

{ #category : 'accessing' }
CwPromise >> path [

	^ path
]

{ #category : 'accessing' }
CwPromise >> path: anArray [

	path := anArray
]

{ #category : 'references' }
CwPromise >> release [
	"Give the result back, with every stub in it. If it is not there yet, it will not come any more."

	CwTurn do: [
			ownHook ifNotNil: [ ownHook release ].
			path ifEmpty: [ hook release ] ]
]

{ #category : 'private' }
CwPromise >> releaseIfPlain: aCwPayload [
	"A value without references needs no release, so nobody has to think of it."

	(ownHook isNil or: [ aCwPayload hasReferences ]) ifFalse: [ ownHook release ]
]

{ #category : 'accessing' }
CwPromise >> result [
	"Answer the deferred payload of my value, with nothing missing in it. Asking for it the first time tells the other side to send it. For the library itself."

	result ifNotNil: [ ^ result ].
	result := CwDeferred new.
	self sourceHook pull
		whenResolved: [ :payload |
				| complete |
				complete := payload complete.
				complete whenResolved: [ payload letGo ] whenRejected: [ :error |  ].
				result follow: complete.
				self releaseIfPlain: payload ]
		whenRejected: [ :error | result reject: error ].
	^ result
]

{ #category : 'private' }
CwPromise >> sourceHook [
	"The hook of my own value. A property needs one for itself."

	path ifEmpty: [ ^ self liveHook ].
	^ ownHook := self liveHook getPath: path
]

{ #category : 'waiting' }
CwPromise >> wait [
	"Wait for the result, and answer it. If the call failed, signal its error."

	^ self wait: nil
]

{ #category : 'waiting' }
CwPromise >> wait: aDuration [
	"Wait for the result, but no longer than aDuration. The call goes on in any case, and I can be asked again."

	| deferred |
	deferred := CwTurn do: [ self result ].
	hook flush.
	(deferred wait: aDuration) ifFalse: [ CwTimeout signalFor: aDuration ].
	^ deferred isResolved
		  ifTrue: [ deferred value value ]
		  ifFalse: [ deferred value copy signal ]
]

{ #category : 'private' }
CwPromise >> whenResolved: aBlock whenRejected: anotherBlock [

	CwTurn do: [
			self result
				whenResolved: [ :payload | CwTurn executor run: [ aBlock cull: payload value ] ]
				whenRejected: [ :error | CwTurn executor run: [ anotherBlock cull: error ] ] ]
]
