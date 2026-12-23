"
I am the server of Pharo for the checks against the JavaScript library. The scripts in `interop` need nothing else from Pharo.

	server := CwScenarioServer startOn: 8080.
	server stop

- `/api` gives a new `CwScenarioTarget` to each session. `/strict` does the same with low limits.
- `/watched` does the same for batches, and `/batches` answers what their sessions still held.
- `/stats` answers how many requests `/api` got, and the size of the tables of all sessions that are open.
- `/drop` cuts every connection, as when a cable is pulled out.
- `/run` plays scenarios as a client. The body holds the address of a server, and the scenarios.
- `/vectors` answers the texts of `CwReferenceVectors`, and `/scenarios` those of `CwScenarios`, so that a script can say whether they are still the same as in the JavaScript library.
- Every other address is the server of the tests of the reference, with a `CwTestTarget`.

I run only for these checks. `/run` calls any address that it is told, so I listen on this machine only.
"
Class {
	#name : 'CwScenarioServer',
	#superclass : 'Object',
	#instVars : [
		'zinc',
		'reference',
		'requests',
		'api',
		'strict',
		'watched'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'instance creation' }
CwScenarioServer class >> startOn: anInteger [

	^ self new
		  startOn: anInteger;
		  yourself
]

{ #category : 'accessing' }
CwScenarioServer >> address [

	^ '127.0.0.1:' , zinc serverSocket localPort printString
]

{ #category : 'handling' }
CwScenarioServer >> answer: anObject [

	^ ZnResponse ok: (ZnEntity json: (CwJsonWriter write: anObject))
]

{ #category : 'handling' }
CwScenarioServer >> drop [
	"Answer how many sessions there were. A batch has no connection to cut."

	| open |
	open := self sessions.
	open do: [ :each |
			(each transport isKindOf: CwBatch)
				ifTrue: [ each close ]
				ifFalse: [ each transport destroy ] ].
	^ open size
]

{ #category : 'handling' }
CwScenarioServer >> handle: aZnRequest [

	| path |
	path := aZnRequest url pathPrintString.
	path = '/api' ifTrue: [ ^ self handleApi: aZnRequest ].
	path = '/strict' ifTrue: [ ^ strict handleRequest: aZnRequest ].
	path = '/watched' ifTrue: [ ^ watched handleRequest: aZnRequest ].
	path = '/batches' ifTrue: [ ^ self answer: watched takeBatches ].
	path = '/stats' ifTrue: [ ^ self answer: self stats ].
	path = '/drop' ifTrue: [ ^ self answer: self drop ].
	path = '/run' ifTrue: [ ^ self answer: (self run: (CwJsonReader parse: aZnRequest contents)) ].
	path = '/vectors' ifTrue: [ ^ self answer: CwReferenceVectors texts ].
	path = '/scenarios' ifTrue: [ ^ self answer: CwScenarios texts ].
	^ reference handleRequest: aZnRequest
]

{ #category : 'handling' }
CwScenarioServer >> handleApi: aZnRequest [

	aZnRequest method = #POST ifTrue: [ requests := requests + 1 ].
	^ api handleRequest: aZnRequest
]

{ #category : 'initialization' }
CwScenarioServer >> initialize [

	super initialize.
	requests := 0.
	api := CwServerDelegate mainFrom: [ CwScenarioTarget new ].
	watched := CwWatchedDelegate mainFrom: [ CwScenarioTarget new ].
	strict := (CwServerDelegate mainFrom: [ CwScenarioTarget new ])
		          options: self strictOptions;
		          yourself.
	reference := (CwServerDelegate main: CwTestTarget new)
		             allowAnyOrigin;
		             yourself
]

{ #category : 'handling' }
CwScenarioServer >> run: aDictionary [

	^ CwScenarioPlayer play: (aDictionary at: 'scenarios') at: (aDictionary at: 'address')
]

{ #category : 'accessing' }
CwScenarioServer >> sessions [

	^ api sessions , watched sessions , strict sessions
]

{ #category : 'running' }
CwScenarioServer >> startOn: anInteger [
	"0 stands for any free port."

	zinc := ZnServer on: anInteger.
	zinc
		bindingAddress: NetNameResolver loopBackAddress;
		delegate: (ZnValueDelegate with: [ :request | self handle: request ]);
		start.
	[ zinc isListening ] whileFalse: [ 5 milliSeconds wait ]
]

{ #category : 'handling' }
CwScenarioServer >> stats [

	^ OrderedDictionary newFromPairs: {
			  'requests'.
			  requests.
			  'sessions'.
			  (self sessions collect: [ :each |
					   {
						   each importCount.
						   each exportCount } ]) }
]

{ #category : 'running' }
CwScenarioServer >> stop [

	self drop.
	reference close.
	zinc stop
]

{ #category : 'handling' }
CwScenarioServer >> strictErrorFor: aCwError [

	aCwError messageText = 'as it is' ifTrue: [ ^ aCwError ].
	aCwError messageText = 'to replace' ifTrue: [
			^ (CwError type: 'replaced')
				  propertyAt: 'code' put: 'E_REPLACED';
				  yourself ].
	aCwError properties removeKey: 'secret' ifAbsent: [ ].
	^ nil
]

{ #category : 'initialization' }
CwScenarioServer >> strictOptions [
	"`strict`, in `interop/server.mjs`, is the same in JavaScript."

	^ CwOptions new
		  limits: (CwLimits new
				   maxBigIntDigits: 4;
				   maxDepth: 8;
				   maxMessageSize: 300;
				   yourself);
		  onSendError: [ :error | self strictErrorFor: error ];
		  yourself
]
