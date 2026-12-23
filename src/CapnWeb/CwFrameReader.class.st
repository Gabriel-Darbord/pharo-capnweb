"
I read the messages of a WebSocket from a socket stream.

	reader := CwFrameReader on: stream isMasked: true limits: CwLimits new.
	reader whenSilent: [ self sendPing ].
	reader nextMessage: [ :controlFrame | ... ]

Zinc can read frames too, but it believes what they say about their size. Before I take memory I compare the size with `maxMessageSize`, for each frame and for a message in several frames. I also refuse what the standard (RFC 6455) forbids, such as a client that does not mask its frames.

A frame may take long to start, but not long to arrive. When the stream times out before a frame, I run `silenceBlock` once and wait again.

What is wrong with a frame is a `CwError`. A connection that is lost is an error of the socket.
"
Class {
	#name : 'CwFrameReader',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'isMasked',
		'limits',
		'silenceBlock'
	],
	#category : 'CapnWeb-WebSocket',
	#package : 'CapnWeb',
	#tag : 'WebSocket'
}

{ #category : 'instance creation' }
CwFrameReader class >> on: aStream isMasked: aBoolean limits: aCwLimits [

	^ self new
		  on: aStream isMasked: aBoolean limits: aCwLimits;
		  yourself
]

{ #category : 'private' }
CwFrameReader >> bytes: anInteger [
	"Take the memory step by step, as the bytes come in."

	^ ByteArray streamContents: [ :out |
			  | missing part |
			  missing := anInteger.
			  [ missing > 0 ] whileTrue: [
					  part := stream next: (missing min: 65536).
					  part ifEmpty: [ ConnectionClosed signal ].
					  out nextPutAll: part.
					  missing := missing - part size ] ]
]

{ #category : 'private' }
CwFrameReader >> checkSize: anInteger [
	"One UTF-16 unit takes at most three bytes in UTF-8. The session counts exactly later."

	anInteger > (limits maxMessageSize * 3) ifTrue: [
		CwError typeError: ('Incoming message exceeds maximum size of {1} UTF-16 code units.' format: { limits maxMessageSize }) ]
]

{ #category : 'initialization' }
CwFrameReader >> initialize [

	super initialize.
	silenceBlock := [ ]
]

{ #category : 'private' }
CwFrameReader >> nextByte [

	^ stream next ifNil: [ ConnectionClosed signal ]
]

{ #category : 'reading' }
CwFrameReader >> nextFrame [
	"Answer the next frame, without a mask."

	| first second size mask body |
	first := self nextByte.
	second := self nextByte.
	(first anyMask: 16r70) ifTrue: [ self refuse: 'it uses an extension' ].
	(second anyMask: 16r80) = isMasked ifFalse: [ self refuse: 'its mask is wrong' ].
	size := self sizeFrom: (second bitAnd: 16r7F).
	(first anyMask: 16r08) ifTrue: [
		(size > 125 or: [ first < 16r80 ]) ifTrue: [ self refuse: 'it is a control frame of more than one part' ] ].
	self checkSize: size.
	isMasked ifTrue: [ mask := self bytes: 4 ].
	body := self bytes: size.
	isMasked ifTrue: [
			CwLongWork
				on: size
				do: [ self unmask: body with: mask ] ].
	^ ZnWebSocketFrame new
		  opcode: (first bitAnd: 16r0F);
		  final: (first anyMask: 16r80);
		  masked: false;
		  body: body;
		  yourself
]

{ #category : 'reading' }
CwFrameReader >> nextMessage: aBlock [
	"Answer the next text. aBlock takes each control frame that comes before its end."

	| frame bytes |
	frame := self nextPart: aBlock.
	frame isText ifFalse: [ CwError typeError: 'Received unexpected message type from WebSocket.' ].
	frame isFinal ifTrue: [ ^ self textOf: frame body ].
	bytes := WriteStream on: ByteArray new.
	bytes nextPutAll: frame body.
	[ frame isFinal ] whileFalse: [
			frame := self nextPart: aBlock.
			frame isContinuation ifFalse: [ self refuse: 'it interrupts a message' ].
			self checkSize: bytes position + frame size.
			bytes nextPutAll: frame body ].
	^ self textOf: bytes contents
]

{ #category : 'private' }
CwFrameReader >> nextPart: aBlock [

	| frame |
	[
		self waitForFrame.
		frame := self nextFrame.
		frame isControl ] whileTrue: [ aBlock value: frame ].
	^ frame
]

{ #category : 'initialization' }
CwFrameReader >> on: aStream isMasked: aBoolean limits: aCwLimits [

	stream := aStream.
	isMasked := aBoolean.
	limits := aCwLimits
]

{ #category : 'private' }
CwFrameReader >> refuse: aString [

	CwError signal: 'Bad WebSocket frame: ' , aString
]

{ #category : 'private' }
CwFrameReader >> sizeFrom: anInteger [
	"A small size stands in the frame itself, a larger one in the next two or eight bytes."

	anInteger < 126 ifTrue: [ ^ anInteger ].
	^ (self bytes: (anInteger = 126
			    ifTrue: [ 2 ]
			    ifFalse: [ 8 ])) asInteger
]

{ #category : 'private' }
CwFrameReader >> textOf: aByteArray [

	^ [
		  CwLongWork
			  on: aByteArray size
			  do: [ aByteArray utf8Decoded ] ]
		  on: Error
		  do: [ :error | self refuse: 'its text is not UTF-8' ]
]

{ #category : 'private' }
CwFrameReader >> unmask: aByteArray with: aMask [

	1 to: aByteArray size do: [ :index | aByteArray at: index put: ((aByteArray at: index) bitXor: (aMask at: index - 1 \\ 4 + 1)) ]
]

{ #category : 'private' }
CwFrameReader >> waitForFrame [

	| isAsked |
	isAsked := false.
	[ stream peek ifNil: [ ConnectionClosed signal ] ]
		on: ConnectionTimedOut
		do: [ :error |
				isAsked ifTrue: [ error pass ].
				isAsked := true.
				silenceBlock value.
				error retry ]
]

{ #category : 'accessing' }
CwFrameReader >> whenSilent: aBlock [
	"aBlock may ask the other side for a sign of life."

	silenceBlock := aBlock
]
