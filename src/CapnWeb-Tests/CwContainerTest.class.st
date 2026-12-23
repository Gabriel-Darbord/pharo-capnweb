Class {
	#name : 'CwContainerTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'private' }
CwContainerTest >> addPartsOf: anObject to: aSet [
	"Add every object that somebody could change through anObject. An empty object and the bytes of a blob never change."

	(anObject isNil or: [ anObject isSymbol or: [ anObject isNumber or: [ anObject isKindOf: Boolean ] ] ]) ifTrue: [ ^ self ].
	(anObject isCharacter or: [ (anObject isKindOf: DateAndTime) or: [ anObject class instSize + anObject basicSize = 0 ] ]) ifTrue: [
		^ self ].
	(aSet includes: anObject) ifTrue: [ ^ self ].
	aSet add: anObject.
	(anObject isKindOf: CwBlob) ifTrue: [ ^ self addPartsOf: anObject type to: aSet ].
	1 to: anObject class instSize do: [ :index | self addPartsOf: (anObject instVarAt: index) to: aSet ].
	anObject class isBits ifFalse: [ 1 to: anObject basicSize do: [ :index | self addPartsOf: (anObject basicAt: index) to: aSet ] ]
]

{ #category : 'private' }
CwContainerTest >> partsOf: anObject [

	| parts |
	parts := IdentitySet new.
	self addPartsOf: anObject to: parts.
	^ parts
]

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
CwContainerTest >> testCopySharesNothing [
	"Neither side can change what the other one has."

	self valueOfEveryKind keysAndValuesDo: [ :kind :value |
			| copy |
			copy := (CwPayload copying: value) value.
			self assert: ((self partsOf: value) intersection: (self partsOf: copy)) isEmpty description: [ 'Both share a part of ' , kind ] ]
]

{ #category : 'tests' }
CwContainerTest >> testElementsOfAMapShareNothing [
	"One instruction makes the arguments of a call for each element, and a method may change what it gets."

	| kinds seen |
	kinds := self valueOfEveryKind.
	kinds at: 'bytes' put: (kinds at: 'bytes') allButLast.
	kinds keysAndValuesDo: [ :kind :value |
			seen := OrderedCollection new.
			self connectTo: [ :argument |
					argument ifNil: [ #( 1 2 ) ] ifNotNil: [
							seen add: argument.
							0 ] ].
			self wait: ((api value: nil) map: [ :each | api value: { ('key' -> value) } asDictionary ]).
			self assert: seen size equals: 2.
			self
				assert: ((self partsOf: seen first) intersection: (self partsOf: seen second)) isEmpty
				description: [ 'Both share a part of ' , kind ] ]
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
CwContainerTest >> testResultWithARequestKeepsItsSettings [
	"A call takes the result of another one, and changes a setting deep inside."

	| first second |
	self connectTo: [ :request |
			request
				ifNil: [
						(CwRequest url: 'https://example.com/')
							optionAt: 'cf' put: { ('tags' -> { 'original' }) } asDictionary;
							yourself ]
				ifNotNil: [
						((request options at: 'cf') at: 'tags') at: 1 put: 'changed'.
						request ] ].
	first := api value: nil.
	second := api value: first.
	self assert: (((self wait: second) options at: 'cf') at: 'tags') first equals: 'changed'.
	self assert: (((self wait: first) options at: 'cf') at: 'tags') first equals: 'original'.
	first release.
	second release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwContainerTest >> testSettingThatIsNoJson [
	"It is an error where the call is made, and nothing goes out."

	| count circle |
	count := self messages size.
	circle := Array new: 1.
	circle at: 1 put: circle.
	{
		(DateAndTime now -> 'Cannot serialize value').
		([ :x | x ] -> 'Cannot serialize value').
		(Float nan -> 'Cannot serialize value').
		(circle -> 'maximum allowed depth') } do: [ :each |
			self
				should: [
						api call: 'echo' with: ((CwRequest url: 'https://example.com/')
								 optionAt: 'cf' put: { each key };
								 yourself) ]
				fail: (each value first = $C
						 ifTrue: [ 'TypeError' ]
						 ifFalse: [ 'Error' ])
				with: each value ].
	self assert: self messages size equals: count.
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

{ #category : 'private' }
CwContainerTest >> valueOfEveryKind [
	"All that can be sent, without references."

	^ {
		  ('strings' -> {
			   'text' copy.
			   ('w' , (String with: (Character value: 8364))).
			   #symbol }).
		  ('plain' -> {
			   nil.
			   true.
			   1.
			   2.5.
			   DateAndTime now.
			   CwUndefined default.
			   (1 bitShift: 80) }).
		  ('bytes' -> {
			   #[ 1 2 3 ] copy.
			   (CwTypedArray type: 'Int8Array' copy bytes: #[ 1 2 ] copy).
			   (CwBlob type: 'text/plain' copy bytes: #[ 4 5 ]) }).
		  ('map' -> (CwMap new
			    at: 'key' copy put: { 'value' copy };
			    yourself)).
		  ('set' -> (CwSet withAll: { 'element' copy })).
		  ('url' -> (CwUrl text: 'https://example.com/' copy)).
		  ('regexp' -> (CwRegExp source: 'a+' copy flags: 'g' copy)).
		  ('error' -> ((CwError name: 'Custom' copy message: 'message' copy)
			    stack: 'stack' copy;
			    propertyAt: 'list' copy put: { 'property' copy };
			    yourself)).
		  ('headers' -> (CwHeaders withPairs: { {
				    'x-one' copy.
				    'one' copy } })).
		  ('request' -> ((CwRequest url: 'https://example.com/' copy)
			    method: 'POST' copy;
			    headerAt: 'x-two' copy put: 'two' copy;
			    body: 'body' copy;
			    optionAt: 'cf' copy put: { ('tags' copy -> { 'tag' copy }) } asDictionary;
			    yourself)).
		  ('response' -> (CwResponse new
			    statusText: 'Fine' copy;
			    headerAt: 'x-three' copy put: 'three' copy;
			    body: #[ 6 7 ] copy;
			    yourself)) } asOrderedDictionary
]
