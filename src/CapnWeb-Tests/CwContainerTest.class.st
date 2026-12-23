Class {
	#name : 'CwContainerTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwContainerTest >> testBlobAsAKeyInAResult [

	self connectTo: [
			CwMap new
				at: (CwBlob bytes: #[ 1 2 ]) put: 1;
				yourself ].
	self should: [ self wait: api value ] fail: 'TypeError' with: '^Cannot serialize a Blob as a key of a Map'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testBlobInASet [

	self
		should: [ api call: 'square' with: (Set with: (CwBlob bytes: #[ 1 2 ])) ]
		fail: 'TypeError'
		with: '^Cannot serialize a Blob as an element of a Set'
]

{ #category : 'tests' }
CwContainerTest >> testBlobInASetForALocalStub [
	"The rules are those of a call that is sent, so that nothing changes when the object moves to the other side."

	| stub blob |
	stub := CwStub on: [ :x | x ].
	blob := CwBlob bytes: #[ 1 2 ].
	{
		((Set with: blob) -> 'Cannot serialize a Blob as an element of a Set').
		((CwMap new
			  at: blob put: 1;
			  yourself) -> 'Cannot serialize a Blob as a key of a Map') } do: [ :each |
			self should: [ self wait: (stub value: each key) ] fail: 'TypeError' with: each value.
			self should: [ CapnWeb serialize: each key ] fail: 'TypeError' with: each value ].
	stub release
]

{ #category : 'tests' }
CwContainerTest >> testLocalStub [
	"The same rules hold for a stub of this image."

	| stub |
	stub := CwStub on: CwTestTarget new.
	self assert: (self wait: (stub call: 'square' with: (stub call: 'square' with: 2))) equals: 16.
	self should: [ self wait: (stub call: 'throwError') ] fail: 'RangeError' with: 'test error'.
	self should: [ self wait: (stub call: 'notExposed') ] fail: 'TypeError' with: 'not a function'.
	self assert: (self wait: (stub call: 'makeCounter' with: 3) / 'value') equals: 3.
	stub release
]

{ #category : 'tests' }
CwContainerTest >> testPromiseAsAKeyOfAMap [

	| promise |
	self connectTo: [ :x | x ].
	promise := api value: 1.
	self
		should: [
				api value: (CwMap new
						 at: promise put: 1;
						 yourself) ]
		fail: 'TypeError'
		with: '^Cannot serialize a promise as a key of a Map'.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testPromiseInASet [

	| promise |
	self connectTo: [ :x | x ].
	promise := api value: 3.
	self should: [ api value: (Set with: promise) ] fail: 'TypeError' with: '^Cannot serialize a promise as an element of a Set'.
	self assertCollection: (self wait: (api value: #( 1 2 ) asSet)) elements hasSameElements: #( 1 2 ).
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testPromiseInASetForALocalStub [
	"A promise can be a value of a map, but no key and no element of a set."

	| stub promise result |
	stub := CwStub on: [ :x | x ].
	promise := stub value: 7.
	self should: [ self wait: (stub value: (Set with: promise)) ] fail: 'TypeError' with: 'promise as an element of a Set'.
	self
		should: [
				self wait: (stub value: (CwMap new
							  at: promise put: 1;
							  yourself)) ]
		fail: 'TypeError'
		with: 'promise as a key of a Map'.
	result := self wait: (stub value: (CwMap new
				            at: 'a' put: promise;
				            yourself)).
	self assert: (result at: 'a') equals: 7.
	promise release.
	stub release
]

{ #category : 'tests' }
CwContainerTest >> testPromiseInsideAnElementOfASet [

	| promise result |
	self connectTo: [ :x | x ].
	promise := api value: 16.
	result := self wait: (api value: (Set with: { promise })).
	self assert: result elements asArray equals: #( #( 16 ) ).
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testPromiseThatArrivesAsAKeyOfAMap [

	clientTransport send: '["push",["pipeline",0,["square"],[["map",[[["promise",-5],1]]]]]]'.
	self deny: server isOpen.
	self assert: server abortReason messageText equals: 'Cannot deserialize a promise as a key of a Map.'
]

{ #category : 'tests' }
CwContainerTest >> testPromiseThatArrivesInASet [
	"This side never sends it. If another one does, the session ends."

	clientTransport send: '["push",["pipeline",0,["square"],[["set",[["promise",-5]]]]]]'.
	self deny: server isOpen.
	self assert: server abortReason messageText equals: 'Cannot deserialize a promise as an element of a Set.'
]

{ #category : 'tests' }
CwContainerTest >> testPromisesAsValuesOfAMap [

	| one two result |
	self connectTo: [ :x | x ].
	one := api value: 1.
	two := api value: 2.
	result := self wait: (api value: (CwMap new
				            at: 'a' put: one;
				            at: 3 put: { two };
				            at: 'c' put: 'plain';
				            yourself)).
	self assert: (result at: 'a') equals: 1.
	self assert: (result at: 3) equals: #( 2 ).
	self assert: (result at: 'c') equals: 'plain'.
	one release.
	two release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testPromisesDeepInAValue [

	| promise result |
	self connectTo: [ :x | x ].
	promise := api value: { ('name' -> 'Ada') } asDictionary.
	result := self wait: (api value: {
				           (promise / 'name').
				           { ('deep' -> { promise }) } asDictionary }).
	self assert: result first equals: 'Ada'.
	self assert: ((result second at: 'deep') first at: 'name') equals: 'Ada'.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testStubAsAKeyInAResult [

	| result map |
	self connectTo: [
			CwMap new
				at: (CwTestCounter from: 7) put: 'counter';
				yourself ].
	result := api value.
	map := self wait: result.
	self assert: map values asArray equals: #( 'counter' ).
	self assert: (self wait: (map keys anyOne call: 'increment')) equals: 8.
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testStubInASet [

	| counter result |
	self connectTo: [ :set | CwSet withAll: (set elements collect: [ :each | self wait: (each call: 'increment') ]) ].
	counter := CwTestCounter from: 5.
	result := self wait: (api value: (Set with: counter)).
	self assert: result elements asArray equals: #( 6 ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testStubInASetForALocalStub [

	| stub |
	stub := CwStub on: [ :x | self wait: (x elements anyOne call: 'increment') ].
	self assert: (self wait: (stub value: (Set with: (CwTestCounter from: 5)))) equals: 6.
	stub release.
	stub := CwStub on: [ :x | self wait: (x keys anyOne call: 'increment') ].
	self
		assert: (self wait: (stub value: (CwMap new
						   at: (CwTestCounter from: 7) put: 1;
						   yourself)))
		equals: 8.
	stub release
]
