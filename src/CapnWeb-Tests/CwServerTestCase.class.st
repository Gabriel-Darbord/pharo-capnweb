"
I start a server of Zinc on a free port of this machine for each test of my subclasses. `delegate` is the `CwServerDelegate` behind it, and `url` its address. `requests` are the ones that it got.
"
Class {
	#name : 'CwServerTestCase',
	#superclass : 'CwSessionTestCase',
	#instVars : [
		'zinc',
		'delegate',
		'requests',
		'sockets'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'running' }
CwServerTestCase >> connectTo: anObject options: aCwOptions [

	self disconnect.
	target := anObject.
	requests := OrderedCollection new.
	delegate := (CwServerDelegate main: anObject)
		            options: aCwOptions;
		            yourself.
	zinc := ZnServer on: 0.
	zinc
		bindingAddress: NetNameResolver loopBackAddress;
		delegate: (ZnValueDelegate with: [ :request |
						 requests add: request.
						 delegate handleRequest: request ]);
		start.
	self waitUntil: [ zinc isListening ]
]

{ #category : 'running' }
CwServerTestCase >> disconnect [

	sockets ifNotNil: [ sockets do: [ :each | each stream socket ifNotNil: [ :socket | socket destroy ] ] ].
	zinc ifNil: [ ^ self ].
	self waitUntil: [ delegate sessions isEmpty ].
	delegate close.
	zinc stop
]

{ #category : 'testing' }
CwServerTestCase >> isIdle [

	^ delegate sessions isEmpty
]

{ #category : 'connecting' }
CwServerTestCase >> openSocket [
	"Answer a WebSocket that no session uses."

	| socket |
	socket := ZnWebSocket to: self webSocketUrl.
	sockets := (sockets ifNil: [ #(  ) ]) copyWith: socket.
	^ socket
]

{ #category : 'accessing' }
CwServerTestCase >> origin [

	^ 'http://127.0.0.1:{1}' format: { zinc serverSocket localPort }
]

{ #category : 'connecting' }
CwServerTestCase >> processes [
	"The processes of the library. None may be left behind."

	^ Process allInstances select: [ :each | each isTerminated not and: [ each name asString beginsWith: 'Cap''n Web' ] ]
]

{ #category : 'accessing' }
CwServerTestCase >> requestCount [

	^ requests size
]

{ #category : 'accessing' }
CwServerTestCase >> url [

	^ self origin , '/api'
]

{ #category : 'connecting' }
CwServerTestCase >> webSocketUrl [

	^ 'ws' , (self url allButFirst: 4)
]
