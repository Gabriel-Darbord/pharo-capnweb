Class {
	#name : 'CwErrorSendingTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'tests' }
CwErrorSendingTest >> testBlockTakesAPropertyAway [

	| error |
	self
		connectTo: [
				(CwError message: 'with-secret')
					propertyAt: 'code' put: 'E_OK';
					propertyAt: 'secret' put: 'swordfish';
					signal ]
		options: (CwOptions new
				 onSendError: [ :each |
						 each properties removeKey: 'secret'.
						 each ];
				 yourself).
	error := self should: [ self wait: api value ] fail: 'Error' with: 'with-secret'.
	self assert: error properties keys asArray equals: #( 'code' )
]

{ #category : 'tests' }
CwErrorSendingTest >> testErrorIsReplaced [

	| error |
	self
		connectTo: [
				(CwError message: 'original')
					propertyAt: 'code' put: 'E_ORIGINAL';
					signal ]
		options: (CwOptions new
				 onSendError: [ :each |
						 (CwError type: 'rewritten')
							 propertyAt: 'code' put: 'E_REWRITTEN';
							 yourself ];
				 yourself).
	error := self should: [ self wait: api value ] fail: 'TypeError' with: '^rewritten$'.
	self assert: (error propertyAt: 'code') equals: 'E_REWRITTEN'
]

{ #category : 'tests' }
CwErrorSendingTest >> testErrorOfPharoIsRevealedOnDemand [

	| error |
	self connectTo: [ :x | x foo: Smalltalk ] options: (CwOptions new
			 revealErrors: true;
			 onInternalError: [ :each |  ];
			 yourself).
	error := self should: [ self wait: (api value: 3) ] fail: 'MessageNotUnderstood' with: 'foo\:'.
	self assert: (error stack includesSubstring: 'testErrorOfPharoIsRevealedOnDemand')
]

{ #category : 'tests' }
CwErrorSendingTest >> testErrorOfPharoSaysNothing [
	"Neither the name of a class nor a selector goes out."

	| error heard |
	self connectTo: [ :x | x foo: Smalltalk ] options: (CwOptions new
			 onInternalError: [ :each | heard := each messageText ];
			 yourself).
	error := self should: [ self wait: (api value: 3) ] fail: 'Error' with: '^Internal error$'.
	self assert: error stack isNil.
	self assertEmpty: error properties.
	self assert: (heard includesSubstring: 'foo:').
	self assert: serverTransport log first equals: '["reject",1,["error","Error","Internal error"]]'
]

{ #category : 'tests' }
CwErrorSendingTest >> testErrorOfTheBlockThatReplacesErrors [

	self connectTo: [ (CwError message: 'original') signal ] options: (CwOptions new
			 onSendError: [ :each | each foo ];
			 yourself).
	self should: [ self wait: api value ] fail: 'Error' with: '^original$'
]

{ #category : 'tests' }
CwErrorSendingTest >> testErrorThatCannotBeDescribed [
	"The caller gets an answer, also when the description of the error fails."

	self connectTo: [ CwSpeechlessError signal ] options: (CwOptions new
			 revealErrors: true;
			 onInternalError: [ :each |  ];
			 yourself).
	self should: [ self wait: api value ] fail: 'Error' with: '^Internal error$'
]

{ #category : 'tests' }
CwErrorSendingTest >> testNoStackByDefault [

	| error |
	self connectTo: [
			(CwError message: 'secret')
				stack: 'where it happened';
				signal ].
	error := self should: [ self wait: api value ] fail: 'Error' with: 'secret'.
	self assert: error stack isNil
]

{ #category : 'tests' }
CwErrorSendingTest >> testNotificationIsNoError [

	self connectTo: [
			Notification signal: 'by the way'.
			3 ].
	self assert: (self wait: api value) equals: 3
]

{ #category : 'tests' }
CwErrorSendingTest >> testPropertiesArrive [

	| error |
	self connectTo: [
			(CwError type: 'rich')
				propertyAt: 'code' put: 'E_RICH';
				propertyAt: 'details' put: { ('count' -> 7) } asDictionary;
				propertyAt: 'cause' put: (CwError range: 'inner');
				signal ].
	error := self should: [ self wait: api value ] fail: 'TypeError' with: '^rich$'.
	self assert: (error propertyAt: 'code') equals: 'E_RICH'.
	self assert: ((error propertyAt: 'details') at: 'count') equals: 7.
	self assert: (error propertyAt: 'cause') name equals: 'RangeError'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwErrorSendingTest >> testPropertiesOfEveryKind [
	"Values that belong to nobody arrive with an error, headers included. A property that cannot be sent is left out, and so is one that contains itself."

	| error cycle kept |
	cycle := OrderedDictionary new.
	cycle at: 'self' put: cycle.
	kept := OrderedDictionary newFromPairs: {
			        'bytes'.
			        #[ 1 2 3 ].
			        'date'.
			        (DateAndTime fromUnixTime: 1234567890).
			        'big'.
			        123456789012345678901234567890.
			        'headers'.
			        (CwHeaders new
				         at: 'X-Reason' add: 'test';
				         yourself) }.
	self connectTo: [
			| sent |
			sent := CwError message: 'heavy'.
			kept keysAndValuesDo: [ :key :value | sent propertyAt: key put: value ].
			sent
				propertyAt: 'cycle' put: cycle;
				propertyAt: 'bad' put: Object new;
				signal ].
	error := self should: [ self wait: api value ] fail: 'Error' with: '^heavy$'.
	self assertCollection: error properties keys hasSameElements: kept keys.
	kept keysAndValuesDo: [ :key :value | self assert: (error propertyAt: key) equals: value ].
	self assertNothingLeft
]

{ #category : 'tests' }
CwErrorSendingTest >> testPropertyIsLeftOutAsAWhole [
	"An error in a result may hold objects. But if one part of a property cannot be sent, the others are given back."

	| result |
	self connectTo: [
			{ ('wrapped' -> ((CwError message: 'with-mixed')
				  propertyAt: 'mixed' put: {
						  (CwTestCounter from: 1).
						  Object new };
				  propertyAt: 'code' put: 'E_MIXED';
				  yourself)) } asDictionary ].
	result := self wait: api value.
	self assert: (result at: 'wrapped') messageText equals: 'with-mixed'.
	self assert: (result at: 'wrapped') properties keys asArray equals: #( 'code' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwErrorSendingTest >> testPropertyWithAnObjectIsLeftOut [
	"Nobody could release it."

	| error |
	self connectTo: [
			(CwError message: 'with-stub')
				propertyAt: 'counter' put: (CwTestCounter from: 1);
				propertyAt: 'code' put: 'E_STUB';
				signal ].
	error := self should: [ self wait: api value ] fail: 'Error' with: 'with-stub'.
	self assert: error properties keys asArray equals: #( 'code' ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwErrorSendingTest >> testStackIfTheBlockAnswersTheError [

	| error |
	self
		connectTo: [
				(CwError message: 'open')
					stack: 'where it happened';
					signal ]
		options: (CwOptions new
				 onSendError: [ :each | each ];
				 yourself).
	error := self should: [ self wait: api value ] fail: 'Error' with: 'open'.
	self assert: error stack equals: 'where it happened'
]

{ #category : 'tests' }
CwErrorSendingTest >> testWarningIsAnErrorToo [
	"It would open a debugger in the image of the server, and keep the caller waiting."

	self connectTo: [ Warning signal: 'careful' ] options: (CwOptions new
			 onInternalError: [ :each |  ];
			 yourself).
	self should: [ self wait: api value ] fail: 'Error' with: 'Internal error'
]
