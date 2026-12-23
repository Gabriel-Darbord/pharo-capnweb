Class {
	#name : 'CwMapTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwMapTest >> testArray [

	| outer counters fibonacci promise |
	outer := CwStub on: CwTestCounter new.
	fibonacci := api call: 'generateFibonacci' with: 6.
	promise := fibonacci map: [ :i |
			           | counter |
			           counter := api call: 'makeCounter' with: i.
			           outer call: 'increment'.
			           {
				           ('counter' -> counter).
				           ('val' -> (counter call: 'increment' with: 3)) } asDictionary ].
	counters := self wait: promise.
	self assert: (counters collect: [ :each | each at: 'val' ]) equals: #( 3 4 4 5 6 8 ).
	self assert: (counters collect: [ :each | self wait: (each at: 'counter') / 'value' ]) equals: #( 3 4 4 5 6 8 ).
	self assert: (self wait: outer / 'value') equals: 6.
	fibonacci release.
	promise release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testBlockCannotWait [

	| numbers leaked |
	numbers := api call: 'generateFibonacci' with: 4.
	self should: [ numbers map: [ :i | i wait ] ] fail: 'Error' with: 'abstract placeholder'.
	self should: [ numbers map: [ :i | (api call: 'square' with: i) wait ] ] fail: 'Error' with: 'abstract placeholder'.
	self should: [ numbers map: [ :i | i ifTrue: [ 1 ] ] ] raise: NonBooleanReceiver.
	self assert: (self wait: (numbers map: [ :i | leaked := i ])) equals: #( 0 1 1 2 ).
	self should: [ self wait: (leaked call: 'foo') ] fail: 'Error' with: 'abstract placeholder'.
	self should: [ self wait: (api call: 'square' with: leaked) ] fail: 'Error' with: 'abstract placeholder'.
	self assert: CwCurrentRecorder value isNil.
	numbers release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testCapturedPromise [

	| counter numbers |
	counter := api call: 'makeCounter' with: 10.
	numbers := api call: 'generateFibonacci' with: 4.
	self
		assert: (self wait: (numbers map: [ :i |
						  {
							  (counter call: 'increment' with: 1).
							  (counter / 'value') } ])) last last
		equals: 14.
	counter release.
	numbers release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testErrors [

	| numbers |
	numbers := api call: 'generateFibonacci' with: 4.
	self should: [ self wait: (numbers map: [ :i | api call: 'throwError' ]) ] fail: 'RangeError' with: 'test error'.
	self should: [ self wait: (numbers / 0 / 'some' / 'thing' map: [ :i | i ]) ] fail: 'TypeError' with: 'undefined'.
	self should: [ self wait: (numbers map: [ :i | i call: 'foo' ]) ] fail: 'TypeError' with: 'not a function'.
	self should: [ numbers map: [ :i | api call: 'square' with: 1 -> 2 ] ] fail: 'TypeError' with: 'Association'.
	numbers release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testLocalValue [
	"No session is needed."

	| seen |
	seen := OrderedCollection new.
	self
		assert: (self wait: ((CwStub on: #( 1 2 3 )) map: [ :each |
						  [ :x |
							  seen add: x.
							  x * 2 ] ])) size
		equals: 3.
	self
		assert: (self wait: ((CwStub on: #( 1 2 3 )) map: [ :each |
						  (CwStub on: [ :x |
								   seen add: x.
								   x * 2 ]) value: each ]))
		equals: #( 2 4 6 ).
	self assert: seen asArray equals: #( 1 2 3 )
]

{ #category : 'tests' }
CwMapTest >> testMapOnARemoteObject [
	"An object is one element."

	self assert: (self wait: (api map: [ :each | each call: 'square' with: 3 ])) equals: 9.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testMessages [
	"One round trip, and the same instructions as the JavaScript library writes."

	| numbers |
	numbers := api call: 'generateFibonacci' with: 3.
	self assert: (self wait: (numbers map: [ :i | api call: 'square' with: i ])) equals: #( 0 1 1 ).
	self
		assert: (self messages first: 3)
		equals:
			#( '["push",["pipeline",0,["generateFibonacci"],[3]]]' '["push",["remap",1,[],[["import",0]],[["pipeline",-1,["square"],[["pipeline",0]]],["pipeline",1]]]]'
			   '["pull",2]' )
]

{ #category : 'tests' }
CwMapTest >> testNested [

	| fibonacci promise |
	fibonacci := api call: 'generateFibonacci' with: 5.
	promise := fibonacci map: [ :i | (api call: 'generateFibonacci' with: i) map: [ :j | api call: 'generateFibonacci' with: j ] ].
	self assert: (self wait: promise) equals: #( #(  ) #( #(  ) ) #( #(  ) ) #( #(  ) #( 0 ) ) #( #(  ) #( 0 ) #( 0 ) ) ).
	fibonacci release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwMapTest >> testNullAndUndefined [

	| counter |
	counter := CwStub on: CwTestCounter new.
	self assert: (self wait: ((api call: 'returnNull') map: [ counter call: 'increment' with: 123 ])) isNil.
	self
		assert: (self wait: ((api call: 'returnUndefined') map: [ counter call: 'increment' with: 456 ]))
		equals: CwUndefined default.
	self assert: (self wait: ((api call: 'returnNumber' with: 2) map: [ :i | counter call: 'increment' with: i ])) equals: 2.
	self assert: (self wait: ((api call: 'returnNumber' with: 4) map: [ :i | counter call: 'increment' with: i ])) equals: 6
]

{ #category : 'tests' }
CwMapTest >> testObjectWrittenInTheBlock [

	| counter |
	counter := CwTestCounter new.
	self
		assert: (self wait: ((api call: 'generateFibonacci' with: 4) map: [ :i | api call: 'incrementCounter' with: counter with: i ]))
		equals: #( 0 1 2 4 ).
	self waitUntil: [ counter isGone ].
	self assert: counter isGone
]

{ #category : 'tests' }
CwMapTest >> testPropertyOfAPromise [

	| user |
	self connectTo: [ { ('names' -> #( 'Ada' 'Alan' )) } asDictionary ].
	user := api value.
	self
		assert: (self wait: (user / 'names' map: [ :name |
						  {
							  name.
							  1 } ]))
		equals: #( #( 'Ada' 1 ) #( 'Alan' 1 ) ).
	self assert: (self wait: (user map: [ :each | each / 'names' / 1 ])) equals: 'Alan'
]

{ #category : 'tests' }
CwMapTest >> testStubPassedByTheBlockIsReleased [

	| item sink entry |
	item := CwTestCounter new.
	self connectTo: [ { ('item' -> item) } asDictionary ].
	sink := CwStub on: [ :each | 'taken' ].
	entry := api value.
	self assert: (self wait: (entry map: [ :x | sink value: x / 'item' ])) equals: 'taken'.
	entry release.
	self waitUntil: [ item isGone ].
	self assert: item isGone.
	self assertNothingLeft
]
