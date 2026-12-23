"
I am `__tests__/flow-control.test.ts` of the JavaScript library, one test for each test there.
"
Class {
	#name : 'CwFlowControllerTest',
	#superclass : 'TestCase',
	#instVars : [
		'simulator'
	],
	#category : 'CapnWeb-Tests-Streams',
	#package : 'CapnWeb-Tests',
	#tag : 'Streams'
}

{ #category : 'tests' }
CwFlowControllerTest >> assertWindowFrom: aNumber to: anotherNumber [
	"The limits are multiples of what the line holds."

	| share |
	share := simulator flow window / simulator capacity.
	self assert: (share between: aNumber and: anotherNumber) description: [ 'The share is ' , share asFloat printString ]
]

{ #category : 'running' }
CwFlowControllerTest >> setUp [

	super setUp.
	simulator := CwStreamSimulator new
]

{ #category : 'tests' }
CwFlowControllerTest >> testAnswersAtTheSameMoment [
	"A fast line answers several chunks before the clock moves."

	| flow writes |
	flow := CwFlowController clock: [ 5 ].
	writes := (1 to: 3) collect: [ :each | CwWrite result: nil size: 1000 ].
	writes do: [ :each | flow sent: each ].
	writes do: [ :each | self assert: (flow acknowledged: each) ].
	self assert: flow window >= (256 * 1024)
]

{ #category : 'tests' }
CwFlowControllerTest >> testBlocksWhenTheWindowIsFull [

	| window |
	window := simulator flow window.
	self assert: (simulator fillWindow: 64 * 1024) equals: 4.
	self assert: simulator flow bytesInFlight equals: window
]

{ #category : 'tests' }
CwFlowControllerTest >> testFailedWriteLeavesTheWindow [

	| flow window write |
	flow := simulator flow.
	window := flow window.
	write := CwWrite result: nil size: 64 * 1024.
	flow sent: write.
	self assert: flow bytesInFlight equals: 64 * 1024.
	flow failed: write.
	self assert: flow bytesInFlight equals: 0.
	self assert: flow window equals: window
]

{ #category : 'tests' }
CwFlowControllerTest >> testGoesOnAfterAnAnswer [

	#( 0 1 2 ) do: [ :each |
			simulator
				time: each;
				send: 64 * 1024 ].
	self deny: simulator isBlocked.
	simulator send: 64 * 1024.
	self assert: simulator isBlocked.
	simulator waitForNextAnswer.
	self assert: simulator flow bytesInFlight equals: 192 * 1024
]

{ #category : 'tests' }
CwFlowControllerTest >> testStartEnds [

	self assert: simulator flow isStarting.
	simulator saturateFor: simulator roundTrip * 50.
	self deny: simulator flow isStarting
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowAtMostDoublesInARoundTrip [

	| window |
	simulator
		fillWindow: 64 * 1024;
		waitForNextAnswer.
	window := simulator flow window.
	simulator
		fillWindow: 64 * 1024;
		waitForAllAnswers.
	self assert: simulator flow window <= (window * 2 + 1)
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowGrowsAtTheStart [

	simulator saturateFor: simulator roundTrip * 5.
	self assert: simulator flow window > simulator capacity
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowHasAMinimum [

	simulator
		roundTrip: 1;
		bandwidth: 1;
		saturateFor: 10000000.
	self assert: simulator flow window equals: 64 * 1024
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowSettlesAboveWhatTheLineHolds [

	simulator saturateFor: simulator roundTrip * 50.
	self assertWindowFrom: 1.2 to: 1.3.
	simulator saturateFor: simulator roundTrip * 20.
	self assertWindowFrom: 1.2 to: 1.3
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowShrinksWhenTheLineGetsSlower [

	simulator saturateFor: simulator roundTrip * 50.
	self assert: simulator flow window > simulator capacity.
	simulator bandwidth: simulator bandwidth / 4.
	simulator saturateFor: simulator roundTrip * 200.
	self assert: simulator flow window < (simulator capacity * 2)
]

{ #category : 'tests' }
CwFlowControllerTest >> testWindowStaysWhenLittleIsWritten [

	| window |
	simulator saturateFor: simulator roundTrip * 50.
	window := simulator flow window.
	50 timesRepeat: [
			simulator
				send: 1024;
				waitForNextAnswer ].
	self assert: simulator flow window equals: window
]
