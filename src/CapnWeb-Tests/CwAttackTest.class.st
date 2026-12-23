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
	self connectTo: CwVault new options: self strictOptions.
	peer := CwSilentPeer new.
	clientTransport session: peer.
	aCollectionOfTexts do: [ :each | clientTransport send: each ].
	^ peer
]

{ #category : 'accessing' }
CwAttackTest >> defaultTimeLimit [
	"Some of the attacks last until their call has no time left, and a slow machine needs longer than ten seconds for all of them."

	^ 1 minute
]

{ #category : 'running' }
CwAttackTest >> limited: aBlock to: anObject [
	"Serve anObject with the limits that aBlock sets, and take the place of the client."

	| limits peer |
	limits := CwLimits new.
	aBlock value: limits.
	self connectTo: anObject options: (CwOptions new
			 limits: limits;
			 onInternalError: [ :error |  ];
			 yourself).
	peer := CwSilentPeer new.
	clientTransport session: peer.
	^ peer
]

{ #category : 'running' }
CwAttackTest >> setUp [

	super setUp.
	self connectTo: CwVault new options: self strictOptions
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
	self assert: peer texts asArray equals: #( '["reject",1,["error","Error","The call took longer than 1.0 seconds."]]'
		   '["resolve",2,9]' ).
	self waitUntil: [ server isIdle ].
	self assert: server isIdle.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testCallThatWaitedForItsArgumentsHasLessTime [
	"Half of the time is over when the argument arrives. With all of it again, the call would last 1.5 seconds."

	| peer start |
	peer := self attackWith: { '["push",["pipeline",0,["loop"],[["promise",-1]]]]'.
	        '["pull",1]' }.
	start := Time millisecondClockValue.
	500 milliSeconds wait.
	clientTransport send: '["resolve",-1,7]'.
	self waitUntil: [ peer texts size >= 1 and: [ peer texts last includesSubstring: 'took longer' ] ].
	self assert: (peer texts last includesSubstring: 'The call took longer than 1.0 seconds.').
	self assert: Time millisecondClockValue - start < 1400
]

{ #category : 'tests' }
CwAttackTest >> testCallThatWaitsForItsArguments [
	"The time in which it waits is a part of the time that it may take. Afterwards the promise in the arguments is given back."

	| peer |
	peer := self attackWith: { '["push",["pipeline",0,["square"],[["promise",-1]]]]'.
	        '["pull",1]' }.
	self waitUntil: [ peer texts size = 2 ].
	self
		assert: peer texts asArray
		equals: #( '["release",-1,1]' '["reject",1,["error","Error","The call took longer than 1.0 seconds."]]' ).
	clientTransport send: '["resolve",-1,7]'.
	clientTransport send: '["push",["pipeline",0,["square"],[3]]]'.
	clientTransport send: '["pull",2]'.
	self waitUntil: [ peer texts size >= 3 ].
	self assert: peer texts last equals: '["resolve",2,9]'.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testChunkThatWaitsForAPromise [
	"A chunk may not hold a stream for ever either."

	| peer |
	peer := self attackWith:
		        { '["pipe"]'. '["push",["pipeline",0,["echo"],[["readable",1]]]]'. '["stream",["pipeline",1,["write"],[["promise",-1]]]]' }.
	self waitUntil: [ peer texts anySatisfy: [ :each | each beginsWith: '["reject",3,' ] ].
	self assert:
		(peer texts anySatisfy: [ :each | each = '["reject",3,["error","Error","The call took longer than 1.0 seconds."]]' ]).
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testDefaultLimits [
	"The first three are those of the JavaScript library."

	| limits |
	limits := CwLimits new.
	self assert: limits maxBigIntDigits equals: 16384.
	self assert: limits maxDepth equals: 256.
	self assert: limits maxMessageSize equals: 32 * 1024 * 1024.
	self connectTo: [ :x | x ].
	{
		12345678901234567890.
		#( #( 1 2 3 ) ).
		((1 bitShift: 4096) + 123456789) negated } do: [ :each | self assert: (self wait: (api value: each)) equals: each ]
]

{ #category : 'tests' }
CwAttackTest >> testErrorsOfTheOtherSideThatNobodyReleases [
	"The peer rejects its own promises, alone or as an argument. The error takes memory until the peer gives the result back. An error that goes from an argument to a result counts twice for a moment."

	#( '["push",["promise",{1}]]' '["push",["pipeline",0,[],[["promise",{1}]]]]' ) do: [ :call |
			| peer reject |
			peer := self limited: [ :limits | limits maxWaitingBytes: 45000 ] to: [ :x | x ].
			reject := [ :id |
				          clientTransport send: (call format: { id }).
				          clientTransport send: ('["reject",{1},["error","Error","{2}"]]' format: {
							           id.
							           (String new: 10000 withAll: $x) }) ].
			#( -1 -2 -3 ) do: reject.
			self waitUntil: [ server isIdle ].
			self assert: server isOpen.
			clientTransport send: '["release",1,1]'.
			#( -4 -5 -6 ) do: reject.
			self waitUntil: [ server isOpen not ].
			self deny: server isOpen.
			self assert: (peer texts last includesSubstring: 'bytes wait in memory') ]
]

{ #category : 'tests' }
CwAttackTest >> testKeysThatCollideWithTheDefaultLimits [
	"With the hash of Pharo, one such object would hold up all sessions for many seconds. The instructions of the `map:` look for its last key again and again."

	| peer keys object instructions |
	peer := self limited: [ :limits |  ] to: CwVault new.
	keys := CwAttack keysThatCollide: 14.
	object := '{' , (',' join: (keys collect: [ :each | '"' , each , '":1' ])) , '}'.
	instructions := ',' join: (Array new: 2000 withAll: '["pipeline",0,["' , keys last , '"]]').
	clientTransport send: '["push",["pipeline",0,["echo"],[[[' , object , ']]]]]'.
	clientTransport send: '["push",["remap",1,[],[],[' , instructions , ']]]'.
	clientTransport send: '["pull",1]'.
	clientTransport send: '["pull",2]'.
	#( '["resolve",1,' '["resolve",2,' ) do: [ :begin |
			self waitUntil: [ peer texts anySatisfy: [ :each | each beginsWith: begin ] ].
			self assert: (peer texts anySatisfy: [ :each | each beginsWith: begin ]) ].
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testLimitsOfOneSession [

	{
		('["bigint","-123"]' -> nil).
		('["bigint","12345"]' -> 'maximum length').
		('["bigint","-1234"]' -> 'maximum length').
		('[[1]]' -> nil).
		('[[[[[[[[[[1]]]]]]]]]]' -> 'maximum allowed message depth').
		('["pipeline",0,["a"],[["pipeline",0,["a"],[["pipeline",0,["a"],[["pipeline",0,["a"],[1]]]]]]]]' -> 'maximum allowed message depth') } do: [ :each |
			self connectTo: [ :x | x ] options: (CwOptions new
					 limits: (CwLimits new
							  maxBigIntDigits: 4;
							  maxDepth: 4;
							  yourself);
					 yourself).
			clientTransport send: '["push",' , each key , ']'.
			each value ifNil: [ self assert: server isOpen ] ifNotNil: [ :words |
					self deny: server isOpen.
					self assert: (server abortReason messageText includesSubstring: words) ] ]
]

{ #category : 'tests' }
CwAttackTest >> testManyRecordsWithTheDefaultLimits [
	"A long message that a program may well send."

	| records answer |
	self connectTo: [ :each | each ].
	records := (1 to: 10000) collect: [ :each |
			           {
				           ('id' -> each).
				           ('name' -> 'Ada').
				           ('tags' -> #( 'a' 'b' )) } asDictionary ].
	answer := self wait: (api value: records).
	self assert: (answer collect: [ :each | each at: 'id' ]) equals: (1 to: 10000) asArray.
	self assert: (answer last at: 'tags') equals: #( 'a' 'b' )
]

{ #category : 'tests' }
CwAttackTest >> testManyValuesWithTheDefaultLimits [
	"Such a text has room for eleven million empty dictionaries, which would take several gigabytes."

	| peer text |
	peer := self limited: [ :limits |  ] to: CwVault new.
	text := String streamContents: [ :out |
			        out nextPutAll: '["push",["pipeline",0,["echo"],[[['.
			        400000 timesRepeat: [ out nextPutAll: '{},' ].
			        out nextPutAll: '1]]]]]' ].
	clientTransport send: text.
	self waitUntil: [ peer texts isNotEmpty ].
	self deny: server isOpen.
	self assert: (peer texts last includesSubstring: '67108864 bytes wait in memory')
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
CwAttackTest >> testNestingThatIsAllowed [
	"Calls inside of calls, and a value just as deep as this side may send one."

	| text value |
	self connectTo: [ :x | x ].
	text := '1'.
	64 timesRepeat: [ text := '["pipeline",0,[],[{1}]]' format: { text } ].
	clientTransport send: ('["push",{1}]' format: { text }).
	self assert: server isOpen.
	self connectTo: [ :x | 'here' ].
	value := 1.
	250 timesRepeat: [ value := { value } ].
	self assert: (self wait: (api value: value)) equals: 'here'.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testNumbersThatCollideWithTheDefaultLimits [
	"The objects of the peer may have any negative number, and it may name them again."

	| peer objects |
	peer := self limited: [ :limits |  ] to: [ :all | all size ].
	objects := ',' join: ((CwAttack numbersThatCollide: 9000) collect: [ :each | '["export",{1}]' format: { each } ]).
	10 timesRepeat: [ clientTransport send: ('["push",["pipeline",0,[],[[[{1}]]]]]' format: { objects }) ].
	clientTransport send: '["pull",10]'.
	self waitUntil: [ peer texts anySatisfy: [ :each | each beginsWith: '["resolve",10,' ] ].
	self assert: peer texts last equals: '["resolve",10,9000]'.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testPipelinedCallsOnObjectsOfTheOtherSide [
	"The same, without any code of this side in between. The table holds the main object, the one of the peer, and three results."

	| peer calls |
	peer := self limited: [ :limits | limits maxReferences: 3 ] to: [ :x | x ].
	clientTransport send: '["push",["export",-1]]'.
	calls := ',' join: ((1 to: 6) collect: [ :each | '["pipeline",1,[],[]]' ]).
	clientTransport send: ('["push",[[{1}]]]' format: { calls }).
	self assert: server importCount equals: 5.
	self assert: peer texts size equals: 3.
	self assert: server isOpen
]

{ #category : 'tests' }
CwAttackTest >> testResultsThatNobodyReleases [
	"What the methods answered waits in memory for the other side, whatever kind of value it is."

	{
		[ String new: 10000 withAll: $x ].
		[ ByteArray new: 10000 ].
		[ CwTypedArray type: 'Int8Array' bytes: (ByteArray new: 10000) ].
		[ CwBlob bytes: (ByteArray new: 10000) ].
		[ (1 to: 1150) asArray ].
		[ { ((String new: 10000 withAll: $k) -> 1) } asDictionary ].
		[ 1 bitShift: 80000 ].
		[ CwPromise do: [ String new: 10000 withAll: $x ] ].
		[ CwPromise do: [ CwError signal: (String new: 10000 withAll: $x) ] ].
		[
			(CwResolver new
				 resolve: (String new: 10000 withAll: $x);
				 yourself) promise ].
		[
			(CwResolver new
				 reject: (CwError message: (String new: 10000 withAll: $x));
				 yourself) promise ].
		[ CwError signal: (String new: 10000 withAll: $x) ] } do: [ :block |
			| peer |
			peer := self limited: [ :limits | limits maxWaitingBytes: 40000 ] to: block.
			1 to: 3 do: [ :each | clientTransport send: '["push",["pipeline",0,[],[]]]' ].
			self waitUntil: [ server isIdle ].
			self assert: server isOpen.
			clientTransport send: '["release",1,1]'.
			clientTransport send: '["push",["pipeline",0,[],[]]]'.
			self waitUntil: [ server isIdle ].
			self assert: server isOpen.
			1 to: 3 do: [ :each | clientTransport send: '["push",["pipeline",0,[],[]]]' ].
			self waitUntil: [ peer texts isNotEmpty ].
			self deny: server isOpen.
			self assert: (peer texts last includesSubstring: 'bytes wait in memory') ]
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
CwAttackTest >> testTooManyCallsOnObjectsOfTheOtherSide [
	"The peer makes this side call it. Each result takes a place in the table of this side, and the calls that find none fail."

	| peer |
	peer := self limited: [ :limits | limits maxReferences: 3 ] to: [ :stub |
			        | results |
			        results := (1 to: 5) collect: [ :each | stub value: each ].
			        results last fetch.
			        results last wait ].
	clientTransport send: '["push",["pipeline",0,[],[["export",-1]]]]'.
	clientTransport send: '["pull",1]'.
	self waitUntil: [ peer texts anySatisfy: [ :each | each beginsWith: '["reject",1,' ] ].
	self assert: (peer texts count: [ :each | each beginsWith: '["push"' ]) equals: 3.
	self assert: (peer texts anySatisfy: [ :each |
			 (each beginsWith: '["reject",1,') and: [ each includesSubstring: 'More than 3 references are held.' ] ]).
	self assert: server importCount <= 5.
	self assert: server isOpen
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
