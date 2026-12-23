"
I give two sessions of this image to my subclasses. `client` calls, and `server` exposes a `CwTestTarget`. `api` is the stub that the client has of it.

	self connectTo: anObject. ""another main object""
	self assert: (self wait: (api call: 'square' with: 3)) equals: 9.
	self assertNothingLeft

`assertNothingLeft` is what the JavaScript library calls `checkAllDisposed`: the tables of both sides hold only the main object.
"
Class {
	#name : 'CwSessionTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'server',
		'clientTransport',
		'serverTransport',
		'api',
		'target'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'asserting' }
CwSessionTestCase >> assertNothingLeft [

	self waitUntil: [
		client importCount = 1 and: [ server importCount = 1 and: [ client exportCount = 1 and: [ server exportCount = 1 ] ] ] ].
	self
		assert: {
				client importCount.
				client exportCount.
				server importCount.
				server exportCount }
		equals: #( 1 1 1 1 )
]

{ #category : 'running' }
CwSessionTestCase >> connectTo: anObject [

	self connectTo: anObject options: CwOptions new
]

{ #category : 'running' }
CwSessionTestCase >> connectTo: anObject options: aCwOptions [
	"Both sides take the options."

	| pair |
	self disconnect.
	pair := CwMemoryTransport pair.
	clientTransport := pair first.
	serverTransport := pair second.
	client := CwSession on: clientTransport main: nil options: aCwOptions.
	server := CwSession on: serverTransport main: anObject options: aCwOptions.
	clientTransport session: client.
	serverTransport session: server.
	target := anObject.
	api := client remoteMain
]

{ #category : 'running' }
CwSessionTestCase >> disconnect [

	client ifNotNil: [ client close ].
	server ifNotNil: [ server close ]
]

{ #category : 'testing' }
CwSessionTestCase >> isIdle [

	^ client isIdle and: [ server isIdle ]
]

{ #category : 'accessing' }
CwSessionTestCase >> messages [
	"Answer the texts that the client sent."

	^ clientTransport log asArray
]

{ #category : 'running' }
CwSessionTestCase >> setUp [

	super setUp.
	self connectTo: CwTestTarget new
]

{ #category : 'asserting' }
CwSessionTestCase >> should: aBlock fail: aString with: aRegexString [
	"aBlock must signal an error of the other side with that name, and a message in which the expression matches. Answer the error."

	| error |
	error := [
		         aBlock value.
		         nil ]
		         on: CwError
		         do: [ :each | each ].
	self assert: error isNotNil description: 'There was no error'.
	self assert: error name equals: aString.
	self assert: (aRegexString asRegex search: error messageText) description: [ 'The message is: ' , error messageText ].
	^ error
]

{ #category : 'running' }
CwSessionTestCase >> strictOptions [
	"Small limits, so that a test reaches them soon. The time is long enough for an ordinary call on a slow machine."

	^ CwOptions new
		  limits: (CwLimits new
				   maxReferences: 200;
				   maxWaitingCalls: 100;
				   maxSteps: 20000;
				   maxWaitingBytes: 1000000;
				   callTimeout: 1 second;
				   yourself);
		  onInternalError: [ :error |  ];
		  yourself
]

{ #category : 'running' }
CwSessionTestCase >> tearDown [
	"The last processes end on their own. The test runner would stop them in the middle."

	self disconnect.
	self waitUntil: [ self isIdle ].
	super tearDown
]

{ #category : 'waiting' }
CwSessionTestCase >> wait: aCwPromise [
	"No test may wait for ever."

	^ aCwPromise wait: 5 seconds
]

{ #category : 'waiting' }
CwSessionTestCase >> waitUntil: aBlock [
	"Let the other processes run until aBlock answers true, but not for ever."

	| end |
	end := Time millisecondClockValue + 5000.
	[ aBlock value or: [ Time millisecondClockValue > end ] ] whileFalse: [ 2 milliSeconds wait ]
]
