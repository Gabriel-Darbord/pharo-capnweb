"
I am the client of a session that lasts for one HTTP request. `CapnWeb batch:do:` makes me.

	CapnWeb batch: 'http://localhost:8080/api' do: [ :api |
		| user |
		user := api call: 'getUser' with: 42.
		api call: 'friendsOf' with: user / 'id' ]

I send the request when somebody waits for a result, or when the block is over. There is only one request: what is called after it fails with ""Batch RPC request ended."".

A process of its own sends the request, so that who waits can stop waiting. `finished` is settled when the answer was read, or when there was none.
"
Class {
	#name : 'CwBatchRequest',
	#superclass : 'CwBatch',
	#instVars : [
		'url',
		'options',
		'finished'
	],
	#category : 'CapnWeb-HTTP',
	#package : 'CapnWeb',
	#tag : 'HTTP'
}

{ #category : 'instance creation' }
CwBatchRequest class >> to: aUrl options: aCwOptions [

	^ self new
		  url: aUrl options: aCwOptions;
		  yourself
]

{ #category : 'private' }
CwBatchRequest >> endError [

	^ CwError message: 'Batch RPC request ended.'
]

{ #category : 'private' }
CwBatchRequest >> exchange: aString [
	"This is the whole life of the process that sends the request."

	[
		[ self read: (self postSafely: aString) ]
			on: CwError
			do: [ :error | self failWith: error ] ] ifCurtailed: [ self failWith: self endError ]
]

{ #category : 'private' }
CwBatchRequest >> failWith: aCwError [

	session closed: aCwError.
	finished reject: aCwError
]

{ #category : 'accessing' }
CwBatchRequest >> finished [

	^ finished
]

{ #category : 'sending' }
CwBatchRequest >> flush [
	"Send the request, unless I did so before or have nothing to say. The streams in it must be at their end first."

	| text |
	isCollecting ifFalse: [ ^ self ].
	(session whenDrained wait: options limits batchTimeout) ifFalse: [
		session closed: (CwError message: 'The streams of the batch took too long.') ].
	CwTurn do: [ isCollecting ifTrue: [ text := self takeText ] ].
	text ifNil: [ ^ self ].
	session isOpen ifFalse: [ ^ finished reject: session abortReason ].
	text ifEmpty: [ ^ self read: '' ].
	[ self exchange: text ] forkAt: Processor activePriority named: 'Cap''n Web batch'
]

{ #category : 'initialization' }
CwBatchRequest >> initialize [

	super initialize.
	finished := CwDeferred new
]

{ #category : 'private' }
CwBatchRequest >> post: aString [
	"Answer the text that the server sends back."

	| client |
	client := ZnClient new.
	^ [
		  client
			  url: url;
			  timeout: options limits batchTimeout asMilliSeconds / 1000;
			  numberOfRetries: 0;
			  enforceHttpSuccess: false;
			  maximumEntitySize: options limits maxWaitingBytes;
			  entity: (ZnEntity text: aString).
		  options headers keysAndValuesDo: [ :key :value | client headerAt: key put: value ].
		  client post.
		  self textOf: client response ] ensure: [ client close ]
]

{ #category : 'private' }
CwBatchRequest >> postSafely: aString [
	"Every failure of the network becomes an error of mine."

	^ [ self post: aString ]
		  on: Error - CwError
		  do: [ :error | CwError signal: 'RPC request failed: ' , error description ]
]

{ #category : 'private' }
CwBatchRequest >> read: aString [
	"The server may call an object of this side and wait for nothing. Such a call still runs, although its result goes nowhere."

	| end |
	end := self endError.
	(self messagesIn: aString) do: [ :each | session receive: each ].
	session inputEnded: end.
	session isOpen ifTrue: [ session waitUntilIdle: options limits batchTimeout ].
	session closed: end.
	session abortReason == end
		ifTrue: [ finished resolve: self ]
		ifFalse: [ finished reject: session abortReason ]
]

{ #category : 'private' }
CwBatchRequest >> textOf: aZnResponse [

	aZnResponse isSuccess ifFalse: [
			CwError signal: ('RPC request failed: {1} {2}' format: {
						 aZnResponse code.
						 aZnResponse statusLine reason }) ].
	^ self textIn: aZnResponse entity
]

{ #category : 'initialization' }
CwBatchRequest >> url: aUrl options: aCwOptions [

	url := aUrl asZnUrl.
	options := aCwOptions.
	session := CwSession on: self main: nil options: aCwOptions
]

{ #category : 'running' }
CwBatchRequest >> valueOf: aBlock [
	"Run aBlock with the main object of the server, send the request, and answer the value of aBlock with its results in it. If aBlock fails before it waits for anything, no request goes out."

	^ [
		  | value |
		  value := aBlock value: session remoteMain.
		  CwResultReader fetch: value.
		  isCollecting ifTrue: [ self waitForAnswer ].
		  CwResultReader resultsIn: value ] ensure: [ session close ]
]

{ #category : 'private' }
CwBatchRequest >> waitForAnswer [
	"If there is no answer, say so even if nobody asked for a result."

	self flush.
	finished wait: nil.
	finished isRejected ifTrue: [ finished value copy signal ]
]
