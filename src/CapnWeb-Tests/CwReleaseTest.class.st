Class {
	#name : 'CwReleaseTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwReleaseTest >> testArgumentThatIsKept [

	| counter kept |
	counter := CwTestCounter from: 1.
	self connectTo: [ :stub |
			kept := stub dup.
			nil ].
	self wait: (api value: counter).
	self assert: (self wait: (kept call: 'increment')) equals: 2.
	self deny: counter isGone.
	kept release.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testArgumentsAreReleasedAtTheEndOfTheCall [

	| counter kept |
	counter := CwTestCounter from: 1.
	self connectTo: [ :stub |
			kept := stub.
			nil ].
	self wait: (api value: counter).
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assert: kept isReleased.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testCallOnAReleasedStub [

	| stub |
	stub := self wait: (api call: 'makeCounter' with: 1).
	stub release.
	self should: [ self wait: (stub call: 'increment') ] fail: 'Error' with: 'after it has been disposed'.
	self should: [ self wait: (api call: 'incrementCounter' with: stub) ] fail: 'Error' with: 'after it has been disposed'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testEverythingIsReleasedWhenTheConnectionIsLost [

	| given taken result |
	given := CwTestCounter from: 1.
	taken := CwTestCounter from: 1.
	self connectTo: [ :stub |
			stub dup.
			given ].
	result := self wait: (api value: taken).
	self deny: given isGone.
	self deny: taken isGone.
	client closed: (CwError message: 'lost').
	self waitUntil: [ given isGone and: [ taken isGone ] ].
	self assert: given isGone.
	self assert: taken isGone.
	self should: [ self wait: (result call: 'increment') ] fail: 'Error' with: '^lost$'
]

{ #category : 'tests' }
CwReleaseTest >> testObjectHearsOfItsRelease [

	| counter stub |
	counter := CwTestCounter from: 1.
	self connectTo: [ counter ].
	stub := self wait: api value.
	self deny: counter isGone.
	stub release.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testPromiseReleasedBeforeItsResult [

	| counter resolver promise |
	counter := CwTestCounter from: 1.
	resolver := CwResolver new.
	self connectTo: [ resolver promise ].
	promise := api value.
	promise fetch.
	self waitUntil: [ serverTransport log isEmpty ].
	promise release.
	resolver resolve: counter.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self should: [ self wait: promise ] fail: 'Error' with: 'disposed'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testPromiseThatWaitsWhenTheConnectionIsLost [

	| promise |
	self connectTo: [ CwResolver new promise ].
	promise := api value.
	[
		20 milliSeconds wait.
		client closed: (CwError message: 'lost') ] fork.
	self should: [ self wait: promise ] fail: 'Error' with: '^lost$'.
	self should: [ self wait: (api call: 'square' with: 3) ] fail: 'Error' with: '^lost$'
]

{ #category : 'tests' }
CwReleaseTest >> testReleaseAfter [

	| stub |
	stub := self wait: (api call: 'makeCounter' with: 1).
	self assert: (stub releaseAfter: [ :each | self wait: (each call: 'increment') ]) equals: 2.
	self assert: stub isReleased.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testReleaseOfDups [
	"The object is needed as long as one stub is left."

	| counter stub other |
	counter := CwTestCounter from: 1.
	self connectTo: [ counter ].
	stub := self wait: api value.
	other := stub dup.
	stub release.
	self assert: (self wait: (other call: 'increment')) equals: 2.
	self deny: counter isGone.
	other release.
	self waitUntil: [ counter isGone ].
	self assert: counter isGone.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testReleaseTwice [

	| stub other |
	stub := self wait: (api call: 'makeCounter' with: 1).
	other := stub dup.
	stub
		release;
		release;
		release.
	self assert: stub isReleased.
	self deny: other isReleased.
	self assert: (self wait: (other call: 'increment')) equals: 2.
	other release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testResultWithStubsIsReleasedAsAWhole [

	| one other promise result |
	one := CwTestCounter from: 1.
	other := CwTestCounter from: 1.
	self connectTo: [
			{
				one.
				{ other } } ].
	promise := api value.
	result := self wait: promise.
	self wait: (result first call: 'increment').
	promise release.
	self waitUntil: [ one isGone and: [ other isGone ] ].
	self assert: (one isGone and: [ other isGone ]).
	self assert: result first isReleased.
	self assertNothingLeft
]

{ #category : 'tests' }
CwReleaseTest >> testToReleaseTheMainObjectEndsTheSession [

	| main |
	main := CwTestCounter from: 1.
	self connectTo: main.
	self assert: (self wait: (api call: 'increment')) equals: 2.
	api release.
	self deny: client isOpen.
	self deny: server isOpen.
	self waitUntil: [ main isGone ].
	self assert: main isGone.
	self should: [ self wait: (api call: 'increment') ] fail: 'Error' with: 'disposed'
]
