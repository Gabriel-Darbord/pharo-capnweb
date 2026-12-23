"
I start a server of Zinc on a free port of this machine for each test of my subclasses. `delegate` is the `CwServerDelegate` behind it, and `url` its address. `requests` are the ones that it got.
"
Class {
	#name : 'CwServerTestCase',
	#superclass : 'CwSessionTestCase',
	#instVars : [
		'zinc',
		'delegate',
		'requests'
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

	zinc ifNil: [ ^ self ].
	delegate close.
	zinc stop
]

{ #category : 'testing' }
CwServerTestCase >> isIdle [

	^ delegate sessions isEmpty
]

{ #category : 'accessing' }
CwServerTestCase >> origin [

	^ 'http://127.0.0.1:{1}' format: { zinc serverSocket localPort }
]

{ #category : 'accessing' }
CwServerTestCase >> requestCount [

	^ requests size
]

{ #category : 'accessing' }
CwServerTestCase >> url [

	^ self origin , '/api'
]
