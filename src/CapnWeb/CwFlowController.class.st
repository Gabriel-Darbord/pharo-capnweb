"
I find out how many bytes a writer may have on their way, so that the connection is always busy and little waits in memory.

The window should be as large as what the connection carries during one round trip. I measure both with each answer. During the start the window doubles with each round trip. When it stops growing I go on more slowly: a little more than what was measured, and never much less than before.

This is the `FlowController` of the JavaScript library (`src/streams.ts` of capnweb, MIT licence, Cloudflare), with the same numbers, so that both sides behave in the same way.

`clock` is a block that answers the time in milliseconds.
"
Class {
	#name : 'CwFlowController',
	#superclass : 'CwLockStep',
	#instVars : [
		'clock',
		'window',
		'bytesInFlight',
		'isStarting',
		'delivered',
		'deliveredTime',
		'firstAckTime',
		'firstAckDelivered',
		'minRoundTrip',
		'roundsWithoutIncrease',
		'lastRoundWindow',
		'roundStart'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwFlowController class >> clock: aBlock [

	^ self new
		  clock: aBlock;
		  yourself
]

{ #category : 'writing' }
CwFlowController >> acknowledged: aCwWrite [

	| now |
	now := clock value.
	delivered := delivered + aCwWrite size.
	deliveredTime := now.
	bytesInFlight := bytesInFlight - aCwWrite size.
	minRoundTrip := (minRoundTrip ifNil: [ now - aCwWrite sentAt ]) min: now - aCwWrite sentAt.
	firstAckTime
		ifNil: [
				firstAckTime := now.
				firstAckDelivered := delivered ]
		ifNotNil: [
				window := self windowAfter: aCwWrite at: now.
				self endRoundWith: aCwWrite at: now ].
	^ bytesInFlight < window
]

{ #category : 'accessing' }
CwFlowController >> bytesInFlight [

	^ bytesInFlight
]

{ #category : 'initialization' }
CwFlowController >> clock: aBlock [

	clock := aBlock
]

{ #category : 'private' }
CwFlowController >> endRoundWith: aCwWrite at: aNumber [
	"A round trip is over when a message is answered that was sent since the last one was over. After three without much growth, the start is over."

	(isStarting and: [ aCwWrite sentAt >= roundStart ]) ifFalse: [ ^ self ].
	roundsWithoutIncrease := window > (lastRoundWindow * self steadyGrowth)
		                         ifTrue: [ 0 ]
		                         ifFalse: [ roundsWithoutIncrease + 1 ].
	roundsWithoutIncrease >= 3 ifTrue: [ isStarting := false ].
	roundStart := aNumber.
	lastRoundWindow := window
]

{ #category : 'writing' }
CwFlowController >> failed: aCwWrite [

	bytesInFlight := bytesInFlight - aCwWrite size
]

{ #category : 'initialization' }
CwFlowController >> initialize [

	super initialize.
	clock := [ Time microsecondClockValue / 1000.0 ].
	window := 256 * 1024.
	bytesInFlight := 0.
	isStarting := true.
	delivered := 0.
	roundsWithoutIncrease := 0.
	lastRoundWindow := 0.
	roundStart := 0
]

{ #category : 'testing' }
CwFlowController >> isStarting [
	"Answer whether the window still doubles."

	^ isStarting
]

{ #category : 'accessing' }
CwFlowController >> maxWindow [

	^ 1024 * 1024 * 1024
]

{ #category : 'accessing' }
CwFlowController >> minWindow [

	^ 64 * 1024
]

{ #category : 'writing' }
CwFlowController >> sent: aCwWrite [

	bytesInFlight := bytesInFlight + aCwWrite size.
	aCwWrite
		sentAt: clock value;
		delivered: delivered at: deliveredTime;
		window: window isFull: bytesInFlight >= window.
	^ aCwWrite filledWindow
]

{ #category : 'private' }
CwFlowController >> steadyGrowth [

	^ 1.25
]

{ #category : 'accessing' }
CwFlowController >> window [

	^ window
]

{ #category : 'private' }
CwFlowController >> windowAfter: aCwWrite at: aNumber [
	"Answer the new window, from what arrived since the message was sent, or since the first answer."

	| baseTime baseDelivered interval growth candidate |
	baseTime := aCwWrite deliveredTimeAtSend ifNil: [ firstAckTime ].
	baseDelivered := aCwWrite deliveredTimeAtSend ifNil: [ firstAckDelivered ] ifNotNil: [ aCwWrite deliveredAtSend ].
	growth := isStarting
		          ifTrue: [ 2 ]
		          ifFalse: [ self steadyGrowth ].
	interval := aNumber - baseTime.
	candidate := aCwWrite windowAtSend * growth.
	interval > 0 ifTrue: [ candidate := candidate min: delivered - baseDelivered / interval * minRoundTrip * growth ].
	candidate := candidate max: (aCwWrite filledWindow
			              ifTrue: [ aCwWrite windowAtSend * 0.9 ]
			              ifFalse: [ window ]).
	^ (candidate min: self maxWindow) max: self minWindow
]
