"
I am a WebSocket for messages that a scenario writes itself. No session is behind me, so I can send what no library would, and see each message that comes back.

	raw := CwRawConnection to: 'ws://127.0.0.1:8080/api'.
	raw send: '[""push"",[""pipeline"",0,[""square""],[3]]]'; send: '[""pull"",1]'.
	raw next: 1.
	raw close

`end` is the code and the reason with which the other side closed the connection, if it did.
"
Class {
	#name : 'CwRawConnection',
	#superclass : 'Object',
	#instVars : [
		'webSocket',
		'received',
		'end'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'instance creation' }
CwRawConnection class >> to: aUrl [

	^ self new
		  open: aUrl;
		  yourself
]

{ #category : 'running' }
CwRawConnection >> close [
	"Without a word: the other side may have closed the connection already. A stream that is closed has no socket any more."

	webSocket stream socket ifNotNil: [ :socket | socket closeAndDestroy ]
]

{ #category : 'accessing' }
CwRawConnection >> end [

	^ end
]

{ #category : 'initialization' }
CwRawConnection >> initialize [

	super initialize.
	received := OrderedCollection new
]

{ #category : 'accessing' }
CwRawConnection >> next: anInteger [
	"Answer so many messages, or fewer if no more come within a second."

	| end |
	end := DateAndTime now + 1 second.
	[ received size >= anInteger or: [ DateAndTime now > end ] ] whileFalse: [ 3 milliSeconds wait ].
	^ received removeFirst: (anInteger min: received size)
]

{ #category : 'running' }
CwRawConnection >> open: aUrl [
	"The process that reads ends with the connection."

	webSocket := ZnWebSocket to: aUrl.
	[
		[ [ received add: (CwJsonReader parse: webSocket readMessage) ] repeat ]
			on: Error
			do: [ :error |
					(error isKindOf: ZnWebSocketClosed) ifTrue: [
							end := {
								       error code.
								       error reason } ] ] ] forkNamed: 'Cap''n Web raw connection'
]

{ #category : 'running' }
CwRawConnection >> send: aString [

	webSocket sendText: aString
]
