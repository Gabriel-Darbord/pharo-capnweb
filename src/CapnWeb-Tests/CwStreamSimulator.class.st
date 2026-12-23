"
I write chunks through a `CwFlowController` over a line that does not exist, with a clock of my own. I am the `StreamSimulator` of `__tests__/flow-control.test.ts` in the JavaScript library.

`bandwidth` is in bytes, and `roundTrip` in milliseconds. `inFlight` holds each `CwWrite` with the time of its answer.
"
Class {
	#name : 'CwStreamSimulator',
	#superclass : 'Object',
	#instVars : [
		'roundTrip',
		'bandwidth',
		'time',
		'isBlocked',
		'linkOccupiedUntil',
		'flow',
		'inFlight'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
CwStreamSimulator >> bandwidth [

	^ bandwidth
]

{ #category : 'accessing' }
CwStreamSimulator >> bandwidth: aNumber [

	bandwidth := aNumber
]

{ #category : 'accessing' }
CwStreamSimulator >> capacity [
	"How many bytes the line holds."

	^ roundTrip * bandwidth
]

{ #category : 'running' }
CwStreamSimulator >> fillWindow: anInteger [
	"Send chunks of that size until I am blocked, and answer how many."

	| count |
	count := 0.
	[ isBlocked ] whileFalse: [
			count := count + 1.
			self send: anInteger ].
	^ count
]

{ #category : 'accessing' }
CwStreamSimulator >> flow [

	^ flow
]

{ #category : 'initialization' }
CwStreamSimulator >> initialize [

	super initialize.
	roundTrip := 100.
	bandwidth := 10 * 1024.
	time := 0.
	isBlocked := false.
	linkOccupiedUntil := 0.
	flow := CwFlowController clock: [ time ].
	inFlight := OrderedCollection new
]

{ #category : 'testing' }
CwStreamSimulator >> isBlocked [

	^ isBlocked
]

{ #category : 'accessing' }
CwStreamSimulator >> roundTrip [

	^ roundTrip
]

{ #category : 'accessing' }
CwStreamSimulator >> roundTrip: aNumber [

	roundTrip := aNumber
]

{ #category : 'running' }
CwStreamSimulator >> saturateFor: aNumber [
	"Write as fast as I can for that many milliseconds."

	| sizes index end |
	sizes := #( 32768 4096 16000 12345 16 9999 4321 8 ).
	index := 0.
	end := time + aNumber.
	[ time < end ] whileTrue: [
			isBlocked
				ifTrue: [ self waitForNextAnswer ]
				ifFalse: [
						index := index + 1.
						self send: (sizes atWrap: index) ] ].
	self waitForAllAnswers
]

{ #category : 'running' }
CwStreamSimulator >> send: anInteger [
	"Send a chunk now, or as soon as the line is free."

	| write |
	linkOccupiedUntil := (linkOccupiedUntil max: time) + (anInteger / bandwidth) asFloat.
	write := CwWrite result: nil size: anInteger.
	isBlocked := flow sent: write.
	inFlight add: write -> (linkOccupiedUntil + roundTrip)
]

{ #category : 'accessing' }
CwStreamSimulator >> time: aNumber [

	time := aNumber
]

{ #category : 'running' }
CwStreamSimulator >> waitForAllAnswers [

	[ inFlight isEmpty ] whileFalse: [ self waitForNextAnswer ]
]

{ #category : 'running' }
CwStreamSimulator >> waitForNextAnswer [

	| next |
	inFlight ifEmpty: [ ^ self ].
	next := inFlight removeFirst.
	time := next value.
	(flow acknowledged: next key) ifTrue: [ isBlocked := false ]
]
