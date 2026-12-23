"
I test sessions over a real WebSocket on this machine. `client` and `server` are the two ends, as in memory.
"
Class {
	#name : 'CwWebSocketTest',
	#superclass : 'CwServerTestCase',
	#category : 'CapnWeb-Tests-WebSocket',
	#package : 'CapnWeb-Tests',
	#tag : 'WebSocket'
}

{ #category : 'running' }
CwWebSocketTest >> connectTo: anObject options: aCwOptions [

	super connectTo: anObject options: aCwOptions.
	client := (CwWebSocketTransport connectTo: self webSocketUrl main: nil options: aCwOptions) session.
	self waitUntil: [ delegate sessions size = 1 ].
	server := delegate sessions first.
	api := client remoteMain
]

{ #category : 'accessing' }
CwWebSocketTest >> defaultTimeLimit [
	"`testAttacks` opens a connection for each attack, and a slow machine needs longer than ten seconds for them."

	^ 1 minute
]

{ #category : 'running' }
CwWebSocketTest >> disconnect [

	client ifNotNil: [ client close ].
	super disconnect
]

{ #category : 'testing' }
CwWebSocketTest >> isIdle [

	^ client isIdle and: [ server isIdle and: [ super isIdle and: [ self processes isEmpty ] ] ]
]

{ #category : 'tests' }
CwWebSocketTest >> testAbortWithHalfACharacter [
	"JSON can carry the half of a pair that JavaScript makes of one character, and UTF-8 cannot. The session ends as with any other reason."

	| socket session |
	self connectTo: CwVault new options: self strictOptions.
	socket := self openSocket.
	self waitUntil: [ delegate sessions size = 2 ].
	session := delegate sessions detect: [ :each | each ~~ server ].
	socket
		sendText: '["push",["pipeline",0,["hang"],[]]]';
		sendText: '["pull",1]'.
	self waitUntil: [ session exportCount = 2 ].
	socket sendText: '["abort",["error","Error","half \ud800"]]'.
	self should: [ [ socket readMessage ] repeat ] raise: ZnWebSocketClosed withExceptionDo: [ :error |
			self assert: error code equals: 3000.
			self assert: error reason equals: 'half ' , 16rFFFD asCharacter asString ].
	self waitUntil: [ delegate sessions size = 1 ].
	self assert: delegate sessions asArray equals: { server }.
	self assert: session exportCount equals: 0.
	self assert: session importCount equals: 0.
	self assert: session isIdle
]

{ #category : 'tests' }
CwWebSocketTest >> testAttacks [
	"Each one has a connection of its own. The first client keeps its session all the time."

	self connectTo: CwVault new options: self strictOptions.
	CwAttack all do: [ :each |
			| socket answer |
			socket := self openSocket.
			each messages do: [ :text | socket sendText: text ].
			answer := ''.
			[ each isAnsweredBy: answer ] whileFalse: [ answer := socket readMessage ].
			self deny: (answer includesSubstring: 'swordfish').
			socket close ].
	self assert: (self wait: (api call: 'square' with: 3)) equals: 9
]

{ #category : 'tests' }
CwWebSocketTest >> testBuffersOfTheSocket [
	"Each side prepares its socket before it reads, so both are ready after one call.
	The system may give twice as much, but not megabytes, and not the four digits of Zinc."

	| socket |
	self assert: (self wait: (api call: 'square' with: 3)) equals: 9.
	{
		client.
		server } do: [ :session |
			socket := ((session instVarNamed: 'transport') instVarNamed: 'stream') socket.
			self assert: socket class equals: CwSocket.
			#( 'SO_SNDBUF' 'SO_RCVBUF' ) do: [ :option |
				self assert: ((socket getOption: option) second between: 128 * 1024 and: 512 * 1024) ] ]
]

{ #category : 'tests' }
CwWebSocketTest >> testCallbacks [

	| result |
	result := api call: 'callFunction' with: [ :x | x + 1 ] with: 3.
	self assert: (self wait: result / 'result') equals: 4.
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwWebSocketTest >> testClientLeaves [
	"The object that the client held is released, and so is the session."

	self assert: (self wait: (api call: 'makeCounter' with: 4) / 'value') equals: 4.
	self waitUntil: [ server exportCount = 2 ].
	self assert: server exportCount equals: 2.
	api release.
	self waitUntil: [ delegate sessions isEmpty ].
	self assertEmpty: delegate sessions.
	self assert: server exportCount equals: 0.
	self
		assert: server abortReason messageText
		equals: 'Peer closed WebSocket: 3000 RPC session was shut down by disposing the main stub'
]

{ #category : 'tests' }
CwWebSocketTest >> testConnectionBreaks [
	"Without a word, as when a cable is pulled out."

	| waiting broken |
	self connectTo: CwVault new.
	waiting := api call: 'hang'.
	waiting fetch.
	api onBroken: [ :error | broken := error messageText ].
	self waitUntil: [ server exportCount = 2 ].
	(server instVarNamed: 'transport') destroy.
	self should: [ self wait: waiting ] fail: 'Error' with: 'WebSocket connection failed\.'.
	self waitUntil: [ broken isNotNil and: [ server isOpen not ] ].
	self assert: broken equals: 'WebSocket connection failed.'.
	self deny: server isOpen.
	self
		assert: {
				client importCount.
				client exportCount.
				server importCount.
				server exportCount }
		equals: #( 0 0 0 0 )
]

{ #category : 'tests' }
CwWebSocketTest >> testCookieOrHeaderChoosesTheMainObject [

	delegate mainFrom: [ :request | [ request headers at: 'Authorization' ifAbsent: [ 'nobody' ] ] ].
	self assert: (CapnWeb connect: self webSocketUrl do: [ :main | main value ]) equals: 'nobody'.
	api := CapnWeb connect: self webSocketUrl main: nil options: (CwOptions new
			        headerAt: 'Authorization' put: 'me';
			        yourself).
	self assert: (self wait: api value) equals: 'me'.
	api release
]

{ #category : 'tests' }
CwWebSocketTest >> testLongAndWideTexts [

	| text |
	text := String new: 100000 streamContents: [ :out | 1 to: 100000 do: [ :index | out nextPut: (index \\ 5000 + 32) asCharacter ] ].
	self connectTo: [ :each | each ].
	self assert: (self wait: (api value: text)) equals: text
]

{ #category : 'tests' }
CwWebSocketTest >> testLongMessagesInBothDirections [
	"Each side writes for a while, when another process of the same side waits to read."

	| bytes first second |
	bytes := ByteArray new: 2000000 withAll: 7.
	self connectTo: [ :each | each ].
	first := api value: bytes.
	first fetch.
	second := api value: bytes.
	self assert: (first wait: 20 seconds) size equals: bytes size.
	self assert: (second wait: 20 seconds) size equals: bytes size
]

{ #category : 'tests' }
CwWebSocketTest >> testManyCallsInOrder [

	| counter promises |
	counter := api call: 'makeCounter' with: 0.
	promises := (1 to: 500) collect: [ :each | counter call: 'increment' ].
	self assert: (CwPromise waitAll: promises) equals: (1 to: 500) asArray.
	counter release.
	promises do: [ :each | each release ].
	self assertNothingLeft
]

{ #category : 'tests' }
CwWebSocketTest >> testNoDelayBetweenCalls [
	"A system that holds small messages back needs 40 milliseconds for each of these calls."

	| time |
	time := [ 50 timesRepeat: [ self wait: (api call: 'square' with: 2) ] ] timeToRun.
	self assert: time < 1 second
]

{ #category : 'tests' }
CwWebSocketTest >> testNobodyListens [

	self should: [ CapnWeb connect: 'ws://127.0.0.1:1/' ] fail: 'Error' with: 'WebSocket connection failed'
]

{ #category : 'tests' }
CwWebSocketTest >> testOriginOfAnotherSite [

	| options |
	options := CwOptions new
		           headerAt: 'Origin' put: 'https://example.org';
		           yourself.
	self should: [ CapnWeb connect: self webSocketUrl main: nil options: options ] fail: 'Error' with: 'WebSocket connection failed'.
	delegate allowOrigin: 'https://example.org'.
	(CapnWeb connect: self webSocketUrl main: nil options: options) release
]

{ #category : 'tests' }
CwWebSocketTest >> testReasonIsCutBetweenCharacters [

	| socket text |
	socket := self openSocket.
	self waitUntil: [ delegate sessions size = 2 ].
	text := (String new: 122 withAll: $a) , 16r20AC asCharacter asString.
	(delegate sessions detect: [ :each | each ~~ server ]) abort: (CwError message: text).
	self assert: (socket readMessage includesSubstring: '"abort"').
	self should: [ socket readMessage ] raise: ZnWebSocketClosed withExceptionDo: [ :error |
			self assert: error code equals: 3000.
			self assert: error reason equals: (String new: 122 withAll: $a) ]
]

{ #category : 'tests' }
CwWebSocketTest >> testServerCallsFirst [

	| heard main |
	delegate whenConnected: [ :stub | heard := (stub call: 'square' with: 12) wait ].
	main := CapnWeb connect: self webSocketUrl main: CwTestTarget new options: CwOptions new.
	self waitUntil: [ heard isNotNil ].
	self assert: heard equals: 144.
	main release
]

{ #category : 'tests' }
CwWebSocketTest >> testServerStops [
	"The server forgets the session when the connection has ended, and the client may know that before."

	delegate close.
	self waitUntil: [ client isOpen not and: [ delegate sessions isEmpty ] ].
	self deny: client isOpen.
	self assertEmpty: delegate sessions
]

{ #category : 'tests' }
CwWebSocketTest >> testSilentPeerIsAsked [
	"The peer answers no ping, so the connection is lost."

	self connectTo: CwTestTarget new options: (CwOptions new
			 limits: (CwLimits new
					  maxSilence: 200 milliSeconds;
					  yourself);
			 yourself).
	self openSocket.
	self waitUntil: [ delegate sessions size = 2 ].
	1 second wait.
	self assert: delegate sessions asArray equals: { server }.
	self assert: (self wait: (api call: 'square' with: 3)) equals: 9
]

{ #category : 'tests' }
CwWebSocketTest >> testSlowPeer [
	"It asks for much and reads nothing. The session ends, and soon afterwards the connection."

	| socket |
	self connectTo: [ :each | String new: 1000000 withAll: $x ] options: (CwOptions new
			 limits: (CwLimits new
					  maxWaitingBytes: 5000000;
					  maxSilence: 1 second;
					  yourself);
			 yourself).
	socket := self openSocket.
	self waitUntil: [ delegate sessions size = 2 ].
	1 to: 60 do: [ :each |
			[
				socket
					sendText: '["push",["pipeline",0,[],[]]]';
					sendText: ('["pull",{1}]' format: { each }) ]
				on: Error
				do: [ :error |  ] ].
	self waitUntil: [ delegate sessions size = 1 ].
	self assert: delegate sessions asArray equals: { server }
]

{ #category : 'tests' }
CwWebSocketTest >> testStreamEndsWithTheConnection [
	"Who reads learns that the rest is missing, and the source of the other side is stopped."

	| isStopped result stream |
	isStopped := false.
	self connectTo: [
		CwReadableStream chunksFrom: (Generator on: [ :out | [ [ out nextPut: 'chunk' ] repeat ] ensure: [ isStopped := true ] ]) ].
	result := api value.
	stream := self wait: result.
	self assert: stream next equals: 'chunk'.
	(server instVarNamed: 'transport') destroy.
	self should: [ stream upToEnd ] fail: 'Error' with: 'WebSocket connection failed\.'.
	self waitUntil: [ isStopped ].
	self assert: isStopped
]

{ #category : 'tests' }
CwWebSocketTest >> testStreamsInBothDirections [

	| bytes result |
	bytes := (1 to: 500000) collect: [ :each | each \\ 256 ] as: ByteArray.
	self connectTo: [ :in | CwReadableStream chunks: (in upToEnd collect: [ :each | each size ]) ].
	result := api value: (CwReadableStream on: bytes readStream).
	self assert: (self wait: result) upToEnd sum equals: 500000.
	result release.
	self assertNothingLeft
]
