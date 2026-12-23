"
I give the chunks to blocks of the application. One block runs at a time, and the next one starts when it is done, even if it waits for a promise in between. `operations` are the `CwSinkOperation`s that wait for that.

After the first error nothing is written any more. Exactly one of `closeBlock` and `abortBlock` runs, once.
"
Class {
	#name : 'CwApplicationSink',
	#superclass : 'CwSink',
	#instVars : [
		'writeBlock',
		'closeBlock',
		'abortBlock',
		'operations',
		'isBusy'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwApplicationSink class >> write: aBlock close: anotherBlock abort: lastBlock [

	^ self new
		  write: aBlock close: anotherBlock abort: lastBlock;
		  yourself
]

{ #category : 'private' }
CwApplicationSink >> add: aCwSinkOperation [

	operations add: aCwSinkOperation.
	self startNext.
	^ aCwSinkOperation result
]

{ #category : 'writing' }
CwApplicationSink >> fail: aReason [
	"The block that runs now goes on to its end. The chunks that wait are lost. If the block for the end has started, it is too late for the other one."

	error ifNotNil: [ ^ CwDeferred resolved: self ].
	error := self errorFrom: aReason.
	(isClosed and: [ operations isEmpty ]) ifTrue: [ ^ CwDeferred resolved: self ].
	isClosed := true.
	operations do: [ :each | each failWith: error ].
	operations removeAll.
	^ self add: (CwSinkOperation block: [ :arguments | abortBlock cull: arguments ] payload: (CwPayload new
				    value: aReason;
				    yourself))
]

{ #category : 'running' }
CwApplicationSink >> failed: aCwSinkOperation with: aCwError [
	"A chunk that is not written spoils the whole. So the application hears that the stream ended before its time."

	aCwSinkOperation failWith: aCwError.
	isBusy := false.
	self fail: aCwError.
	self startNext
]

{ #category : 'writing' }
CwApplicationSink >> finish [

	self refusal ifNotNil: [ :refusal | ^ CwDeferred rejected: refusal ].
	isClosed := true.
	^ self add: (CwSinkOperation block: [ :arguments | closeBlock value ] payload: CwPayload empty)
]

{ #category : 'initialization' }
CwApplicationSink >> initialize [

	super initialize.
	operations := OrderedCollection new.
	isBusy := false
]

{ #category : 'private' }
CwApplicationSink >> startNext [

	| next |
	(isBusy or: [ operations isEmpty ]) ifTrue: [ ^ self ].
	isBusy := true.
	next := operations removeFirst.
	error ifNil: [ next startFor: self ] ifNotNil: [ next startLastFor: self ]
]

{ #category : 'running' }
CwApplicationSink >> succeeded: aCwSinkOperation [

	aCwSinkOperation succeed.
	isBusy := false.
	self startNext
]

{ #category : 'writing' }
CwApplicationSink >> take: aCwPayload [

	self refusal ifNotNil: [ :refusal |
			aCwPayload release.
			^ CwDeferred rejected: refusal ].
	^ self add: (CwSinkOperation block: [ :arguments | writeBlock value: arguments first ] payload: aCwPayload)
]

{ #category : 'initialization' }
CwApplicationSink >> write: aBlock close: anotherBlock abort: lastBlock [

	writeBlock := aBlock.
	closeBlock := anotherBlock.
	abortBlock := lastBlock
]
