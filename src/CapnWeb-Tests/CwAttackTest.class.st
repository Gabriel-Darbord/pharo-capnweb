Class {
	#name : 'CwAttackTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Hostile',
	#package : 'CapnWeb-Tests',
	#tag : 'Hostile'
}

{ #category : 'running' }
CwAttackTest >> attackWith: aCollectionOfTexts [
	"Take the place of the client, and answer what the server sends back."

	| peer |
	self connectTo: CwVault new options: self options.
	peer := CwSilentPeer new.
	clientTransport session: peer.
	aCollectionOfTexts do: [ :each | clientTransport send: each ].
	^ peer
]

{ #category : 'running' }
CwAttackTest >> options [

	^ CwOptions new
		  limits: (CwLimits new
				   maxReferences: 200;
				   maxWaitingCalls: 100;
				   maxSteps: 20000;
				   callTimeout: 200 milliSeconds;
				   yourself);
		  onInternalError: [ :error |  ];
		  yourself
]

{ #category : 'running' }
CwAttackTest >> setUp [

	super setUp.
	self connectTo: CwVault new options: self options
]

{ #category : 'tests' }
CwAttackTest >> testAttackOnOneSessionLeavesTheOthersAlone [

	| pair otherClient otherServer |
	pair := CwMemoryTransport pair.
	otherClient := CwSession on: pair first main: nil options: CwOptions new.
	otherServer := CwSession on: pair second main: target options: CwOptions new.
	pair first session: otherClient.
	pair second session: otherServer.
	self attackWith: { 'hello' }.
	self deny: server isOpen.
	self assert: (self wait: (otherClient remoteMain call: 'square' with: 3)) equals: 9.
	otherClient close
]

{ #category : 'tests' }
CwAttackTest >> testAttacks [
	"Each one meets the expected answer, and nobody sees the secret."

	CwAttack all do: [ :each |
			| peer |
			peer := self attackWith: each messages.
			self waitUntil: [ peer texts isNotEmpty and: [ each isAnsweredBy: peer texts last ] ].
			self assert: peer texts isNotEmpty description: [ each name , ' got no answer' ].
			self assert: (each isAnsweredBy: peer texts last) description: [
					'{1} got {2}' format: {
							(each name truncateTo: 100).
							(peer texts last truncateTo: 300) } ].
			peer texts do: [ :text | self deny: (text includesSubstring: 'swordfish') ].
			self assert: server isOpen equals: each endsSession not ]
]

{ #category : 'tests' }
CwAttackTest >> testCallThatNeverEnds [
	"The caller hears of it, and the session goes on."

	| peer |
	peer := self attackWith:
		        { '["push",["pipeline",0,["loop"],[]]]'. '["push",["pipeline",0,["square"],[3]]]'.
		        '["pull",1]'. '["pull",2]' }.
	self waitUntil: [ peer texts size = 2 ].
	self assert: peer texts asArray equals: #( '["reject",1,["error","Error","The call took longer than 0.2 seconds."]]'
		   '["resolve",2,9]' ).
	self waitUntil: [ server isIdle ].
	self assert: server isIdle.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testMessageThatIsTooLong [

	| peer |
	peer := CwSilentPeer new.
	self connectTo: CwVault new options: (CwOptions new
			 limits: (CwLimits new
					  maxMessageSize: 40;
					  yourself);
			 yourself).
	clientTransport session: peer.
	clientTransport send: '["push",["pipeline",0,["square"],[12]]]' , ' '.
	self assert: server isOpen.
	clientTransport send: '["push",["pipeline",0,["square"],[1234]]]'.
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: 'exceeds maximum size of 40 UTF-16 code units')
]

{ #category : 'tests' }
CwAttackTest >> testTooManyCallsOnAPromiseThatNeverComes [

	| peer |
	peer := self attackWith:
		        #( '["push",["pipeline",0,["hang"],[]]]' ) , ((1 to: 110) collect: [ :each | '["push",["pipeline",1,["more"],[]]]' ]).
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: 'calls wait.')
]

{ #category : 'tests' }
CwAttackTest >> testTooManyObjectsInOneMessage [

	| peer |
	peer := self attackWith: { ('["push",["pipeline",0,["echo"],[[[{1}]]]]]' format:
			         { (', ' join: ((1 to: 210) collect: [ :each | '["export",-{1}]' format: { each } ])) }) }.
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: 'More than 200 references are held.')
]

{ #category : 'tests' }
CwAttackTest >> testTooManyReferences [

	| peer |
	peer := self attackWith: (Array new: 210 withAll: '["push",1]').
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: 'More than 200 references are held.')
]

{ #category : 'tests' }
CwAttackTest >> testTooManyWaitingCalls [

	| peer |
	peer := self attackWith: ((1 to: 110) collect: [ :each | '["push",["pipeline",0,["loop"],[]]]' ]).
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: 'More than 100 calls wait.').
	self waitUntil: [ server isIdle ].
	self assert: server isIdle
]
