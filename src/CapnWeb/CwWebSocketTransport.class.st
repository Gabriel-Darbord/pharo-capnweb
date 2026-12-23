"
I am the transport of a session over a WebSocket, on either side. `CapnWeb connect:` makes me for a client, and `CwServerDelegate` for a server. One frame of text holds one message.

Two processes serve me. The one that calls `run` reads until the connection ends. The other one writes what stands in `queue`, so that nobody in a turn ever waits for the network. The queue holds texts and frames, each with its size in memory. If the other side reads too slowly and more than `maxWaitingBytes` wait there, the connection ends.

When my session is over, I send a close frame with the code 3000 and the reason, as the JavaScript library does. The other side has `maxSilence` to read what stands before it, and then two seconds to answer it.

When nothing arrives for `maxSilence`, I send a ping. If nothing comes back in the same time, the connection is lost.
"
Class {
	#name : 'CwWebSocketTransport',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'isClient',
		'session',
		'queue',
		'queuedSize',
		'queued',
		'isClosing',
		'readerDone',
		'writerDone',
		'closeSent'
	],
	#category : 'CapnWeb-WebSocket',
	#package : 'CapnWeb',
	#tag : 'WebSocket'
}

{ #category : 'accessing' }
CwWebSocketTransport class >> bufferSize [
	"Answer how many bytes the system may keep for each direction of a socket."

	^ 128 * 1024
]

{ #category : 'instance creation' }
CwWebSocketTransport class >> connectTo: aUrl main: anObject options: aCwOptions [
	"Open a connection, and answer the transport of a session that is ready."

	| transport |
	transport := self new
		             stream: (self openStreamTo: aUrl options: aCwOptions)
		             isClient: true
		             main: anObject
		             options: aCwOptions;
		             yourself.
	[ transport run ] forkAt: Processor activePriority named: 'Cap''n Web reader'.
	^ transport
]

{ #category : 'instance creation' }
CwWebSocketTransport class >> openStreamTo: aUrl options: aCwOptions [

	^ [
		  (ZnWebSocket to: aUrl asZnUrl config: [ :client |
				   client
					   timeout: aCwOptions limits maxSilence asMilliSeconds / 1000;
					   numberOfRetries: 0.
				   aCwOptions headers keysAndValuesDo: [ :key :value | client headerAt: key put: value ] ]) stream ]
		  on: Error
		  do: [ :error | CwError signal: 'WebSocket connection failed: ' , error description ]
]

{ #category : 'instance creation' }
CwWebSocketTransport class >> serveOn: aStream main: anObject options: aCwOptions [
	"Answer the transport of a session with the client that opened the WebSocket on aStream. Send me `run` next."

	^ self new
		  stream: aStream
		  isClient: false
		  main: anObject
		  options: aCwOptions;
		  yourself
]

{ #category : 'closing' }
CwWebSocketTransport >> abort: aCwError [
	"My session is over."

	self queueClose: (self closeBody: 3000 reason: aCwError messageText)
]

{ #category : 'private' }
CwWebSocketTransport >> closeBody: anInteger reason: aString [
	"A close frame has room for 125 bytes: two for the code, the others for the reason. No character may be cut in two."

	| bytes size |
	bytes := aString asCapnWebUtf8.
	size := bytes size min: 123.
	size < bytes size ifTrue: [ [ ((bytes at: size + 1) bitAnd: 16rC0) = 16r80 ] whileTrue: [ size := size - 1 ] ].
	^ (anInteger asByteArrayOfSize: 2) , (bytes first: size)
]

{ #category : 'private' }
CwWebSocketTransport >> destroy [
	"Cut the connection. A process that waits for it goes on at once."

	stream socket ifNotNil: [ :socket | socket destroy ]
]

{ #category : 'private' }
CwWebSocketTransport >> finish [
	"The reader is at its end. Let the writer say goodbye."

	session closed: self lostError.
	readerDone signal.
	writerDone waitTimeoutSeconds: 5.
	[ stream close ]
		on: Error
		do: [ :error | self destroy ]
]

{ #category : 'sending' }
CwWebSocketTransport >> flush [
	"Everything is sent at once."

	
]

{ #category : 'private' }
CwWebSocketTransport >> frameFor: anObject [

	^ anObject isString
		  ifTrue: [
				  ZnWebSocketFrame new
					  opcode: 1;
					  final: true;
					  body: anObject asCapnWebUtf8;
					  yourself ]
		  ifFalse: [ anObject ]
]

{ #category : 'private' }
CwWebSocketTransport >> handleControlFrame: aZnWebSocketFrame [

	aZnWebSocketFrame isPing ifTrue: [ self queue: (ZnWebSocketFrame pong: aZnWebSocketFrame body) ]
]

{ #category : 'initialization' }
CwWebSocketTransport >> initialize [

	super initialize.
	queue := OrderedCollection new.
	queuedSize := 0.
	queued := Semaphore new.
	readerDone := Semaphore new.
	writerDone := Semaphore new.
	closeSent := Semaphore new.
	isClosing := false
]

{ #category : 'private' }
CwWebSocketTransport >> lostError [
	"The connection ended without a close frame. The JavaScript library has the same words for it."

	^ CwError message: 'WebSocket connection failed.'
]

{ #category : 'sending' }
CwWebSocketTransport >> newFlow [

	^ CwFlowController new
]

{ #category : 'private' }
CwWebSocketTransport >> peerClosed: aZnWebSocketFrame [
	"Send the same code back, as the standard wants."

	| code reason |
	code := 1005.
	reason := ''.
	aZnWebSocketFrame size >= 2 ifTrue: [
			code := aZnWebSocketFrame closeCode.
			reason := [ aZnWebSocketFrame closeReason ]
				          on: Error
				          do: [ :error | '' ] ].
	self queueClose: aZnWebSocketFrame body.
	session closed: (CwError message: ('Peer closed WebSocket: {1} {2}' format: {
					  code.
					  reason }))
]

{ #category : 'private' }
CwWebSocketTransport >> prepareSocket [
	"The one that Zinc opened is made for one request and one answer."

	CwSocket takeOver: stream socket.
	stream socket prepareFor: self class bufferSize
]

{ #category : 'private' }
CwWebSocketTransport >> queue: aZnWebSocketFrame [

	self queue: aZnWebSocketFrame size: aZnWebSocketFrame size
]

{ #category : 'private' }
CwWebSocketTransport >> queue: anObject size: anInteger [
	"anObject is a frame or the text of one."

	CwTurn do: [
			isClosing ifFalse: [
					queuedSize := queuedSize + anInteger.
					queuedSize > session limits maxWaitingBytes
						ifTrue: [ self tooSlow ]
						ifFalse: [
								queue addLast: anObject -> anInteger.
								queued signal ] ] ]
]

{ #category : 'private' }
CwWebSocketTransport >> queueClose: aByteArray [
	"Nothing follows a close frame. A peer that reads nothing must not keep the connection open."

	CwTurn do: [
			isClosing ifFalse: [
					queue addLast: (ZnWebSocketFrame close
							 body: aByteArray;
							 yourself) -> 0.
					isClosing := true.
					queued signal.
					[ (closeSent waitTimeoutMilliseconds: session limits maxSilence asMilliSeconds) ifTrue: [ self destroy ] ]
						forkAt: Processor userInterruptPriority
						named: 'Cap''n Web end' ] ]
]

{ #category : 'private' }
CwWebSocketTransport >> readMessages [
	"Read until the other side closes the connection. What still comes after the end of the session is ignored."

	| reader text |
	reader := CwFrameReader on: stream isMasked: isClient not limits: session limits.
	reader whenSilent: [ self queue: (ZnWebSocketFrame ping: #[  ]) ].
	[
		text := reader nextMessage: [ :frame |
				        frame isClose ifTrue: [ ^ self peerClosed: frame ].
				        self handleControlFrame: frame ].
		session isOpen ifTrue: [ session receive: text ] ] repeat
]

{ #category : 'private' }
CwWebSocketTransport >> readMessagesSafely [
	"After a bad frame nobody knows where the next one starts."

	[ self readMessages ]
		on: CwError
		do: [ :error | session abort: error ]
]

{ #category : 'running' }
CwWebSocketTransport >> run [
	"Serve the connection in the current process, until it is closed."

	stream timeout: session limits maxSilence asMilliSeconds / 1000.
	self prepareSocket.
	[ self writeFrames ] forkAt: Processor activePriority named: 'Cap''n Web writer'.
	[
		[ self readMessagesSafely ]
			on: Error
			do: [ :error | session closed: self lostError ] ] ensure: [ self finish ]
]

{ #category : 'sending' }
CwWebSocketTransport >> send: aString [
	"This happens in a turn. The writer makes a frame of aString later, because that takes a while if it is long."

	self queue: aString size: aString byteSize
]

{ #category : 'accessing' }
CwWebSocketTransport >> session [

	^ session
]

{ #category : 'initialization' }
CwWebSocketTransport >> stream: aStream isClient: aBoolean main: anObject options: aCwOptions [

	stream := aStream.
	isClient := aBoolean.
	session := CwSession on: self main: anObject options: aCwOptions
]

{ #category : 'private' }
CwWebSocketTransport >> tooSlow [
	"The other side does not read, so there is no use in saying goodbye."

	isClosing := true.
	self destroy.
	CwTurn later: [ session closed: (CwError message: 'The other side reads too slowly.') ]
]

{ #category : 'private' }
CwWebSocketTransport >> write: aZnWebSocketFrame [

	aZnWebSocketFrame
		masked: isClient;
		writeOn: stream.
	stream flush
]

{ #category : 'private' }
CwWebSocketTransport >> writeFrames [
	"This is the whole life of the writer."

	[ [ self writeNextFrame ] whileTrue ]
		on: Error
		do: [ :error | self destroy ].
	closeSent signal.
	(readerDone waitTimeoutSeconds: 2) ifTrue: [ self destroy ].
	writerDone signal
]

{ #category : 'private' }
CwWebSocketTransport >> writeNextFrame [
	"Answer whether another one may follow."

	| next frame |
	queued wait.
	next := CwTurn do: [ queue removeFirst ].
	CwLongWork
		on: next value
		do: [
				frame := self frameFor: next key.
				self write: frame ].
	CwTurn do: [ queuedSize := queuedSize - next value ].
	^ frame isClose not
]
