"
I play a scenario as a client of Pharo, and write down what I see. `Player`, in `interop/client.mjs`, does the same in Node.

	CwScenarioPlayer play: CwScenarios all at: '127.0.0.1:8081'

A scenario is JSON: `interop/scenarios.mjs` holds them all, and explains the steps. The pragma `scenarioStep:` gives the method that does a step, and `scenarioForm:` the one that builds the value for which a form such as `{""$counter"": 4}` stands.

`address` is the host and port of a server, one of Node or a `CwScenarioServer`. `over` is `batch` or `websocket`. `variables` keeps what the steps named, `logs` what the blocks of a scenario heard, `gates` the names of the streams that may go on, and `records` what is compared in the end.
"
Class {
	#name : 'CwScenarioPlayer',
	#superclass : 'Object',
	#instVars : [
		'address',
		'over',
		'scenario',
		'variables',
		'logs',
		'records',
		'sessions',
		'raw',
		'gates'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'playing' }
CwScenarioPlayer class >> play: aCollection at: aString [
	"Play the scenarios against the server at aString. Answer what each one did, under its name and the way it went."

	| outcomes |
	outcomes := OrderedDictionary new.
	aCollection do: [ :scenario |
			(scenario at: 'over') do: [ :over |
					outcomes
						at: ('{1} ({2})' format: {
									 (scenario at: 'name').
									 over })
						put: (self play: scenario over: over at: aString) ] ].
	^ outcomes
]

