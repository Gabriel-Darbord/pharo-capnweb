"
I am where the chunks of a writer arrive in this image. My subclasses say what happens to them: `CwApplicationSink` gives them to the application, `CwPipe` keeps them for a reader.

Everything happens in a turn. `take:`, `finish` and `fail:` answer a `CwDeferred`, which is resolved when I am ready for more, or done.

`count` is the number of references to me. If the last one is released before I was closed, the writer is lost, and I fail. `error` is the reason why I take nothing more.

`gate` is there while a part of a chunk is missing, because it is a promise. Everything that comes after that chunk waits for `gate`, so that the order stays.
"
Class {
	#name : 'CwSink',
	#superclass : 'Object',
	#instVars : [
		'count',
		'isClosed',
		'error',
		'gate'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'writing' }
CwSink >> enter: aCwPayload then: aBlock [
	"Run aBlock, which answers a deferred, when aCwPayload is complete and everything before it is done."

	| result previous own completion |
	(gate isNil and: [ aCwPayload isComplete ]) ifTrue: [ ^ aBlock value ].
	result := CwDeferred new.
	previous := gate ifNil: [ CwDeferred resolved: self ].
	gate := own := CwDeferred new.
	completion := aCwPayload completeFor: CwTurn executor.
	previous whenSettled: [
			completion
				whenResolved: [
						result follow: aBlock value.
						self open: own ]
				whenRejected: [ :reason |
						aCwPayload release.
						self fail: reason.
						result reject: reason.
						self open: own ] ].
	^ result
]

{ #category : 'private' }
CwSink >> errorFrom: aReason [
	"JavaScript can give any value as a reason."

	^ (aReason isKindOf: Exception)
		  ifTrue: [ aReason asCapnWebError ]
		  ifFalse: [ CwError message: aReason asString ]
]

{ #category : 'writing' }
CwSink >> fail: aReason [
	"The writer gives up. aReason is an error, or any other value."

	^ self subclassResponsibility
]

{ #category : 'writing' }
CwSink >> finish [
	"No chunk follows."

	^ self subclassResponsibility
]

{ #category : 'initialization' }
CwSink >> initialize [

	super initialize.
	count := 0.
	isClosed := false
]

{ #category : 'private' }
CwSink >> open: aGate [

	gate == aGate ifTrue: [ gate := nil ].
	aGate resolve: self
]

{ #category : 'private' }
CwSink >> refusal [
	"Answer the error for who still writes, or nil."

	error ifNotNil: [ ^ error ].
	^ isClosed ifTrue: [ CwError type: 'The stream is closed.' ]
]

{ #category : 'references' }
CwSink >> release [

	count := count - 1.
	count = 0 ifFalse: [ ^ self ].
	isClosed ifFalse: [ self fail: (CwError message: 'WritableStream RPC stub was disposed without calling close()') ]
]

{ #category : 'references' }
CwSink >> retain [

	count := count + 1
]

{ #category : 'writing' }
CwSink >> take: aCwPayload [
	"Take the chunk in the arguments of a call. The payload is mine from now on."

	^ self subclassResponsibility
]
