Class {
	#name : 'CwBrokenTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'helpers' }
CwBrokenTest >> lose [

	client closed: (CwError message: 'lost')
]

{ #category : 'helpers' }
CwBrokenTest >> settle [
	"The blocks run in processes of their own. Give them time."

	20 milliSeconds wait
]

{ #category : 'tests' }
CwBrokenTest >> testArgumentThatOutlivesTheCall [

	| log kept |
	log := OrderedCollection new.
	self connectTo: [ :stub :name :keep |
			stub onBroken: [ log add: name ].
			keep ifTrue: [ kept := stub dup ].
			nil ].
	self wait: (api value: (CwTestCounter from: 0) value: 'kept' value: true).
	self wait: (api value: (CwTestCounter from: 0) value: 'dropped' value: false).
	self deny: kept isReleased.
	server closed: (CwError message: 'lost').
	self settle.
	self assert: log asArray equals: #( 'kept' )
]

{ #category : 'tests' }
CwBrokenTest >> testBlockGivenAfterTheEnd [
	"It runs at once."

	| heard counter |
	counter := self wait: (api call: 'makeCounter' with: 0).
	self lose.
	counter onBroken: [ :error | heard := error messageText ].
	self waitUntil: [ heard isNotNil ].
	self assert: heard equals: 'lost'
]

{ #category : 'tests' }
CwBrokenTest >> testDupKeepsTheBlock [

	| log counter other |
	log := OrderedCollection new.
	counter := self wait: (api call: 'makeCounter' with: 0).
	counter onBroken: [ log add: 'counter' ].
	other := counter dup.
	counter release.
	self deny: other isReleased.
	self lose.
	self settle.
	self assert: log asArray equals: #( 'counter' )
]

{ #category : 'tests' }
CwBrokenTest >> testNothingAfterTheRelease [

	| log counter promise |
	log := OrderedCollection new.
	api onBroken: [ log add: 'main' ].
	counter := self wait: (api call: 'makeCounter' with: 0).
	counter onBroken: [ log add: 'counter' ].
	counter release.
	promise := api call: 'makeCounter' with: 0.
	promise onBroken: [ log add: 'promise' ].
	self wait: promise.
	promise release.
	self lose.
	self settle.
	self assert: log asArray equals: #( 'main' )
]

{ #category : 'tests' }
CwBrokenTest >> testOrderWhenTheConnectionIsLost [

	| log counter counterPromise other failing waiting |
	self connectTo: [ :what |
			what
				caseOf: {
						([ 'counter' ] -> [ CwTestCounter from: 0 ]).
						([ 'never' ] -> [ CwResolver new promise ]) }
				otherwise: [ CwError signal: 'test error' ] ].
	log := OrderedCollection new.
	api onBroken: [ :error | log add: 'main' -> error messageText ].
	counterPromise := api value: 'counter'.
	counterPromise onBroken: [ :error | log add: 'promise' -> error messageText ].
	other := self wait: (api value: 'counter').
	other onBroken: [ :error | log add: 'other' -> error messageText ].
	counter := self wait: counterPromise.
	counter onBroken: [ :error | log add: 'counter' -> error messageText ].
	waiting := api value: 'never'.
	waiting onBroken: [ :error | log add: 'never' -> error messageText ].
	failing := api value: 'error'.
	failing onBroken: [ :error | log add: 'error' -> error messageText ].
	self should: [ self wait: failing ] fail: 'Error' with: 'test error'.
	failing onBroken: [ :error | log add: 'error again' -> error messageText ].
	self waitUntil: [ log size = 2 ].
	self lose.
	self waitUntil: [ log size = 7 ].
	self assert: log asArray equals: {
			('error' -> 'test error').
			('error again' -> 'test error').
			('main' -> 'lost').
			('promise' -> 'lost').
			('other' -> 'lost').
			('counter' -> 'lost').
			('never' -> 'lost') }
]

{ #category : 'tests' }
CwBrokenTest >> testReasonOfAnAbort [
	"The other side says why it ends the session, and this is what everybody hears."

	| log |
	log := OrderedCollection new.
	api onBroken: [ :error | log add: error ].
	server abort: (CwError type: 'enough').
	self waitUntil: [ log isNotEmpty ].
	self assert: log size equals: 1.
	self assert: log first name equals: 'TypeError'.
	self assert: log first messageText equals: 'enough'
]

{ #category : 'tests' }
CwBrokenTest >> testReleaseByAnEarlierBlock [
	"The connection is lost already, so the second block still hears of it."

	| log counter |
	log := OrderedCollection new.
	counter := self wait: (api call: 'makeCounter' with: 0).
	api onBroken: [ counter release ].
	counter onBroken: [ log add: 'counter' ].
	self lose.
	self settle.
	self assert: log asArray equals: #( 'counter' )
]

{ #category : 'tests' }
CwBrokenTest >> testTransportThatFailsAtTheEnd [
	"The session still forgets everything, and who waits learns the reason."

	| counter waiting |
	counter := CwTestCounter from: 1.
	self connectTo: [ :x | CwResolver new promise ].
	waiting := api value: counter.
	waiting fetch.
	self waitUntil: [ server importCount = 2 ].
	clientTransport whenAborted: [ self error: 'The transport is broken' ].
	client abort: (CwError message: 'enough').
	self should: [ self wait: waiting ] fail: 'Error' with: 'enough'.
	self assert: client importCount equals: 0.
	self assert: client exportCount equals: 0.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone
]