{ #category : 'playing' }
CwScenarioPlayer class >> play: aDictionary over: aString at: anotherString [

	^ self new
		  scenario: aDictionary over: aString address: anotherString;
		  outcome
]

{ #category : 'private' }
CwScenarioPlayer class >> selectorAt: aString marked: aSelector [
	"Answer the selector of the method whose pragma aSelector gives it that name."

	^ ((Pragma allNamed: aSelector in: self) detect: [ :each | each arguments first = aString ]) methodSelector
]

{ #category : 'accessing' }
CwScenarioPlayer >> at: aPath [
	"Answer what a path such as `user.friends.0` leads to. In a stub every name is a string, as in JavaScript."

	| names |
	names := aPath splitOn: $..
	^ names allButFirst inject: (variables at: names first) into: [ :value :name | self read: name from: value ]
]

{ #category : 'forms' }
CwScenarioPlayer >> build: anObject [
	"Answer the value for which a form stands. A key with a dollar sign names one of my methods."

	anObject isArray ifTrue: [ ^ anObject collect: [ :each | self build: each ] ].
	anObject isDictionary ifFalse: [ ^ anObject ].
	(anObject isNotEmpty and: [ anObject keys first beginsWith: '$' ]) ifFalse: [ ^ anObject collect: [ :each | self build: each ] ].
	^ self perform: (self class selectorAt: anObject keys first allButFirst marked: #scenarioForm:) with: anObject
]

{ #category : 'forms' }
CwScenarioPlayer >> buildAdopt: aDictionary [
	"JavaScript makes a new promise out of the one at the path. In Pharo a promise is used as it is."

	<scenarioForm: 'adopt'>
	^ self at: (aDictionary at: '$adopt')
]

{ #category : 'forms' }
CwScenarioPlayer >> buildBigBlob: aDictionary [

	<scenarioForm: 'bigBlob'>
	^ CwBlob type: 'application/octet-stream' bytes: (self bytes: (aDictionary at: '$bigBlob'))
]

{ #category : 'forms' }
CwScenarioPlayer >> buildBlob: aDictionary [

	<scenarioForm: 'blob'>
	^ CwBlob type: (aDictionary at: 'type') bytes: (aDictionary at: '$blob') utf8Encoded
]

{ #category : 'forms' }
CwScenarioPlayer >> buildBytes: aDictionary [

	<scenarioForm: 'bytes'>
	^ self bytes: (aDictionary at: '$bytes')
]

{ #category : 'forms' }
CwScenarioPlayer >> buildCall: aDictionary [

	<scenarioForm: 'call'>
	| parts |
	parts := aDictionary at: '$call'.
	^ self call: parts first with: parts allButFirst
]

{ #category : 'forms' }
CwScenarioPlayer >> buildCounter: aDictionary [

	<scenarioForm: 'counter'>
	^ (CwScenarioCounter from: (aDictionary at: '$counter'))
		  whenGone: [ (self logAt: (aDictionary at: 'log')) add: 'released' ];
		  yourself
]

{ #category : 'forms' }
CwScenarioPlayer >> buildCycle: aDictionary [

	<scenarioForm: 'cycle'>
	| cycle |
	cycle := OrderedDictionary new.
	^ cycle
		  at: 'self' put: cycle;
		  yourself
]

{ #category : 'forms' }
CwScenarioPlayer >> buildDup: aDictionary [

	<scenarioForm: 'dup'>
	^ (self at: (aDictionary at: '$dup')) dup
]

{ #category : 'forms' }
CwScenarioPlayer >> buildForward: aDictionary [

	<scenarioForm: 'forward'>
	^ [ :value | (self at: (aDictionary at: '$forward')) value: value ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildGated: aDictionary [

	<scenarioForm: 'gated'>
	| count |
	count := 0.
	^ CwWritableStream
		  do: [ :chunk |
				  self waitUntil: [ gates includes: (aDictionary at: 'gate') ].
				  count := count + 1.
				  count = (aDictionary at: 'failAt' ifAbsent: [ nil ]) ifTrue: [ CwError signal: 'Write failed' ] ]
		  whenClosed: [ (self logAt: (aDictionary at: '$gated')) add: count ]
		  whenAborted: [ :error |  ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildIncrement: aDictionary [

	<scenarioForm: 'increment'>
	^ [ :number | number + 1 ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildLog: aDictionary [

	<scenarioForm: 'log'>
	^ [ :value |
		  (self logAt: (aDictionary at: '$log')) add: value.
		  aDictionary at: 'answer' ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildMap: aDictionary [

	<scenarioForm: 'map'>
	^ CwMap withAll: ((aDictionary at: '$map') collect: [ :each | (self build: each first) -> (self build: each second) ])
]

{ #category : 'forms' }
CwScenarioPlayer >> buildMapped: aDictionary [

	<scenarioForm: 'mapped'>
	| parts |
	parts := aDictionary at: '$mapped'.
	^ (self at: parts first) map: [ :element |
			  variables at: parts second put: element.
			  self build: parts third ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildNested: aDictionary [
	"The third part is a message, where `$` marks the place of the one inside."

	<scenarioForm: 'nested'>
	| parts |
	parts := aDictionary at: '$nested'.
	^ (1 to: parts first) inject: parts second into: [ :value :each | self fill: parts third with: value ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildReadable: aDictionary [

	<scenarioForm: 'readable'>
	| chunks |
	chunks := self build: (aDictionary at: '$readable').
	^ CwReadableStream chunksFrom: (Generator on: [ :out |
				   chunks do: [ :each | out nextPut: each ].
				   aDictionary at: 'error' ifPresent: [ :message | CwError signal: message ] ])
]

{ #category : 'forms' }
CwScenarioPlayer >> buildReference: aDictionary [

	<scenarioForm: ''>
	^ self at: (aDictionary at: '$')
]

{ #category : 'forms' }
CwScenarioPlayer >> buildReject: aDictionary [

	<scenarioForm: 'reject'>
	^ CwError signal: (aDictionary at: '$reject')
]

{ #category : 'forms' }
CwScenarioPlayer >> buildRepeat: aDictionary [

	<scenarioForm: 'repeat'>
	^ String
		  new: (aDictionary at: '$repeat') second
		  streamContents: [ :out |
		  (aDictionary at: '$repeat') second timesRepeat: [ out nextPutAll: (aDictionary at: '$repeat') first ] ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildRequest: aDictionary [

	<scenarioForm: 'request'>
	^ (self fill: (CwRequest url: (aDictionary at: '$request')) from: aDictionary)
		  method: (aDictionary at: 'method');
		  yourself
]

{ #category : 'forms' }
CwScenarioPlayer >> buildResponse: aDictionary [

	<scenarioForm: 'response'>
	^ (self fill: CwResponse new from: aDictionary)
		  status: (aDictionary at: '$response');
		  statusText: (aDictionary at: 'statusText' ifAbsent: [ '' ]);
		  yourself
]

{ #category : 'forms' }
CwScenarioPlayer >> buildSame: aDictionary [

	<scenarioForm: 'same'>
	^ [ :value | self describe: value ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildSet: aDictionary [

	<scenarioForm: 'set'>
	^ CwSet withAll: (self build: (aDictionary at: '$set'))
]

{ #category : 'forms' }
CwScenarioPlayer >> buildSlow: aDictionary [

	<scenarioForm: 'slow'>
	^ [ :number |
		  (aDictionary at: '$slow') milliSeconds wait.
		  number * 2 ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildStub: aDictionary [

	<scenarioForm: 'stub'>
	^ CwStub on: (self build: (aDictionary at: '$stub'))
]

{ #category : 'forms' }
CwScenarioPlayer >> buildTaking: aDictionary [
	"Each chunk holds a counter, which belongs to the one who reads it."

	<scenarioForm: 'taking'>
	| log |
	log := self logAt: (aDictionary at: '$taking').
	^ CwWritableStream
		  do: [ :chunk |
				  | count |
				  count := (chunk first call: 'increment' with: 1) wait.
				  chunk first release.
				  count = (aDictionary at: 'failAt' ifAbsent: [ nil ]) ifTrue: [ CwError signal: 'Write failed' ].
				  log add: count ]
		  whenClosed: [ log add: 'closed' ]
		  whenAborted: [ :error |  ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildThrow: aDictionary [

	<scenarioForm: 'throw'>
	^ [ CwError typeError: (aDictionary at: '$throw') ]
]

{ #category : 'forms' }
CwScenarioPlayer >> buildUnsendable: aDictionary [

	<scenarioForm: 'unsendable'>
	^ Object new
]

{ #category : 'forms' }
CwScenarioPlayer >> buildWire: aDictionary [

	<scenarioForm: 'wire'>
	^ CapnWeb deserialize: (CwJsonWriter write: (aDictionary at: '$wire'))
]

{ #category : 'forms' }
CwScenarioPlayer >> buildWritable: aDictionary [

	<scenarioForm: 'writable'>
	| log |
	log := self logAt: (aDictionary at: '$writable').
	^ CwWritableStream
		  do: [ :chunk |
				  chunk = (aDictionary at: 'failAt' ifAbsent: [ nil ]) ifTrue: [ CwError signal: 'Write failed' ].
				  aDictionary at: 'slow' ifPresent: [ :time | time milliSeconds wait ].
				  log add: chunk ]
		  whenClosed: [ log add: 'closed' ]
		  whenAborted: [ :error | log add: 'aborted: ' , error messageText ]
]

{ #category : 'forms' }
CwScenarioPlayer >> bytes: anInteger [

	^ (0 to: anInteger - 1) collect: [ :each | each \\ 256 ] as: ByteArray
]

{ #category : 'forms' }
CwScenarioPlayer >> call: aPath with: anArray [

	| arguments |
	arguments := anArray collect: [ :each | self build: each ].
	(aPath includes: $.) ifFalse: [ ^ (self at: aPath) valueWithArguments: arguments ].
	^ (self at: (aPath copyUpToLast: $.)) call: (aPath copyAfterLast: $.) withArguments: arguments
]

{ #category : 'private' }
CwScenarioPlayer >> chunksOf: aPath [

	^ Array streamContents: [ :out |
			  [ (self at: aPath) do: [ :each | out nextPut: (self describe: each) ] ]
				  on: CwError
				  do: [ :error | out nextPut: (self describe: error) ] ]
]

{ #category : 'private' }
CwScenarioPlayer >> describe: anObject [

	^ (CwScenarioDescriber for: CwNoSession new) visit: anObject
]

{ #category : 'testing' }
CwScenarioPlayer >> describes: aCollection [
	"Answer whether I wrote down the same."

	^ (CwJsonWriter write: records asArray) = (CwJsonWriter write: aCollection asArray)
]

{ #category : 'playing' }
CwScenarioPlayer >> failure: aString [

	self get: '/drop'.
	^ OrderedDictionary newFromPairs: {
			  'failure'.
			  aString }
]

{ #category : 'private' }
CwScenarioPlayer >> fetchAll: anArray [
	"Ask for all of them before waiting for one: a batch goes out only once."

	^ anArray collect: [ :each |
			  (self at: each)
				  fetch;
				  yourself ]
]

{ #category : 'forms' }
CwScenarioPlayer >> fill: aCwMessageBody from: aDictionary [

	aDictionary
		at: 'headers'
		ifPresent: [ :headers | headers keysAndValuesDo: [ :name :value | aCwMessageBody headerAt: name put: value ] ].
	aDictionary at: 'body' ifPresent: [ :body | aCwMessageBody body: body ].
	^ aCwMessageBody
]

{ #category : 'forms' }
CwScenarioPlayer >> fill: anObject with: aValue [

	anObject = '$' ifTrue: [ ^ aValue ].
	^ anObject isArray
		  ifTrue: [ anObject collect: [ :each | self fill: each with: aValue ] ]
		  ifFalse: [ anObject ]
]

{ #category : 'private' }
CwScenarioPlayer >> get: aString [

	^ ZnClient new
		  beOneShot;
		  get: 'http://' , address , aString
]

{ #category : 'initialization' }
CwScenarioPlayer >> initialize [

	super initialize.
	variables := Dictionary new.
	logs := Dictionary new.
	raw := Dictionary new.
	gates := Set new.
	records := OrderedCollection new.
	sessions := OrderedCollection new
]

{ #category : 'private' }
CwScenarioPlayer >> isEnding [

	^ scenario at: 'ends' ifAbsent: [ false ]
]

{ #category : 'accessing' }
CwScenarioPlayer >> logAt: aString [

	^ logs at: aString ifAbsentPut: [ OrderedCollection new ]
]

{ #category : 'private' }
CwScenarioPlayer >> open: aString on: aPath [

	| session |
	session := (CwWatchedTransport connectTo: 'ws://' , address , aPath main: nil options: CwOptions new) session.
	sessions add: session.
	variables at: aString put: session remoteMain
]

{ #category : 'playing' }
CwScenarioPlayer >> outcome [
	"Answer what happened. A scenario that fails or hangs says so, and leaves nothing for the next one to find."

	^ [ [ self play ] valueWithin: 3 seconds onTimeout: [ self failure: 'The scenario did not end' ] ]
		  on: Error
		  do: [ :error | self failure: error description ]
]

{ #category : 'private' }
CwScenarioPlayer >> outcomeWith: anInteger tables: aDictionary [

	^ OrderedDictionary newFromPairs: {
			  'records'.
			  records asArray.
			  'requests'.
			  anInteger.
			  'tables'.
			  aDictionary }
]

{ #category : 'playing' }
CwScenarioPlayer >> play [

	| before outcome tables |
	over = 'batch' ifTrue: [ ^ self playBatch ].
	before := self stats at: 'requests'.
	self playSession.
	self isEnding
		ifTrue: [ 30 milliSeconds wait ]
		ifFalse: [ self waitUntil: [ self tablesAreEmpty ] ].
	tables := self tables.
	self isEnding ifTrue: [ tables removeKey: 'client' ].
	outcome := self outcomeWith: (self stats at: 'requests') - before tables: tables.
	sessions do: [ :each | each remoteMain release ].
	self waitUntil: [ (self stats at: 'sessions') isEmpty ].
	^ outcome
]

{ #category : 'playing' }
CwScenarioPlayer >> playBatch [
	"Once as a program does it, and once more where both sides show their tables."

	| before requests watcher tables |
	before := self stats at: 'requests'.
	CapnWeb batch: 'http://' , address , '/api' do: [ :api | self playStepsWith: api ].
	requests := (self stats at: 'requests') - before.
	watcher := self class new scenario: scenario over: over address: address.
	tables := watcher playWatchedBatch.
	(watcher describes: records) ifFalse: [ CwError signal: 'The watched batch is not the same' ].
	^ self outcomeWith: requests tables: tables
]

{ #category : 'playing' }
CwScenarioPlayer >> playSession [

	self open: 'api' on: '/api'.
	[ self playSteps ] ensure: [ raw do: [ :each | each close ] ]
]

{ #category : 'playing' }
CwScenarioPlayer >> playSteps [

	(scenario at: 'steps') do: [ :step |
		self perform: (self class selectorAt: step first marked: #scenarioStep:) with: step allButFirst ]
]

{ #category : 'playing' }
CwScenarioPlayer >> playStepsWith: aCwStub [

	variables at: 'api' put: aCwStub.
	self playSteps.
	^ nil
]

{ #category : 'playing' }
CwScenarioPlayer >> playWatchedBatch [
	"Answer the tables: mine when all is over, and those of the server when its answer went out and at the end."

	| request batches |
	request := CwBatchRequest to: 'http://' , address , '/watched' options: CwOptions new.
	request valueOf: [ :api | self playStepsWith: api ].
	self waitUntil: [ (self stats at: 'sessions') isEmpty ].
	batches := CwJsonReader parse: (self get: '/batches').
	^ OrderedDictionary newFromPairs: {
			  'client'.
			  { (self tablesOf: request session) }.
			  'server'.
			  (batches collect: [ :each | each at: 'answered' ]).
			  'ended'.
			  (batches collect: [ :each | each at: 'ended' ]) }
]

{ #category : 'accessing' }
CwScenarioPlayer >> read: aString from: anObject [

	(anObject isKindOf: CwStub) ifTrue: [ ^ anObject / aString ].
	^ anObject at: (anObject isDictionary
			   ifTrue: [ aString ]
			   ifFalse: [ aString asInteger + 1 ])
]

{ #category : 'initialization' }
CwScenarioPlayer >> scenario: aDictionary over: aString address: anotherString [

	scenario := aDictionary.
	over := aString.
	address := anotherString
]

{ #category : 'private' }
CwScenarioPlayer >> stats [

	^ CwJsonReader parse: (self get: '/stats')
]

{ #category : 'steps' }
CwScenarioPlayer >> stepCall: anArray [
	"What cannot be sent is an error here and now. The promise keeps it for the scenario."

	<scenarioStep: 'call'>
	variables at: anArray first put: ([ self call: anArray second with: (anArray allButFirst: 2) ]
			 on: CwError
			 do: [ :error | CwPromise do: [ error copy signal ] ])
]

{ #category : 'steps' }
CwScenarioPlayer >> stepClosed: anArray [

	<scenarioStep: 'closed'>
	| connection |
	connection := raw at: anArray first.
	self waitUntil: [ connection end isNotNil ].
	records add: connection end
]

{ #category : 'steps' }
CwScenarioPlayer >> stepConnect: anArray [

	<scenarioStep: 'connect'>
	self open: anArray first on: (anArray at: 2 ifAbsent: [ '/api' ])
]

{ #category : 'steps' }
CwScenarioPlayer >> stepDefer: anArray [

	<scenarioStep: 'defer'>
	variables at: anArray first put: (CwPromise do: [
				 anArray third milliSeconds wait.
				 self build: anArray second ])
]

{ #category : 'steps' }
CwScenarioPlayer >> stepDrop: anArray [

	<scenarioStep: 'drop'>
	self get: '/drop'
]

{ #category : 'steps' }
CwScenarioPlayer >> stepDup: anArray [

	<scenarioStep: 'dup'>
	variables at: anArray first put: (self at: anArray second) dup
]

{ #category : 'steps' }
CwScenarioPlayer >> stepEnd: anArray [

	<scenarioStep: 'end'>
	records add: (self chunksOf: anArray first) last
]

{ #category : 'steps' }
CwScenarioPlayer >> stepFails: anArray [

	<scenarioStep: 'fails'>
	records addAll: ((self fetchAll: anArray) collect: [ :each |
				 [
					 {
						 'succeeds'.
						 (self describe: each wait) } ]
					 on: CwError
					 do: [ :error |
							 {
								 'fails'.
								 error name } ] ])
]

{ #category : 'steps' }
CwScenarioPlayer >> stepHeard: anArray [

	<scenarioStep: 'heard'>
	| log |
	log := self logAt: anArray first.
	self waitUntil: [ log size >= anArray second ].
	records add: (log collect: [ :each | self describe: each ] as: Array)
]

{ #category : 'steps' }
CwScenarioPlayer >> stepNext: anArray [

	<scenarioStep: 'next'>
	variables at: anArray first put: (self at: anArray second) next
]

{ #category : 'steps' }
CwScenarioPlayer >> stepOnBroken: anArray [

	<scenarioStep: 'onBroken'>
	(self at: anArray first) onBroken: [ :error |
			(self logAt: anArray second) add: error messageText.
			(anArray at: 3 ifAbsent: [ nil ]) ifNotNil: [ :name | (self at: name) release ] ]
]

{ #category : 'steps' }
CwScenarioPlayer >> stepOpenGate: anArray [

	<scenarioStep: 'openGate'>
	gates add: anArray first
]

{ #category : 'steps' }
CwScenarioPlayer >> stepOpenRaw: anArray [

	<scenarioStep: 'openRaw'>
	raw at: anArray first put: (CwRawConnection to: 'ws://' , address , (anArray at: 2 ifAbsent: [ '/api' ]))
]

{ #category : 'steps' }
CwScenarioPlayer >> stepPause: anArray [

	<scenarioStep: 'pause'>
	anArray first milliSeconds wait
]

{ #category : 'steps' }
CwScenarioPlayer >> stepRead: anArray [

	<scenarioStep: 'read'>
	records add: (self chunksOf: anArray first)
]

{ #category : 'steps' }
CwScenarioPlayer >> stepReceive: anArray [

	<scenarioStep: 'receive'>
	records add: ((raw at: anArray first) next: anArray second)
]

{ #category : 'steps' }
CwScenarioPlayer >> stepRefused: anArray [

	<scenarioStep: 'refused'>
	| message |
	message := ((raw at: anArray first) next: 1) first.
	records add: {
			message first.
			(message second at: 2) }
]

{ #category : 'steps' }
CwScenarioPlayer >> stepRelease: anArray [

	<scenarioStep: 'release'>
	anArray do: [ :each | (self at: each) release ]
]

{ #category : 'steps' }
CwScenarioPlayer >> stepSend: anArray [

	<scenarioStep: 'send'>
	anArray allButFirst do: [ :each |
			| message |
			message := self build: each.
			(raw at: anArray first) send: (message isString
					 ifTrue: [ message ]
					 ifFalse: [ CwJsonWriter write: message ]) ]
]

{ #category : 'steps' }
CwScenarioPlayer >> stepSent: anArray [

	<scenarioStep: 'sent'>
	records add: (sessions last transport sent: anArray first)
]

{ #category : 'steps' }
CwScenarioPlayer >> stepSet: anArray [

	<scenarioStep: 'set'>
	variables at: anArray first put: (self build: anArray second)
]

{ #category : 'steps' }
CwScenarioPlayer >> stepSettled: anArray [

	<scenarioStep: 'settled'>
	| log |
	log := self logAt: anArray second.
	(self at: anArray first)
		onSuccessDo: [ :value | log add: value ];
		onFailureDo: [ :error | log add: error messageText ]
]

{ #category : 'steps' }
CwScenarioPlayer >> stepStatus: anArray [

	<scenarioStep: 'status'>
	| client |
	client := ZnClient new.
	client
		beOneShot;
		url: 'http://' , address , '/api';
		method: anArray first asSymbol;
		execute.
	records add: client response code
]

{ #category : 'steps' }
CwScenarioPlayer >> stepValue: anArray [

	<scenarioStep: 'value'>
	variables at: anArray first put: (self at: anArray second) wait
]

{ #category : 'steps' }
CwScenarioPlayer >> stepWait: anArray [

	<scenarioStep: 'wait'>
	records addAll: ((self fetchAll: anArray) collect: [ :each |
				 self describe: ([ each wait ]
						  on: CwError
						  do: [ :error | error ]) ])
]

{ #category : 'private' }
CwScenarioPlayer >> tables [

	^ OrderedDictionary newFromPairs: {
			  'client'.
			  (sessions collect: [ :each | self tablesOf: each ] as: Array).
			  'server'.
			  (self stats at: 'sessions') }
]

{ #category : 'private' }
CwScenarioPlayer >> tablesAreEmpty [
	"Only the main objects are left, and each session has two sides."

	| tables |
	tables := self tables.
	^ (tables at: 'client') size = (tables at: 'server') size and: [
		  tables allSatisfy: [ :side | side allSatisfy: [ :each | each = #( 1 1 ) ] ] ]
]

{ #category : 'private' }
CwScenarioPlayer >> tablesOf: aCwSession [

	^ {
		  aCwSession importCount.
		  aCwSession exportCount }
]

{ #category : 'private' }
CwScenarioPlayer >> waitUntil: aBlock [

	| end |
	end := DateAndTime now + 1 second.
	[ aBlock value or: [ DateAndTime now > end ] ] whileFalse: [ 3 milliSeconds wait ]
]
