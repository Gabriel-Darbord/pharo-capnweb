"
I write chunks to a stream of the other side, for which `hook` stands. `flow` says how much may be on its way. If that is reached, who writes waits for `room`.

The answer to a chunk comes later, so its error is kept in `error` for the next one who asks. `last` is the deferred answer to the last chunk.

I give my hook back when the stream is closed, or broken.
"
Class {
	#name : 'CwHookWriter',
	#superclass : 'Object',
	#instVars : [
		'hook',
		'flow',
		'room',
		'last',
		'error',
		'isClosed'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwHookWriter class >> on: aCwHook [

	^ self new
		  hook: aCwHook;
		  yourself
]

{ #category : 'closing' }
CwHookWriter >> abort: aReason [

	| payload |
	payload := CwPayload copying: { aReason }.
	CwTurn do: [ self refusal ifNil: [ self sendAbort: payload ] ifNotNil: [ payload release ] ]
]

{ #category : 'closing' }
CwHookWriter >> close [

	(CwTurn do: [ self sendClose ]) ifNotNil: [ :deferred | deferred waitForStream ]
]

{ #category : 'private' }
CwHookWriter >> failWith: aCwError [

	error ifNotNil: [ ^ self ].
	error := aCwError.
	room ifNotNil: [ room reject: aCwError ].
	room := nil.
	CwTurn do: [ hook release ]
]

{ #category : 'initialization' }
CwHookWriter >> hook: aCwHook [

	hook := aCwHook.
	flow := hook newFlow
]

{ #category : 'initialization' }
CwHookWriter >> initialize [

	super initialize.
	isClosed := false
]

{ #category : 'references' }
CwHookWriter >> liveHook [

	^ hook
]

{ #category : 'private' }
CwHookWriter >> makeRoom [

	room ifNil: [ ^ self ].
	room resolve: self.
	room := nil
]

{ #category : 'private' }
CwHookWriter >> refusal [
	"Answer the error for who still writes, or nil. The hook is gone if I was sent, or if the method that got me has returned."

	error ifNotNil: [ ^ error ].
	isClosed ifTrue: [ ^ CwError type: 'The stream is closed.' ].
	^ hook isReleased ifTrue: [ CwError message: 'Attempted to use a WritableStream after it was released.' ]
]

{ #category : 'private' }
CwHookWriter >> send: aCwPayload [
	"Answer a deferred if the writer has to wait, or nil."

	| write mustWait |
	self refusal ifNotNil: [ :refusal |
			aCwPayload release.
			^ CwDeferred rejected: refusal ].
	write := hook streamPath: #( 'write' ) with: aCwPayload.
	last := write result.
	mustWait := flow sent: write.
	last whenResolved: [ (flow acknowledged: write) ifTrue: [ self makeRoom ] ] whenRejected: [ :reason |
			flow failed: write.
			flow isAnswered ifTrue: [ self failWith: reason ] ].
	mustWait ifFalse: [ ^ nil ].
	^ room ifNil: [ room := CwDeferred new ]
]

{ #category : 'private' }
CwHookWriter >> sendAbort: aCwPayload [

	| reason |
	reason := aCwPayload value first.
	error := (reason isKindOf: CwError)
		         ifTrue: [ reason ]
		         ifFalse: [ CwError message: reason asString ].
	room ifNotNil: [ room reject: error ].
	room := nil.
	(hook streamPath: #( 'abort' ) with: aCwPayload) result whenSettled: [ hook release ]
]

{ #category : 'private' }
CwHookWriter >> sendClose [
	"Answer a deferred for the end of the stream, or nil if nobody will tell."

	| write result |
	self refusal ifNotNil: [ :refusal | ^ CwDeferred rejected: refusal ].
	isClosed := true.
	write := hook streamPath: #( 'close' ) with: CwPayload empty.
	flow isAnswered ifFalse: [ ^ nil ].
	result := CwDeferred new.
	write result
		whenResolved: [
				hook release.
				result resolve: self ]
		whenRejected: [ :reason |
				self failWith: reason.
				result reject: error ].
	^ result
]

{ #category : 'closing' }
CwHookWriter >> waitForAnswers [
	"Wait until the other side has every chunk, or refused one."

	(last isNotNil and: [ flow isAnswered ]) ifTrue: [ last wait: nil ]
]

{ #category : 'writing' }
CwHookWriter >> write: anObject [

	| payload |
	payload := CwPayload copying: { anObject }.
	(CwTurn do: [ self send: payload ]) ifNotNil: [ :deferred | deferred waitForStream ]
]
