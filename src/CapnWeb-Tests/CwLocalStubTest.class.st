"
I test the stubs for objects of this image: those of `CwStub on:`, and the promises of a `CwResolver`. They behave as those of the other side do. `counter` tells whether it was released.
"
Class {
	#name : 'CwLocalStubTest',
	#superclass : 'CwSessionTestCase',
	#instVars : [
		'counter'
	],
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwLocalStubTest >> assertGone [

	self waitUntil: [ counter isGone ].
	self assert: counter isGone
]

{ #category : 'running' }
CwLocalStubTest >> setUp [

	super setUp.
	counter := CwTestCounter from: 1
]

{ #category : 'tests' }
CwLocalStubTest >> testArgumentsOfACallThatFails [
	"Whatever goes wrong, the argument is given back."

	{
		((CwResolver new
			  reject: (CwError message: 'nope');
			  yourself) promise -> 'nope').
		((CwResolver new
			  resolve: Dictionary new;
			  yourself) promise / 'x' -> 'x').
		((CwStub on: 5) -> 'not a function').
		((CwStub on: [ :x | CwError signal: 'no luck' ]) -> 'no luck') } do: [ :each |
			counter := CwTestCounter new.
			self
				should: [ self wait: (each key valueWithArguments: { counter }) ]
				raise: CwError
				whoseDescriptionIncludes: each value
				description: each value.
			self assertGone ]
]

{ #category : 'tests' }
CwLocalStubTest >> testArgumentsThatCannotBeSent [
	"The stub was in the tables already when the other argument failed."

	self
		should: [
				api call: 'square' withArguments: {
						counter.
						Object new } ]
		raise: CwError.
	self assertGone.
	self assertNothingLeft.
	self assertEmpty: self messages
]

{ #category : 'tests' }
CwLocalStubTest >> testBlock [

	self assert: (self wait: ((CwStub on: [ :i | i + 5 ]) value: 3)) equals: 8.
	self assert: (self wait: ((CwStub on: [ :i | CwPromise do: [ i + 5 ] ]) value: 3)) equals: 8
]

{ #category : 'tests' }
CwLocalStubTest >> testCallBeforeTheRelease [
	"The call holds the object until it is done."

	| resolver result |
	resolver := CwResolver new.
	resolver resolve: counter.
	result := resolver promise call: 'increment' with: 2.
	resolver promise release.
	self assert: (self wait: result) equals: 3.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testCallsWaitForTheResult [

	| resolver calls results |
	calls := OrderedCollection new.
	resolver := CwResolver new.
	results := (1 to: 3) collect: [ :i | resolver promise value: i ].
	10 milliSeconds wait.
	self assertEmpty: calls.
	resolver resolve: [ :i | calls add: i ].
	self assert: (results collect: [ :each | self wait: each ] as: Array) equals: #( 1 2 3 ).
	self assert: calls asArray equals: #( 1 2 3 )
]

{ #category : 'tests' }
CwLocalStubTest >> testCapturesOfAMapThatFails [

	| stub broken |
	stub := CwStub on: counter.
	broken := CwResolver new
		          reject: (CwError message: 'nope');
		          yourself.
	self should: [ self wait: (broken promise map: [ :each | stub call: 'increment' ]) ] fail: 'Error' with: 'nope'.
	stub release.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testDictionary [
	"Objects, stubs and blocks may stand anywhere in the value."

	| stub |
	stub := CwStub on: {
			        ('value' -> 42).
			        ('list' -> #( 1 2 3 )).
			        ('stub' -> (CwStub on: CwTestTarget new)).
			        ('object' -> CwTestTarget new).
			        ('block' -> [ :x | x * x ]).
			        ('later' -> [ :x | CwPromise do: [ x * x ] ]) } asDictionary.
	self assert: (self wait: stub / 'value') equals: 42.
	self assert: (self wait: stub / 'list' / 1) equals: 2.
	self assert: (self wait: (stub / 'stub' call: 'square' with: 4)) equals: 16.
	self assert: (self wait: (stub / 'object' call: 'square' with: 4)) equals: 16.
	self assert: (self wait: (stub call: 'block' with: 4)) equals: 16.
	self assert: (self wait: (stub call: 'later' with: 4)) equals: 16
]

{ #category : 'tests' }
CwLocalStubTest >> testNothingAtAName [

	{
		(CwStub on: (Dictionary with: 'foo' -> 'bar')).
		(CwStub on: #( 1 2 3 )).
		(CwStub on: CwTestTarget new) } do: [ :stub |
			self assert: (self wait: stub / 'nonexistent') equals: CwUndefined default.
			self should: [ self wait: stub / 'nonexistent' / 'foo' ] fail: 'TypeError' with: 'undefined' ]
]

{ #category : 'tests' }
CwLocalStubTest >> testOnlyTheLastResultIsFetched [
	"The calls go through the promise. Neither its value nor the counter is asked for."

	| resolver made result |
	resolver := CwResolver new.
	made := resolver promise call: 'makeCounter' with: 1.
	result := made call: 'increment' with: 2.
	resolver resolve: api dup.
	self assert: (self wait: result) equals: 3.
	self assert: (self messages count: [ :each | each beginsWith: '["pull"' ]) equals: 1.
	made release.
	resolver promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwLocalStubTest >> testPrintString [
	"It says what it is, and asks nobody."

	self assert: (api printString includesSubstring: 'CwStub').
	self assert: (api / 'name') printString isString.
	self assertEmpty: self messages
]

{ #category : 'tests' }
CwLocalStubTest >> testPropertyIsReadWhenItIsNeeded [

	| stub property sent |
	stub := self wait: (api call: 'makeCounter' with: 5).
	self waitUntil: [ self messages size = 3 ].
	sent := self messages size.
	property := stub / 'value'.
	10 milliSeconds wait.
	self assert: self messages size equals: sent.
	self assert: (self wait: property) equals: 5.
	self assert: (self wait: stub / 'value') equals: 5.
	stub release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwLocalStubTest >> testPropertyKeepsItsStub [
	"An object may show a stub of its own as often as somebody asks. Each time it gives a reference that the other side can release."

	| keeper stub shown |
	keeper := CwScenarioKeeper on: counter.
	stub := CwStub on: keeper.
	self assert: (self wait: (stub / 'counter' call: 'increment' with: 1)) equals: 2.
	shown := self wait: stub / 'counter'.
	self assert: (self wait: (shown call: 'increment' with: 1)) equals: 3.
	shown release.
	self assert: (self wait: stub / 'counter' / 'value') equals: 3.
	stub release.
	self deny: counter isGone.
	keeper counter release.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testRejection [
	"Calls that wait, the promise itself and `onBroken:` get the same error. Nobody needs to look at it."

	| resolver heard |
	resolver := CwResolver new.
	resolver promise onBroken: [ :error | heard := error messageText ].
	(resolver promise call: 'unused') release.
	(resolver promise map: [ :each | each ]) release.
	resolver reject: (CwError message: 'nope').
	self should: [ self wait: (resolver promise call: 'increment') ] fail: 'Error' with: 'nope'.
	self should: [ self wait: resolver promise ] fail: 'Error' with: 'nope'.
	self waitUntil: [ heard isNotNil ].
	self assert: heard equals: 'nope'
]

{ #category : 'tests' }
CwLocalStubTest >> testReleaseBeforeTheResult [

	| resolver |
	resolver := CwResolver new.
	resolver promise release.
	resolver resolve: counter.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testReleaseOfADictionary [
	"The objects in the value are given back. A stub in it was copied, as in an argument, so the first one still needs its own release."

	| other inner stub |
	other := CwTestCounter new.
	inner := CwStub on: other.
	stub := CwStub on: {
			        ('stub' -> inner).
			        ('object' -> counter).
			        ('value' -> 42) } asDictionary.
	self deny: counter isGone.
	stub release.
	self assertGone.
	self deny: other isGone.
	inner release.
	self waitUntil: [ other isGone ].
	self assert: other isGone
]

{ #category : 'tests' }
CwLocalStubTest >> testReleaseOfAnObjectLeavesItsStubs [
	"What an object holds in its variables is its own business."

	| holder stub inner |
	inner := CwStub on: counter.
	holder := CwScenarioTarget new.
	holder hold: inner.
	inner release.
	stub := CwStub on: holder.
	stub release.
	10 milliSeconds wait.
	self deny: counter isGone.
	holder letGo.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testReleaseOfDups [

	| stub first second |
	stub := CwStub on: counter.
	first := stub dup.
	second := stub dup.
	stub release.
	first
		release;
		release.
	self assert: (self wait: (second call: 'increment')) equals: 2.
	self deny: counter isGone.
	second release.
	self assertGone
]

{ #category : 'tests' }
CwLocalStubTest >> testResultsOfEveryKind [

	| of |
	of := [ :value |
		      CwResolver new
			      resolve: value;
			      promise ].
	self assert: (self wait: ((of value: counter) call: 'increment')) equals: 2.
	self assert: (self wait: ((of value: api dup) call: 'square' with: 3)) equals: 9.
	self assert: (self wait: (of value: (Dictionary with: 'foo' -> 123)) / 'foo') equals: 123.
	self assert: ((self wait: (of value: (Dictionary with: 'foo' -> 123))) at: 'foo') equals: 123.
	self assert: (self wait: ((self wait: (of value: api dup)) call: 'square' with: 4)) equals: 16
]

{ #category : 'tests' }
CwLocalStubTest >> testStubAsAnArgumentThroughAPromise [

	| resolver |
	resolver := CwResolver new.
	resolver resolve: api dup.
	self assert: (self wait: (resolver promise call: 'incrementCounter' with: counter with: 2)) equals: 3.
	self assertGone.
	resolver promise release.
	self assertNothingLeft
]
