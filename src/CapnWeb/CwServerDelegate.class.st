"
I let a server of Zinc offer an object to other programs. I answer both kinds of sessions at the same address: a POST request is a whole session, and a WebSocket stays open.

	(ZnServer startOn: 8080) delegate: (CwServerDelegate main: Calculator new)

To serve pages too, give me one address of a `ZnDefaultServerDelegate`:

	delegate := ZnDefaultServerDelegate new.
	delegate map: 'api' to: (CwServerDelegate main: Calculator new).

`main:` offers the same object to everybody. `mainFrom:` takes a block that makes one for each session, from the `ZnRequest` that opens it. This is the place to look at a cookie or at a token.

A browser lets any page of the web send requests to me, even if I listen on this machine only. So I refuse a request whose `Origin` is another site, unless `allowOrigin:` names it. A program that is no browser sends no `Origin`, and is not refused.

`sessions` are the ones that are open now. The session of a POST request may stay open after the answer, until its last call is at its end. `close` ends them all.
"
Class {
	#name : 'CwServerDelegate',
	#superclass : 'Object',
	#instVars : [
		'mainBlock',
		'options',
		'sessions',
		'origins',
		'connectBlock'
	],
	#category : 'CapnWeb-HTTP',
	#package : 'CapnWeb',
	#tag : 'HTTP'
}

