Class {
	#name : 'CwPassingTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwPassingTest >> testMainObjectThatIsAStubOfAnotherSession [
	"A program in the middle passes everything on."

	| pair near far counter |
	pair := CwMemoryTransport pair.
	near := CwSession on: pair first main: nil options: CwOptions new.
	far := CwSession on: pair second main: api options: CwOptions new.
	pair first session: near.
	pair second session: far.
	self assert: (self wait: (near remoteMain call: 'square' with: 5)) equals: 25.
	counter := self wait: (near remoteMain call: 'makeCounter' with: 1).
	self assert: (self wait: (counter call: 'increment')) equals: 2.
	self should: [ self wait: (near remoteMain call: 'throwError') ] fail: 'RangeError' with: 'test error'.
	counter release.
	self assertNothingLeft.
	near close
]

{ #category : 'tests' }
CwPassingTest >> testObjectGoesBackHome [
	"It arrives as itself, not as a stub for a stub."

	| counter |
	counter := self wait: (api call: 'makeCounter' with: 4).
	self assert: (self wait: (api call: 'incrementCounter' with: counter with: 3)) equals: 7.
	self assert: (self messages includes: '["push",["pipeline",0,["incrementCounter"],[["import",-1],3]]]').
	counter release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPassingTest >> testObjectOfTheClient [

	| counter |
	counter := CwTestCounter from: 4.
	self assert: (self wait: (api call: 'incrementCounter' with: counter with: 3)) equals: 7.
	self assert: counter value equals: 7.
	self assertNothingLeft.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone
]

{ #category : 'tests' }
CwPassingTest >> testObjectThatComesTwice [
	"Each time it gets a number of its own, and each stub is released on its own. The object hears of each release, as in the JavaScript library."

	| counter both |
	counter := CwTestCounter from: 1.
	self connectTo: [
			{
				counter.
				counter } ].
	both := self wait: api value.
	self assert: server exportCount equals: 3.
	self wait: (both first call: 'increment').
	both first release.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assert: (self wait: (both second call: 'increment')) equals: 3.
	both second release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPassingTest >> testPromisesThroughAProgramInTheMiddle [
	"A promise may come from the caller, from the program behind, or from one more session. The program in the middle gives its own reference back while the promise still waits, and this is no failure of the promise."

	| pair near middle other resolver result made |
	pair := CwMemoryTransport pair.
	near := CwSession on: pair first main: nil options: CwOptions new.
	middle := CwSession on: pair second main: api dup options: CwOptions new.
	pair first session: near.
	pair second session: middle.
	made := near remoteMain call: 'makeCounter' with: 4.
	self assert: (self wait: (near remoteMain call: 'incrementCounter' with: made with: 2)) equals: 6.
	resolver := CwResolver new.
	result := near remoteMain call: 'incrementCounter' with: resolver promise with: 2.
	result fetch.
	20 milliSeconds wait.
	resolver resolve: (CwTestCounter from: 4).
	self assert: (self wait: result) equals: 6.
	made release.
	made := api call: 'makeCounter' with: 10.
	self assert: (self wait: (near remoteMain call: 'incrementCounter' with: made with: 2)) equals: 12.
	made release.
	resolver promise release.
	self assertEmpty: (pair first log select: [ :each | each beginsWith: '["reject"' ]).
	self waitUntil: [ near exportCount = 1 and: [ near importCount = 1 ] ].
	self assert: near exportCount equals: 1.
	self assert: near importCount equals: 1.
	near close
]

{ #category : 'tests' }
CwPassingTest >> testReturnedObject [

	| counter |
	counter := self wait: (api call: 'makeCounter' with: 4).
	self assert: (self wait: (counter call: 'increment')) equals: 5.
	self assert: (self wait: (counter call: 'increment' with: 4)) equals: 9.
	self assert: (self wait: counter / 'value') equals: 9.
	counter release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPassingTest >> testStubsInsideAValue [

	| result |
	self connectTo: [ :arguments |
			{
				('double' -> [ :x | x * 2 ]).
				('list' -> {
					 arguments first dup.
					 'text' }) } asDictionary ].
	result := api value: { (CwTestCounter from: 10) }.
	self assert: (self wait: (result call: 'double' with: 21)) equals: 42.
	self assert: (self wait: (result / 'list' / 0 call: 'increment')) equals: 11.
	self assert: (self wait: result / 'list' / 1) equals: 'text'.
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwPassingTest >> testThreeParties [
	"Two servers, and an object of the one goes to the other. The client stands between them."

	| other pair otherClient otherServer counter |
	pair := CwMemoryTransport pair.
	otherClient := CwSession on: pair first main: nil options: CwOptions new.
	otherServer := CwSession on: pair second main: CwTestTarget new options: CwOptions new.
	pair first session: otherClient.
	pair second session: otherServer.
	other := otherClient remoteMain.
	counter := self wait: (api call: 'makeCounter' with: 4).
	self assert: (self wait: (other call: 'incrementCounter' with: counter with: 3)) equals: 7.
	self assert: (self wait: (other call: 'incrementCounter' with: (api call: 'makeCounter' with: 5) with: 3)) equals: 8.
	self assert: (self wait: (counter call: 'increment')) equals: 8.
	counter release.
	self waitUntil: [ otherServer importCount = 1 and: [ otherClient exportCount = 1 ] ].
	self assert: otherServer importCount equals: 1.
	self assert: otherClient exportCount equals: 1.
	otherClient close
]
