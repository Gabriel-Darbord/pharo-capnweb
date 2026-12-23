Class {
	#name : 'CwCallTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwCallTest >> testAllKindsOfNothing [

	self assert: (self wait: (api call: 'returnNull')) isNil.
	self assert: (self wait: (api call: 'returnUndefined')) equals: CwUndefined default
]

{ #category : 'tests' }
CwCallTest >> testArgumentThatCannotBeSent [
	"It is an error where the call is made, and nothing goes out."

	self should: [ api call: 'square' with: Object new ] fail: 'TypeError' with: '^Cannot serialize value\: an Object$'.
	self assertEmpty: self messages
]

{ #category : 'tests' }
CwCallTest >> testCall [

	self assert: (self wait: (api call: 'square' with: 3)) equals: 9.
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testCallAfterTheSessionEnded [

	client close.
	self should: [ self wait: (api call: 'square' with: 1) ] fail: 'Error' with: 'dispos'
]

{ #category : 'tests' }
CwCallTest >> testCallThatWaitsLetsOthersRun [
	"The call of the client's block happens in the middle of the call of the server."

	self
		assert: (self wait: (api call: 'callFunction' with: [ :x | self wait: (api call: 'square' with: x) ] with: 7))
		equals: (OrderedDictionary with: 'result' -> 49).
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testCallsRunInOrderAndOneAtATime [

	| log |
	log := OrderedCollection new.
	self connectTo: [ :number |
			log add: number.
			(10 - number) milliSeconds wait.
			log add: number.
			number ].
	self assert: (CwPromise waitAll: ((1 to: 5) collect: [ :each | api value: each ])) equals: #( 1 2 3 4 5 ).
	self assert: log asArray equals: #( 1 1 2 2 3 3 4 4 5 5 )
]

{ #category : 'tests' }
CwCallTest >> testError [

	self should: [ self wait: (api call: 'throwError') ] fail: 'RangeError' with: '^test error$'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testErrorOfABlock [

	self
		should: [ self wait: (api call: 'callFunction' with: [ :x | CwError typeError: 'not ' , x asString ] with: 7) ]
		fail: 'TypeError'
		with: '^not 7$'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testMessagesOfACall [

	self wait: (api call: 'square' with: 3).
	self assertNothingLeft.
	self assert: self messages equals: #( '["push",["pipeline",0,["square"],[3]]]' '["pull",1]' '["release",1,1]' ).
	self assert: serverTransport log asArray equals: #( '["resolve",1,9]' )
]

{ #category : 'tests' }
CwCallTest >> testMissingArgumentIsNil [

	| counter |
	counter := self wait: (api call: 'makeCounter' with: 5).
	self assert: (self wait: (counter call: 'increment')) equals: 6.
	counter release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testNothingIsPulledUnlessItIsNeeded [

	(api call: 'square' with: 3) release.
	self assertNothingLeft.
	self assert: self messages equals: #( '["push",["pipeline",0,["square"],[3]]]' '["release",1,1]' ).
	self assertEmpty: serverTransport log
]

{ #category : 'tests' }
CwCallTest >> testOnSuccessAndOnFailure [

	| done |
	done := OrderedCollection new.
	(api call: 'square' with: 3) onSuccessDo: [ :value | done add: value ].
	(api call: 'throwError')
		onSuccessDo: [ :value | done add: value ];
		onFailureDo: [ :error | done add: error messageText ].
	self waitUntil: [ done size = 2 ].
	self assertCollection: done hasSameElements: #( 9 'test error' )
]

{ #category : 'tests' }
CwCallTest >> testResultThatCannotBeSent [

	self connectTo: [ Object new ].
	self should: [ self wait: api value ] fail: 'TypeError' with: '^Cannot serialize value\: an Object$'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwCallTest >> testSessionWithoutAMainObject [

	| stub |
	self connectTo: [ :caller | caller dup ].
	stub := server remoteMain.
	self should: [ self wait: (stub call: 'anything') ] fail: 'Error' with: 'no main object'
]

{ #category : 'tests' }
CwCallTest >> testTooManyArguments [

	self
		assert: (self wait: (api
					  call: 'square'
					  with: 3
					  with: 4
					  with: 5))
		equals: 9
]

{ #category : 'tests' }
CwCallTest >> testWaitAll [

	| promises |
	promises := (1 to: 3) collect: [ :each | api call: 'square' with: each ].
	self assert: (CwPromise waitAll: promises) equals: #( 1 4 9 )
]

{ #category : 'tests' }
CwCallTest >> testWaitNoLongerThan [

	self connectTo: [ 300 milliSeconds wait ].
	self should: [ api value wait: 10 milliSeconds ] raise: CwTimeout
]

{ #category : 'tests' }
CwCallTest >> testWaitTwice [

	| promise |
	promise := api call: 'square' with: 3.
	self assert: (self wait: promise) equals: 9.
	self assert: promise isReady.
	self assert: (self wait: promise) equals: 9
]