{ #category : 'instance creation' }
CwServerDelegate class >> main: anObject [
	"Answer a delegate that offers anObject to every session."

	^ self mainFrom: [ anObject ]
]

{ #category : 'instance creation' }
CwServerDelegate class >> mainFrom: aBlock [

	^ self new
		  mainFrom: aBlock;
		  yourself
]

{ #category : 'private' }
CwServerDelegate >> add: aCwSession [

	CwTurn do: [ sessions add: aCwSession ]
]

{ #category : 'options' }
CwServerDelegate >> allowAnyOrigin [
	"Let the pages of every site call me. Do this only if my main object gives everything to everybody anyway."

	origins := nil
]

{ #category : 'options' }
CwServerDelegate >> allowOrigin: aString [
	"Let the pages of another site call me, for example 'https://example.org'."

	origins add: aString asLowercase
]

{ #category : 'testing' }
CwServerDelegate >> allowsOriginOf: aZnRequest [
	"A page of the same address may always call me. A program that is no browser says nothing about its origin."

	| origin host |
	origins ifNil: [ ^ true ].
	origin := (aZnRequest headers at: 'Origin' ifAbsent: [ ^ true ]) asString asLowercase.
	host := (aZnRequest headers at: 'Host' ifAbsent: [ '' ]) asString asLowercase.
	^ origin = ('http://' , host) or: [ origin = ('https://' , host) or: [ origins includes: origin ] ]
]

{ #category : 'private' }
CwServerDelegate >> answerBatch: aZnRequest [

	| batch text |
	batch := CwBatchAnswer main: (mainBlock cull: aZnRequest) options: options.
	self add: batch session.
	[ text := batch answerTo: (batch textIn: aZnRequest entity) ] ifCurtailed: [ self end: batch session ].
	self finish: batch session.
	^ ZnResponse ok: (ZnEntity text: text)
]

{ #category : 'closing' }
CwServerDelegate >> close [
	"End all sessions that are open."

	self sessions do: [ :each | each close ]
]

{ #category : 'private' }
CwServerDelegate >> end: aCwSession [

	aCwSession closed: (CwError message: 'The connection is closed.').
	CwTurn do: [ sessions remove: aCwSession ifAbsent: [ ] ]
]

{ #category : 'private' }
CwServerDelegate >> finish: aCwSession [
	"The answer of a batch does not wait for a call whose result the client did not ask for. Such a call still goes on to its end, as it does in JavaScript, and has `batchTimeout` for it."

	(aCwSession isOpen not or: [ aCwSession waitUntilFinished: 0 seconds ]) ifTrue: [ ^ self end: aCwSession ].
	[ [ aCwSession waitUntilFinished: options limits batchTimeout ] ensure: [ self end: aCwSession ] ]
		forkAt: Processor activePriority
		named: 'Cap''n Web batch'
]

{ #category : 'handling' }
CwServerDelegate >> handleRequest: aZnRequest [
	"Answer the response for one request. An error here is one of the application, because a session keeps its own errors. The client learns nothing about it."

	| response |
	(self allowsOriginOf: aZnRequest) ifFalse: [ ^ self refuse: 403 because: 'This origin is not allowed.' ].
	response := [ self responseFor: aZnRequest ]
		            on: Error
		            do: [ :error |
				            options errorFrom: error.
				            self refuse: 500 because: 'Internal error' ].
	aZnRequest headers at: 'Origin' ifPresent: [ :origin |
			response headers
				at: 'Access-Control-Allow-Origin' put: origin asString;
				at: 'Vary' put: 'Origin' ].
	^ response
]

{ #category : 'initialization' }
CwServerDelegate >> initialize [

	super initialize.
	options := CwOptions new.
	sessions := IdentitySet new.
	origins := Set new.
	mainBlock := [ nil ].
	connectBlock := [ :client |  ]
]

{ #category : 'testing' }
CwServerDelegate >> isForm: aZnRequest [
	"Zinc has already taken a form apart, so that its text is lost. `curl` sends one unless it is told another type."

	^ aZnRequest hasEntity and: [
			  {
				  ZnMimeType applicationFormUrlEncoded.
				  ZnMimeType multiPartFormData } anySatisfy: [ :each | aZnRequest entity contentType matches: each ] ]
]

{ #category : 'accessing' }
CwServerDelegate >> mainFrom: aBlock [
	"aBlock answers the main object of a new session. It may take the ZnRequest that opens the session."

	mainBlock := aBlock
]

{ #category : 'private' }
CwServerDelegate >> openWebSocket: aZnRequest [
	"Answer the response that turns the connection into a WebSocket. Zinc runs the handler once it is sent."

	| main |
	main := mainBlock cull: aZnRequest.
	^ ZnWebSocketDelegate new
		  handler: [ :webSocket | self serve: main on: webSocket stream ];
		  webSocketResponseForRequest: aZnRequest
]

{ #category : 'accessing' }
CwServerDelegate >> options: aCwOptions [

	options := aCwOptions
]

{ #category : 'private' }
CwServerDelegate >> refuse: anInteger because: aString [

	| response |
	response := ZnResponse new
		            statusLine: (ZnStatusLine code: anInteger);
		            headers: ZnHeaders defaultResponseHeaders;
		            entity: (ZnEntity text: aString);
		            yourself.
	anInteger = 405 ifTrue: [ response headers at: 'Allow' put: 'POST' ].
	^ response
]

{ #category : 'handling' }
CwServerDelegate >> responseFor: aZnRequest [

	aZnRequest method = #POST ifTrue: [
			(self isForm: aZnRequest) ifTrue: [ ^ self refuse: 415 because: 'The body must be text, not a form.' ].
			^ self answerBatch: aZnRequest ].
	(ZnWebSocketDelegate new isValidWebSocketRequest: aZnRequest) ifTrue: [ ^ self openWebSocket: aZnRequest ].
	^ self refuse: 405 because: 'This endpoint only accepts POST requests.'
]

{ #category : 'private' }
CwServerDelegate >> serve: anObject on: aStream [

	| transport session |
	transport := CwWebSocketTransport serveOn: aStream main: anObject options: options.
	session := transport session.
	self add: session.
	[
		session run: [ connectBlock cull: session remoteMain ].
		transport run ] ensure: [ self end: session ]
]

{ #category : 'accessing' }
CwServerDelegate >> sessions [
	"Answer the sessions that are open now."

	^ CwTurn do: [ sessions asArray ]
]

{ #category : 'handling' }
CwServerDelegate >> value: aZnRequest [
	"A `ZnDefaultServerDelegate` treats me as a block."

	^ self handleRequest: aZnRequest
]

{ #category : 'accessing' }
CwServerDelegate >> whenConnected: aBlock [
	"Run aBlock when a WebSocket opened, with the stub of the main object of the client. This is a way to call the client before it calls me."

	connectBlock := aBlock
]
