Class {
	#name : 'CwFrameReaderTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-WebSocket',
	#package : 'CapnWeb-Tests',
	#tag : 'WebSocket'
}

{ #category : 'tests' }
CwFrameReaderTest >> assert: bytes isRefusedWith: aString [

	self
		should: [ (self readerOn: bytes) nextMessage: [ :frame |  ] ]
		raise: CwError
		whoseDescriptionIncludes: aString
		description: 'The frame must be refused.'
]

{ #category : 'tests' }
CwFrameReaderTest >> bytesOf: aCollectionOfFrames [
	"What a client writes."

	^ ByteArray streamContents: [ :out |
			  aCollectionOfFrames do: [ :each |
					  each
						  masked: true;
						  writeOn: out ] ]
]

{ #category : 'tests' }
CwFrameReaderTest >> readerOn: bytes [

	^ CwFrameReader on: bytes readStream isMasked: true limits: (CwLimits new
			   maxMessageSize: 100000;
			   yourself)
]

{ #category : 'tests' }
CwFrameReaderTest >> testBinaryMessage [

	self assert: (self bytesOf: { (ZnWebSocketFrame bytes: #[ 1 2 ]) }) isRefusedWith: 'Received unexpected message type'
]

{ #category : 'tests' }
CwFrameReaderTest >> testControlFramesBetweenTheParts [

	| controls reader |
	controls := OrderedCollection new.
	reader := self readerOn: (self bytesOf: {
				           (ZnWebSocketFrame ping: #[ 7 ]).
				           ((ZnWebSocketFrame text: 'one ')
					            final: false;
					            yourself).
				           (ZnWebSocketFrame ping: #[ 8 ]).
				           ((ZnWebSocketFrame text: 'two ')
					            opcode: 0;
					            final: false;
					            yourself).
				           ((ZnWebSocketFrame text: 'three')
					            opcode: 0;
					            yourself).
				           (ZnWebSocketFrame text: 'next') }).
	self assert: (reader nextMessage: [ :frame | controls add: frame body ]) equals: 'one two three'.
	self assert: controls asArray equals: #( #[ 7 ] #[ 8 ] ).
	self assert: (reader nextMessage: [ :frame | controls add: frame body ]) equals: 'next'
]

{ #category : 'tests' }
CwFrameReaderTest >> testCutFrames [
	"A connection may end at any byte."

	| bytes |
	bytes := self bytesOf: { (ZnWebSocketFrame text: (String new: 300 withAll: $x)) }.
	#( 0 1 3 5 100 ) do: [ :size |
		self should: [ (self readerOn: (bytes first: size)) nextMessage: [ :frame |  ] ] raise: ConnectionClosed ]
]

{ #category : 'tests' }
CwFrameReaderTest >> testForbiddenFrames [

	self assert: #[ 16rC1 16r80 0 0 0 0 ] isRefusedWith: 'it uses an extension'.
	self assert: #[ 16r81 16r01 65 ] isRefusedWith: 'its mask is wrong'.
	self assert: #[ 16r09 16r80 0 0 0 0 ] isRefusedWith: 'it is a control frame of more than one part'.
	self assert: #[ 16r89 16rFE 0 200 0 0 0 0 ] isRefusedWith: 'it is a control frame of more than one part'.
	self assert: #[ 16r81 16r81 0 0 0 0 16rFF ] isRefusedWith: 'its text is not UTF-8'.
	self assert: #[ 16r01 16r80 0 0 0 0 16r81 16r80 0 0 0 0 ] isRefusedWith: 'it interrupts a message'
]

{ #category : 'tests' }
CwFrameReaderTest >> testSizes [

	#( 0 1 125 126 127 65535 65536 100000 ) do: [ :size |
			| text |
			text := String new: size withAll: $x.
			self assert: ((self readerOn: (self bytesOf: { (ZnWebSocketFrame text: text) })) nextMessage: [ :frame |  ]) equals: text ]
]

{ #category : 'tests' }
CwFrameReaderTest >> testTooLargeInParts [

	| part |
	part := [ :opcode |
		        (ZnWebSocketFrame text: (String new: 100000 withAll: $x))
			        opcode: opcode;
			        final: false;
			        yourself ].
	self
		assert: (self bytesOf: {
					 (part value: 1).
					 (part value: 0).
					 (part value: 0).
					 (part value: 0) })
		isRefusedWith: 'Incoming message exceeds maximum size'
]

{ #category : 'tests' }
CwFrameReaderTest >> testTooLargeIsRefusedBeforeItArrives [
	"The frame says that it has 2 raisedTo: 62 bytes. Nothing of it is there."

	self
		assert: #[ 16r81 16rFF 16r40 0 0 0 0 0 0 0 ]
		isRefusedWith: 'Incoming message exceeds maximum size of 100000 UTF-16 code units.'
]
