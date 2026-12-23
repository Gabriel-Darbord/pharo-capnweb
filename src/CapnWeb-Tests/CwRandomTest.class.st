"
I send random messages, good ones and damaged ones, to a server in memory, over HTTP and over WebSocket. The server must go on, find no mistake of its own, and leave no process behind.

`mistakes` are the errors of Pharo that the server met.
"
Class {
	#name : 'CwRandomTest',
	#superclass : 'CwServerTestCase',
	#instVars : [
		'mistakes'
	],
	#category : 'CapnWeb-Tests-Hostile',
	#package : 'CapnWeb-Tests',
	#tag : 'Hostile'
}

{ #category : 'running' }
CwRandomTest >> assertServerIsFine [
	"It found no mistake of its own, has no process left, and answers somebody else."

	self assertEmpty: mistakes.
	self assert: (CapnWeb batch: self url do: [ :each | each call: 'echo' with: 'still here' ]) equals: 'still here'.
	self waitUntil: [ delegate sessions isEmpty and: [ self processes isEmpty ] ].
	self assertEmpty: delegate sessions.
	self assertEmpty: self processes
]

{ #category : 'accessing' }
CwRandomTest >> defaultTimeLimit [
	"One test plays many conversations, and a slow machine needs longer than ten seconds for them."

	^ 1 minute
]

{ #category : 'running' }
CwRandomTest >> messagesFor: aSeed [
	"Every second client also damages some of its messages."

	| generator |
	generator := CwMessageGenerator seed: aSeed.
	^ (generator messages: 40) collect: [ :each |
			  (aSeed even and: [ generator chance: 0.04 ])
				  ifTrue: [ generator damaged: each ]
				  ifFalse: [ each ] ]
]

{ #category : 'running' }
CwRandomTest >> patientOptions [

	^ CwOptions new
		  limits: (CwLimits new
				   maxReferences: 500;
				   maxSteps: 20000;
				   maxWaitingBytes: 1000000;
				   callTimeout: 100 milliSeconds;
				   batchTimeout: 1 second;
				   yourself);
		  onInternalError: [ :error | mistakes add: error description ];
		  yourself
]

{ #category : 'running' }
CwRandomTest >> setUp [

	super setUp.
	mistakes := OrderedCollection new
]

{ #category : 'tests' }
CwRandomTest >> testBatches [

	self connectTo: CwPatientTarget new options: self patientOptions.
	1 to: 40 do: [ :seed |
			| http |
			http := ZnClient new
				        url: self url;
				        beOneShot;
				        entity: (ZnEntity text: (String lf join: (self messagesFor: 1000 + seed)));
				        yourself.
			http post.
			self assert: http response code equals: 200 ].
	self assertServerIsFine
]

{ #category : 'tests' }
CwRandomTest >> testMemory [
	"Some clients wait for the answers, some send everything at once, and some leave in the middle."

	self connectTo: CwPatientTarget new options: self patientOptions.
	1 to: 150 do: [ :seed | self tryInMemory: seed ].
	self assertServerIsFine
]

{ #category : 'tests' }
CwRandomTest >> testWebSockets [
	"Some leave without a word in the middle."

	self connectTo: CwPatientTarget new options: self patientOptions.
	1 to: 60 do: [ :seed |
			| socket |
			socket := self openSocket.
			(self messagesFor: 2000 + seed) do: [ :each |
					[ socket sendText: each ]
						on: Error
						do: [ :error |  ] ].
			seed \\ 3 = 0 ifFalse: [ socket stream socket destroy ] ].
	sockets do: [ :each | each stream socket ifNotNil: [ :socket | socket destroy ] ].
	self assertServerIsFine
]

{ #category : 'running' }
CwRandomTest >> tryInMemory: aSeed [
	"Answer the session, after its end."

	| pair session peer |
	pair := CwMemoryTransport pair.
	peer := CwSilentPeer new.
	pair first session: peer.
	session := CwSession on: pair second main: CwPatientTarget new options: self patientOptions.
	pair second session: session.
	(self messagesFor: aSeed) do: [ :each |
			pair first send: each.
			aSeed \\ 4 = 0 ifTrue: [ 1 milliSecond wait ] ].
	aSeed \\ 3 = 0 ifFalse: [ self waitUntil: [ session isIdle ] ].
	session close.
	self waitUntil: [ session isIdle ].
	self assert: session isIdle description: [ 'A call still runs, seed ' , aSeed asString ].
	self assert: mistakes isEmpty description: [
			'{1}, seed {2}' format: {
					mistakes first.
					aSeed } ].
	self
		assert: {
				session importCount.
				session exportCount }
		equals: #( 0 0 ).
	^ session
]
