Class {
	#name : 'CwServerDelegateTest',
	#superclass : 'CwServerTestCase',
	#category : 'CapnWeb-Tests-HTTP',
	#package : 'CapnWeb-Tests',
	#tag : 'HTTP'
}

{ #category : 'tests' }
CwServerDelegateTest >> post: aCollectionOfTexts [
	"Answer the messages that come back."

	^ self post: aCollectionOfTexts origin: nil
]

{ #category : 'tests' }
CwServerDelegateTest >> post: aCollectionOfTexts origin: aStringOrNil [

	| response |
	response := self responseTo: aCollectionOfTexts origin: aStringOrNil.
	self assert: response code equals: 200.
	^ (response contents ifNil: [ '' ]) splitOn: Character lf
]

{ #category : 'tests' }
CwServerDelegateTest >> responseTo: aCollectionOfTexts origin: aStringOrNil [

	| http |
	http := ZnClient new
		          url: self url;
		          beOneShot;
		          entity: (ZnEntity text: (String lf join: aCollectionOfTexts));
		          yourself.
	aStringOrNil ifNotNil: [ http headerAt: 'Origin' put: aStringOrNil ].
	http post.
	^ http response
]

{ #category : 'tests' }
CwServerDelegateTest >> testAttacks [
	"The same as in memory. A session that ends says why in the body of the answer. An empty body is no message at all."

	self connectTo: CwVault new options: self strictOptions.
	CwAttack all reject: [ :each | each messages asArray = #( '' ) ] thenDo: [ :each |
			| answers |
			answers := self post: each messages.
			self assert: (each isAnsweredBy: answers last) description: [
					'{1} got {2}' format: {
							(each name truncateTo: 100).
							(answers last truncateTo: 300) } ].
			answers do: [ :text | self deny: (text includesSubstring: 'swordfish') ] ].
	self assert: (CapnWeb batch: self url do: [ :main | main call: 'square' with: 3 ]) equals: 9
]

{ #category : 'tests' }
CwServerDelegateTest >> testBatchThatTakesTooLong [

	self connectTo: CwVault new options: (self strictOptions
			 limits: (CwLimits new
					  batchTimeout: 100 milliSeconds;
					  yourself);
			 yourself).
	self
		assert: (self post: { '["push",["pipeline",0,["hang"],[]]]'. '["pull",1]' }) last
		equals: '["abort",["error","Error","The batch took too long."]]'
]

{ #category : 'tests' }
CwServerDelegateTest >> testBrokenMainBlock [
	"The client learns nothing about the error, and the server hears of it."

	| heard response |
	delegate
		options: (CwOptions new
				 onInternalError: [ :error | heard := error messageText ];
				 yourself);
		mainFrom: [ self error: 'secret detail' ].
	response := self responseTo: #(  ) origin: nil.
	self assert: response code equals: 500.
	self assert: response contents equals: 'Internal error'.
	self assert: heard equals: 'secret detail'
]

{ #category : 'tests' }
CwServerDelegateTest >> testEmptyRequest [

	self assert: (self post: #(  )) asArray equals: #( '' )
]

{ #category : 'tests' }
CwServerDelegateTest >> testExampleOfTheProtocol [
	"What two peers of the JavaScript library say to each other for the same calls."

	self
		assertCollection: (self post: { '["push",["pipeline",0,["makeCounter"],[4]]]'. '["push",["pipeline",1,["increment"],[3]]]'.
				 '["push",["pipeline",0,["square"],[["pipeline",2]]]]'. '["push",["pipeline",0,["throwError"],[]]]'.
				 '["pull",4]'. '["pull",2]'. '["pull",3]' })
		hasSameElements: #( '["reject",4,["error","RangeError","test error"]]' '["resolve",2,7]' '["resolve",3,49]' )
]

{ #category : 'tests' }
CwServerDelegateTest >> testMainObjectForEachRequest [

	delegate mainFrom: [ :request | request headers at: 'Origin' ifAbsent: [ 'nobody' ] ].
	self assert: (self post: { '["push",["pipeline",0,[]]]'. '["pull",1]' }) asArray equals: { '["resolve",1,"nobody"]' }
]

{ #category : 'tests' }
CwServerDelegateTest >> testNoForm [

	| forms |
	forms := {
		         (ZnApplicationFormUrlEncodedEntity new
			          at: 'a' put: 'b';
			          yourself).
		         (ZnMultiPartFormDataEntity new
			          addPart: (ZnMimePart fieldName: 'a' value: 'b');
			          yourself) }.
	forms do: [ :form |
			| http |
			http := ZnClient new
				        url: self url;
				        entity: form;
				        beOneShot;
				        yourself.
			http post.
			self assert: http response code equals: 415 ]
]

{ #category : 'tests' }
CwServerDelegateTest >> testOnlyPost [

	| http |
	http := ZnClient new
		          url: self url;
		          beOneShot;
		          yourself.
	http get.
	self assert: http response code equals: 405.
	self assert: (http response headers at: 'Allow') equals: 'POST'
]

{ #category : 'tests' }
CwServerDelegateTest >> testOriginOfAnotherSite [

	| messages |
	messages := { '["push",["pipeline",0,["square"],[7]]]'. '["pull",1]' }.
	self assert: (self responseTo: messages origin: 'https://example.org') code equals: 403.
	self assert: (self responseTo: messages origin: 'null') code equals: 403.
	delegate allowOrigin: 'https://example.org'.
	self assert: (self responseTo: messages origin: 'https://example.org') contents equals: '["resolve",1,49]'.
	self assert: (self responseTo: messages origin: 'https://example.com') code equals: 403.
	delegate allowAnyOrigin.
	self
		assert: ((self responseTo: messages origin: 'https://example.com') headers at: 'Access-Control-Allow-Origin')
		equals: 'https://example.com'
]

{ #category : 'tests' }
CwServerDelegateTest >> testOriginOfTheSameSite [

	self
		assert: (self post: { '["push",["pipeline",0,["square"],[7]]]'. '["pull",1]' } origin: self origin) asArray
		equals: { '["resolve",1,49]' }
]

{ #category : 'tests' }
CwServerDelegateTest >> testSmallAddress [
	"The delegate can stand at one address of a larger server."

	| site |
	site := ZnDefaultServerDelegate new.
	site map: 'api' to: delegate.
	zinc delegate: site.
	self assert: (CapnWeb batch: self url do: [ :main | main call: 'square' with: 3 ]) equals: 9
]

{ #category : 'tests' }
CwServerDelegateTest >> testTooManyValues [
	"The limit holds for the text of a batch as well."

	| nulls |
	delegate options: (CwOptions new
			 limits: (CwLimits new
					  maxSteps: 1000;
					  yourself);
			 yourself).
	nulls := ',' join: (Array new: 2000 withAll: 'null').
	self
		assert: (self post: { ('["push",["pipeline",0,["echo"],[[[{1}]]]]]' format: { nulls }) }) asArray
		equals: #( '["abort",["error","Error","One message caused too much work."]]' )
]
