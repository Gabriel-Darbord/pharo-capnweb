Class {
	#name : 'CwPipeliningTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwPipeliningTest >> testCallsOnAPromise [

	| counter first second |
	counter := api call: 'makeCounter' with: 4.
	first := counter call: 'increment'.
	second := counter call: 'increment' with: 3.
	self assert: (self wait: second) equals: 8.
	self assert: (self wait: first) equals: 5.
	counter release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPipeliningTest >> testErrorOfAPipelinedCall [

	| promise |
	promise := api call: 'throwError'.
	self should: [ self wait: (promise call: 'increment') ] fail: 'RangeError' with: 'test error'.
	self should: [ self wait: promise / 'some' / 'property' ] fail: 'RangeError' with: 'test error'.
	self should: [ self wait: (api call: 'square' with: promise) ] fail: 'RangeError' with: 'test error'.
	self should: [ self wait: (api call: 'incrementCounter' with: { promise }) ] fail: 'RangeError' with: 'test error'.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPipeliningTest >> testEverythingGoesOutBeforeTheFirstAnswer [
	"This is the exchange that the documentation of the protocol is about."

	| counter |
	counter := api call: 'makeCounter' with: 4.
	self wait: (api call: 'square' with: (counter call: 'increment' with: 3)).
	self
		assert: (self messages first: 4)
		equals: #( '["push",["pipeline",0,["makeCounter"],[4]]]' '["push",["pipeline",1,["increment"],[3]]]'
			   '["push",["pipeline",0,["square"],[["pipeline",2]]]]' '["pull",3]' )
]

{ #category : 'tests' }
CwPipeliningTest >> testOrderOfCallsOnAPromise [
	"A call that is made once the result is there does not overtake those that waited for it."

	| log resolver promise |
	log := OrderedCollection new.
	resolver := CwResolver new.
	self connectTo: [ resolver promise ].
	promise := api value.
	1 to: 5 do: [ :each | (promise value: each) fetch ].
	resolver resolve: [ :x | log add: x ].
	6 to: 10 do: [ :each | (promise value: each) fetch ].
	self wait: (promise value: 11).
	self assert: log asArray equals: (1 to: 11) asArray.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPipeliningTest >> testOrderOfCallsOnOneStub [

	| log |
	log := OrderedCollection new.
	self connectTo: [ :x | log add: x ].
	1 to: 20 do: [ :each | (api value: each) fetch ].
	self wait: (api value: 21).
	self assert: log asArray equals: (1 to: 21) asArray
]

{ #category : 'tests' }
CwPipeliningTest >> testPromiseAsAResult [

	self connectTo: [ :x |
			CwPromise do: [
					5 milliSeconds wait.
					x + 1 ] ].
	self assert: (self wait: (api value: 1)) equals: 2.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPipeliningTest >> testPromiseAsAnArgument [

	| promise |
	promise := api call: 'square' with: 2.
	self assert: (self wait: (api call: 'square' with: promise)) equals: 16.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPipeliningTest >> testPromiseThatNobodyReleased [
	"It stays in the tables until the session ends."

	api call: 'square' with: 3.
	self assert: client importCount equals: 2.
	client close.
	self assert: client importCount equals: 0.
	self assert: server exportCount equals: 0
]

{ #category : 'tests' }
CwPipeliningTest >> testPropertiesOfAPromise [

	| user |
	self connectTo: [ { ('profile' -> { ('name' -> 'Ada') } asDictionary) } asDictionary ].
	user := api value.
	self assert: (self wait: user / 'profile' / 'name') equals: 'Ada'.
	self assert: (self wait: user / 'profile' / 'age') equals: CwUndefined default.
	self should: [ self wait: user / 'address' / 'street' ] fail: 'TypeError' with: 'undefined'.
	user release.
	self assertNothingLeft
]
