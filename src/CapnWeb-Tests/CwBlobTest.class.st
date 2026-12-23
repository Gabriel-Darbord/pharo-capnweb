"
I test blobs, and requests and responses with a body, as the groups ""Blob over RPC"" and ""Fetch API types over RPC"" of the JavaScript library do.
"
Class {
	#name : 'CwBlobTest',
	#superclass : 'CwSessionTestCase',
	#category : 'CapnWeb-Tests-Streams',
	#package : 'CapnWeb-Tests',
	#tag : 'Streams'
}

{ #category : 'tests' }
CwBlobTest >> assertSurvives: aCwBlob [

	self assert: (self echo: aCwBlob) equals: aCwBlob.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> echo: aCwBlob [

	^ self wait: (api call: 'echoBlob' with: aCwBlob)
]

{ #category : 'tests' }
CwBlobTest >> testBytes [

	self assertSurvives: (CwBlob type: 'application/octet-stream' bytes: 'hello from blob' utf8Encoded)
]

{ #category : 'tests' }
CwBlobTest >> testEmpty [

	self assertSurvives: (CwBlob type: 'application/octet-stream' bytes: #[  ])
]

{ #category : 'tests' }
CwBlobTest >> testEveryByte [

	self assertSurvives: (CwBlob bytes: ((0 to: 255) collect: [ :each | each ] as: ByteArray))
]

{ #category : 'tests' }
CwBlobTest >> testHeaders [

	| headers |
	headers := CwHeaders new
		           at: 'Content-Type' put: 'text/html';
		           at: 'X-Server' put: 'test';
		           yourself.
	self connectTo: [ headers ].
	self assert: ((self wait: api value) at: 'content-type') equals: 'text/html'.
	self connectTo: [ :given :name | given at: name ].
	self assert: (self wait: (api value: headers value: 'x-server')) equals: 'test'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testInObject [

	| result blob |
	blob := CwBlob type: 'text/plain' bytes: 'file content' utf8Encoded.
	self connectTo: [
			{
				('name' -> 'test.txt').
				('blob' -> blob).
				('size' -> 12) } asDictionary ].
	result := self wait: api value.
	self assert: (result at: 'name') equals: 'test.txt'.
	self assert: (result at: 'blob') equals: blob.
	self assert: (result at: 'size') equals: 12.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testLarge [

	self assertSurvives:
		(CwBlob type: 'application/octet-stream' bytes: ((0 to: 1024 * 1024 - 1) collect: [ :each | each \\ 256 ] as: ByteArray))
]

{ #category : 'tests' }
CwBlobTest >> testLocalStub [

	| blob |
	blob := CwBlob type: 'text/plain' bytes: 'loopback content' utf8Encoded.
	(CwStub on: CwTestTarget new) releaseAfter: [ :stub | self assert: (stub call: 'echoBlob' with: blob) wait equals: blob ].
	self assertEmpty: self messages
]

{ #category : 'tests' }
CwBlobTest >> testMessages [

	self connectTo: [ :blob | 'ok' ].
	self wait: (api value: (CwBlob type: 'text/plain' bytes: 'hello' utf8Encoded)).
	self assertNothingLeft.
	self
		assert: (self messages first: 5) asArray
		equals: #( '["pipe"]' '["push",["pipeline",0,[],[["blob","text/plain",["readable",1]]]]]'
			   '["pull",2]' '["stream",["pipeline",1,["write"],[["bytes","aGVsbG8"]]]]'
			   '["stream",["pipeline",1,["close"],[]]]' )
]

{ #category : 'tests' }
CwBlobTest >> testNoType [

	self assertSurvives: (CwBlob bytes: 'untyped content' utf8Encoded)
]

{ #category : 'tests' }
CwBlobTest >> testReleaseUnread [

	| result |
	self connectTo: [ CwBlob bytes: #[ 1 2 3 ] ].
	result := api value.
	self assert: (self wait: result) size equals: 3.
	result release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testRequest [

	| request answer |
	request := (CwRequest url: 'http://test.com/path')
		           method: 'PUT';
		           headerAt: 'X-Custom' put: 'hello';
		           body: 'request body';
		           yourself.
	self connectTo: [ :given |
			{
				given url asString.
				given method.
				given text.
				(given headers at: 'x-custom') } ].
	self assert: (self wait: (api value: request)) equals: #( 'http://test.com/path' 'PUT' 'request body' 'hello' ).
	self assertNothingLeft.
	self connectTo: [ request ].
	answer := api value.
	self assert: (self wait: answer) text equals: 'request body'.
	answer release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testRequestThroughPromise [

	| pending |
	self connectTo: [ :given | given text ].
	pending := CwPromise do: [
			           5 milliSeconds wait.
			           api dup ].
	self
		assert: (self wait: (pending value: ((CwRequest url: 'http://test.com/')
						   method: 'POST';
						   body: (CwReadableStream on: 'deferred' readStream);
						   yourself)))
		equals: 'deferred'.
	pending release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testRequestWithSignal [
	"There is nothing in Pharo that a signal could stop."

	self
		should: [ CapnWeb deserialize: '["request","http://example.com/",{"signal":["export",-1]}]' ]
		fail: 'TypeError'
		with: 'signal'
]

{ #category : 'tests' }
CwBlobTest >> testRequestWithoutBody [

	self connectTo: [ :given |
			{
				given method.
				given body } ].
	self assert: (self wait: (api value: (CwRequest url: 'http://example.com/'))) equals: #( 'GET' nil ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testResponse [

	| response answer |
	response := CwResponse new
		            status: 404;
		            statusText: 'Not Found';
		            headerAt: 'X-Custom' put: 'value';
		            body: 'response body';
		            yourself.
	self connectTo: [ :given |
			{
				given status.
				given statusText.
				given text.
				(given headers at: 'x-custom') } ].
	self assert: (self wait: (api value: response)) equals: #( 404 'Not Found' 'response body' 'value' ).
	self assertNothingLeft.
	self connectTo: [ response ].
	answer := api value.
	self assert: (self wait: answer) text equals: 'response body'.
	answer release.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testResponseWithoutBody [

	self connectTo: [ :given |
			{
				given status.
				given body } ].
	self
		assert: (self wait: (api value: (CwResponse new
						   status: 204;
						   yourself)))
		equals: #( 204 nil ).
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testSeveralArguments [

	self connectTo: [ :a :b |
			String streamContents: [ :out |
					out
						nextPutAll: a utf8Decoded;
						nextPut: $|;
						nextPutAll: b utf8Decoded ] ].
	self
		assert: (self wait:
				 (api
					  value: (CwBlob type: 'text/plain' bytes: 'hello' utf8Encoded)
					  value: (CwBlob type: 'text/plain' bytes: 'world' utf8Encoded)))
		equals: 'hello|world'.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testSeveralResults [

	| blobs |
	blobs := #( 'first' 'second' 'third' ) collect: [ :each | CwBlob type: 'text/plain' bytes: each utf8Encoded ].
	self connectTo: [ blobs ].
	self assert: (self wait: api value) equals: blobs.
	self assertNothingLeft
]

{ #category : 'tests' }
CwBlobTest >> testType [

	| echo |
	echo := self echo: (CwBlob type: 'text/html; charset=utf-8' bytes: '<h1>hello</h1>' utf8Encoded).
	self assert: echo type equals: 'text/html; charset=utf-8'.
	self assert: echo utf8Decoded equals: '<h1>hello</h1>'
]

{ #category : 'tests' }
CwBlobTest >> testUnfinished [
	"The blob ends with an error, so the call that takes it never starts."

	| hasRun |
	hasRun := false.
	self connectTo: [ :blob | hasRun := true ] options: (CwOptions new
			 onInternalError: [ :error |  ];
			 yourself).
	clientTransport send: '["pipe"]'.
	clientTransport send: '["push",["pipeline",0,[],[["blob","",["readable",1]]]]]'.
	clientTransport send: '["stream",["pipeline",1,["write"],["text"]]]'.
	self waitUntil: [ server importCount = 1 ].
	self deny: hasRun
]
