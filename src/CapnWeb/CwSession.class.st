"
I am one conversation with another program, in both directions. I keep two tables: `exports`, what the other side may call here, and `imports`, what this side uses over there.

	session := CwSession on: transport main: anObject options: CwOptions new.
	session remoteMain call: 'hello'.
	session receive: '[""push"",[""pipeline"",0,[""hello""],[]]]'

Both sides give numbers. A call that I receive gets the next positive number in `exports`, without a word about it, because the caller counts in the same way: that is how it can use a result before it is there. An object that I send gets the next negative one. The number 0 is the main object of each side.

I know nothing about HTTP or WebSocket. `transport` takes the texts that I write with `send:`, and hears with `abort:` that I am finished. It gives me what arrives with `receive:`, one message at a time, and says with `closed:` that nothing more will come.

`foreignImportCount` is how many entries of `imports` are objects of the other side, and `writeCount` how many are writes to a stream. All others are results that this side waits for.

`waitingAnswers` counts the results that the other side asked for and did not get yet. When I end, for whatever reason, both tables are emptied, every promise that still waits fails with `abortReason`, and every object is released.
"
Class {
	#name : 'CwSession',
	#superclass : 'Object',
	#instVars : [
		'transport',
		'options',
		'executor',
		'exports',
		'imports',
		'nextExportId',
		'nextPushId',
		'nextImportId',
		'foreignImportCount',
		'waitingAnswers',
		'whenDrained',
		'brokenCallbacks',
		'abortReason',
		'isAborting',
		'remoteMain',
		'inputEnd',
		'pumps',
		'holding',
		'writeCount'
	],
	#classInstVars : [
		'receivers'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'class initialization' }
CwSession class >> initialize [
	"Forget the table when I am loaded again."

	receivers := nil
]

{ #category : 'instance creation' }
CwSession class >> on: aTransport main: anObject options: aCwOptions [
	"Answer a session that exposes anObject to the other side. nil exposes nothing."

	^ self new
		  transport: aTransport;
		  options: aCwOptions;
		  main: anObject;
		  yourself
]

{ #category : 'accessing' }
CwSession class >> receivers [
	"The message that handles each kind of message, by its name on the wire."

	^ receivers ifNil: [
			  receivers := Dictionary newFromPairs:
				               #( 'push' #receivePush: 'pull' #receivePull: 'resolve' #receiveResolve: 'reject' #receiveReject:
				                  'release' #receiveRelease: 'stream' #receiveStream: 'pipe' #receivePipe: 'abort' #receiveAbort: ) ]
]

{ #category : 'ending' }
CwSession >> abort: aCwError [
	"End the session because something is wrong, and tell the other side."

	CwTurn for: executor do: [
			(abortReason isNil and: [ isAborting not ]) ifTrue: [
					isAborting := true.
					self sendAbort: aCwError.
					self endWith: aCwError ] ]
]

{ #category : 'accessing' }
CwSession >> abortReason [
	"Answer the error with which I ended, or nil."

	^ abortReason
]

{ #category : 'references' }
CwSession >> addCallback: aCwBrokenCallback [
	"One that comes back from a promise of mine has its place already."

	aCwBrokenCallback session: self.
	(brokenCallbacks includes: aCwBrokenCallback) ifFalse: [ brokenCallbacks add: aCwBrokenCallback ]
]

{ #category : 'private' }
CwSession >> addExport: aCwExport at: anInteger [

	exports size > self limits maxReferences ifTrue: [
			aCwExport hook release.
			self signalTooManyReferences ].
	exports at: anInteger put: aCwExport
]

{ #category : 'private' }
CwSession >> addForeignImport: anInteger [

	foreignImportCount >= self limits maxReferences ifTrue: [ self signalTooManyReferences ].
	foreignImportCount := foreignImportCount + 1.
	^ imports at: anInteger put: (CwImport session: self id: anInteger)
]

{ #category : 'calling' }
CwSession >> addImport [
	"The other side gives the same number to what I just sent."

	| import |
	import := CwImport session: self id: nextImportId.
	imports at: nextImportId put: import.
	nextImportId := nextImportId + 1.
	^ import
]

{ #category : 'receiving' }
CwSession >> addPush: anArray [

	| export |
	anArray size < 2 ifTrue: [ self refuseMessage: anArray ].
	export := CwExport hook: (CwValueHook payload: (self read: anArray second)).
	export holding: holding.
	^ self addPushed: export
]

{ #category : 'receiving' }
CwSession >> addPushed: aCwExport [
	"Both sides count these numbers, so nobody has to tell the other one."

	self addExport: aCwExport at: nextPushId.
	nextPushId := nextPushId + 1.
	^ aCwExport
]

{ #category : 'private' }
CwSession >> answer: aCwExport at: anInteger with: aCwPayload [
	"If the result cannot be sent, the other side gets the error instead."

	(exports at: anInteger ifAbsent: [ nil ]) == aCwExport ifTrue: [
			[
				self send: {
						'resolve'.
						anInteger.
						((CwSerializer for: self) write: aCwPayload value) } ]
				on: CwError
				do: [ :error | self sendError: error for: anInteger ] ].
	self answered: aCwExport at: anInteger
]

{ #category : 'private' }
CwSession >> answer: aCwExport at: anInteger withError: aCwError [

	(exports at: anInteger ifAbsent: [ nil ]) == aCwExport ifTrue: [ self sendError: aCwError for: anInteger ].
	self answered: aCwExport at: anInteger
]

{ #category : 'answering' }
CwSession >> answered: aCwExport at: anInteger [

	(aCwExport isReleasedWhenSent and: [ exports includesKey: anInteger ]) ifTrue: [ self releaseExport: anInteger count: 1 ].
	waitingAnswers := waitingAnswers - 1.
	self checkDrained
]

{ #category : 'calling' }
CwSession >> callImport: anInteger path: anArray with: aCwPayload [
	"Call something of the other side, and answer a hook for the result."

	| arguments |
	abortReason ifNotNil: [ abortReason copy signal ].
	self checkRoom.
	arguments := ((CwSerializer for: self) write: aCwPayload value) first.
	self send: {
			'push'.
			{
				'pipeline'.
				anInteger.
				anArray.
				arguments } }.
	aCwPayload release.
	^ self nextResult
]

{ #category : 'ending' }
CwSession >> checkDrained [

	(waitingAnswers = 0 and: [ pumps isEmpty ]) ifFalse: [ ^ self ].
	whenDrained ifNotNil: [ whenDrained resolve: self ]
]

{ #category : 'private' }
CwSession >> checkForeignId: anInteger [
	"The other side counts its objects downwards from -1. I count its answers upwards from 1."

	abortReason ifNotNil: [ abortReason copy signal ].
	anInteger < 0 ifFalse: [ CwError typeError: 'An exported object cannot have the number ' , anInteger asString ]
]

{ #category : 'private' }
CwSession >> checkRoom [
	"The results that I wait for take memory too. A write to a stream does not count here, because the window of the stream bounds how many there are."

	imports size - 1 - foreignImportCount - writeCount >= self limits maxReferences ifTrue: [ self signalTooManyReferences ]
]

{ #category : 'private' }
CwSession >> checkSizeOf: aString [
	"JavaScript counts a character beyond 16rFFFF as two. Only a wide string can have one."

	| size |
	size := aString size.
	(aString isWideString and: [ size * 2 > self limits maxMessageSize ]) ifTrue: [
		size := size + (aString count: [ :each | each asInteger > 16rFFFF ]) ].
	size > self limits maxMessageSize ifTrue: [
		CwError typeError: ('Incoming message exceeds maximum size of {1} UTF-16 code units.' format: { self limits maxMessageSize }) ]
]

{ #category : 'streams' }
CwSession >> claimPipe: anInteger [
	"Answer the pipe with that number, for the one who reads it."

	^ (exports at: anInteger ifPresent: [ :export | export claimPipe ] ifAbsent: [ nil ]) ifNil: [
		  CwError signal: ('Export {1} is not a pipe or its readable end was already consumed.' format: { anInteger }) ]
]

{ #category : 'ending' }
CwSession >> close [
	"End the session because this side is done with it."

	self endWith: (CwError message: 'RPC session was shut down by disposing the main stub')
]

{ #category : 'ending' }
CwSession >> closed: aCwError [
	"The transport lost the other side."

	self endWith: aCwError
]

{ #category : 'ending' }
CwSession >> endWith: aCwError [
	"Forget everything, on both sides of the tables. The order is that of the JavaScript library: first the blocks that want to know, then the promises that wait, then the objects of this side. An error in one step does not keep the others from their turn."

	CwTurn for: executor do: [
			| held waiting |
			abortReason ifNil: [
					isAborting := true.
					abortReason := aCwError.
					whenDrained ifNotNil: [ whenDrained reject: aCwError ].
					CwTurn attempt: [ transport abort: aCwError ].
					brokenCallbacks do: [ :each | CwTurn attempt: [ each fire: aCwError ] ].
					brokenCallbacks := OrderedCollection new.
					pumps do: [ :each | CwTurn attempt: [ each stop ] ].
					pumps removeAll.
					waiting := imports values.
					held := exports values.
					imports removeAll.
					exports removeAll.
					foreignImportCount := 0.
					writeCount := 0.
					waiting do: [ :each | CwTurn attempt: [ each failWith: aCwError ] ].
					held do: [ :each | CwTurn attempt: [ each endWith: aCwError ] ].
					executor close ] ]
]

{ #category : 'streams' }
CwSession >> errorFrom: anException [

	^ executor errorFrom: anException
]

{ #category : 'exporting' }
CwSession >> errorToSend: aCwError [

	^ options errorToSend: aCwError
]

{ #category : 'exporting' }
CwSession >> exportAt: anInteger [
	"Answer the hook that the other side means by anInteger."

	^ (exports at: anInteger ifAbsent: [ CwError signal: 'no such entry on exports table: ' , anInteger asString ]) hook
]

{ #category : 'accessing' }
CwSession >> exportCount [
	"Answer how many entries the other side holds here. The main object is one."

	^ exports size
]

{ #category : 'exporting' }
CwSession >> exportPromise: aCwHook [
	"The result follows without being asked for."

	| id |
	id := self exportStub: aCwHook.
	self sendAnswerFor: id.
	^ id
]

{ #category : 'exporting' }
CwSession >> exportStub: aCwHook [
	"Give a number to an object that goes out, and answer it. The hook is mine from now on.

	The same object gets a new number each time. The protocol allows to use one again, but the JavaScript library gives it back only once."

	| id |
	abortReason ifNotNil: [
			aCwHook release.
			abortReason copy signal ].
	id := nextExportId.
	self addExport: (CwExport hook: aCwHook) at: id.
	nextExportId := id - 1.
	^ id
]

{ #category : 'private' }
CwSession >> expressionForError: aCwError [

	^ (CwSerializer for: self) write: (CwErrorCopier new copy: aCwError) value
]

{ #category : 'sending' }
CwSession >> flush [
	"Somebody waits for an answer."

	transport flush
]

{ #category : 'references' }
CwSession >> forgetCallbacks: aCollection [

	isAborting ifFalse: [ brokenCallbacks removeAllFoundIn: aCollection ]
]

{ #category : 'calling' }
CwSession >> getImport: anInteger path: anArray [

	abortReason ifNotNil: [ ^ CwErrorHook error: abortReason ].
	self checkRoom.
	self send: {
			'push'.
			{
				'pipeline'.
				anInteger.
				anArray } }.
	^ self nextResult
]

{ #category : 'private' }
CwSession >> handle: anObject [

	| receiver |
	anObject isArray ifFalse: [ self refuseMessage: anObject ].
	receiver := self class receivers at: (anObject at: 1 ifAbsent: [ nil ]) ifAbsent: [ self refuseMessage: anObject ].
	self perform: receiver with: anObject
]

{ #category : 'receiving' }
CwSession >> handle: anObject steps: anInteger size: anotherInteger [
	"To read the message was work already. Its memory counts as long as something needs a part of it."

	executor messageArrived.
	holding := executor newHolding.
	holding retain.
	[
		self spend: anInteger.
		holding add: anotherInteger.
		self handle: anObject ] ensure: [
			holding release.
			holding := nil ]
]

{ #category : 'accessing' }
CwSession >> holding [
	"What counts the memory of the message that I handle now."

	^ holding
]

{ #category : 'private' }
CwSession >> idIn: anArray [

	| id |
	id := anArray at: 2 ifAbsent: [ nil ].
	^ id isInteger
		  ifTrue: [ id ]
		  ifFalse: [ self refuseMessage: anArray ]
]

{ #category : 'accessing' }
CwSession >> importCount [
	"Answer how many entries this side holds over there. The main object is one."

	^ imports size
]

{ #category : 'exporting' }
CwSession >> importIdOf: aCwHook [
	"Answer the number under which the other side knows aCwHook already, or nil."

	^ aCwHook importIdFor: self
]

{ #category : 'importing' }
CwSession >> importPromise: anInteger [
	"The other side sent me a result that it does not have yet. It will follow."

	self checkForeignId: anInteger.
	(imports includesKey: anInteger) ifTrue: [
		CwError signal: 'Bug in RPC system: The peer sent a promise reusing an existing export ID.' ].
	^ CwImportHook on: ((self addForeignImport: anInteger)
			   bePromise;
			   bePulled;
			   yourself)
]

{ #category : 'importing' }
CwSession >> importStub: anInteger [
	"The other side sent me one of its objects. Answer a hook for it."

	self checkForeignId: anInteger.
	imports at: anInteger ifPresent: [ :import |
			import remoteCountAdded.
			^ CwImportHook on: import ].
	^ CwImportHook on: (self addForeignImport: anInteger)
]

{ #category : 'initialization' }
CwSession >> initialize [

	super initialize.
	exports := Dictionary new.
	imports := Dictionary new.
	pumps := OrderedCollection new.
	nextExportId := -1.
	nextPushId := 1.
	nextImportId := 1.
	foreignImportCount := 0.
	writeCount := 0.
	waitingAnswers := 0.
	isAborting := false.
	brokenCallbacks := OrderedCollection new.
	self options: CwOptions new
]

{ #category : 'accessing' }
CwSession >> inputEnd [
	"Answer the error for who waits for a result that cannot come any more, or nil."

	^ inputEnd
]

{ #category : 'ending' }
CwSession >> inputEnded: aCwError [
	"The other side sends nothing more, but still reads. So a result of its side never comes, and no chunk of a stream: who waits for one gets aCwError."

	CwTurn for: executor do: [
			inputEnd := aCwError.
			imports valuesDo: [ :each | each inputEnded: aCwError ].
			exports valuesDo: [ :each | each inputEnded: aCwError ] ]
]

{ #category : 'testing' }
CwSession >> isIdle [
	"Answer whether no call of the other side runs, or waits for its turn."

	^ executor isIdle
]

{ #category : 'testing' }
CwSession >> isOpen [

	^ abortReason isNil
]

{ #category : 'accessing' }
CwSession >> limits [

	^ options limits
]

{ #category : 'initialization' }
CwSession >> main: anObject [

	| hook import |
	hook := anObject
		        ifNil: [ CwErrorHook error: (CwError message: 'This connection has no main object.') ]
		        ifNotNil: [ (CwPayload copying: anObject) asHook ].
	exports at: 0 put: (CwExport hook: hook).
	import := CwImport session: self id: 0.
	imports at: 0 put: import.
	remoteMain := CwStub hook: (CwMainHook on: import)
]

{ #category : 'calling' }
CwSession >> mapImport: anInteger path: anArray captures: aCwPayload instructions: anotherArray [
	"Let the other side follow the instructions, and answer a hook for the result."

	abortReason ifNotNil: [ abortReason copy signal ].
	self checkRoom.
	self send: {
			'push'.
			{
				'remap'.
				anInteger.
				anArray.
				((CwSerializer for: self) writeCaptures: aCwPayload hooks).
				anotherArray } }.
	aCwPayload release.
	^ self nextResult
]

{ #category : 'references' }
CwSession >> moveCallbacks: aCollection to: aCwHook [

	aCollection do: [ :each |
			each session: nil.
			aCwHook whenBroken: each.
			each session == self ifFalse: [ brokenCallbacks remove: each ifAbsent: [ ] ] ]
]

{ #category : 'streams' }
CwSession >> newFlow [

	^ transport newFlow
]

{ #category : 'calling' }
CwSession >> nextResult [
	"Answer a hook for the result of the call that I just sent."

	^ CwImportHook on: (self addImport
			   bePromise;
			   yourself)
]

{ #category : 'initialization' }
CwSession >> options: aCwOptions [

	options := aCwOptions.
	executor := CwExecutor options: aCwOptions.
	executor whenOverflow: [ :error | CwTurn later: [ self abort: error ] for: executor ]
]

{ #category : 'calling' }
CwSession >> pullImport: anInteger [

	self send: {
			'pull'.
			anInteger }
]

{ #category : 'streams' }
CwSession >> pumpEnded: aCwPump [

	CwTurn for: executor do: [
			pumps remove: aCwPump ifAbsent: [ ].
			self checkDrained ]
]

{ #category : 'streams' }
CwSession >> pumpFor: aCwReadableStream [
	"Open a pipe to the other side for a stream of this one. The pump starts when the message with the number of the pipe is ready."

	| pump |
	abortReason ifNotNil: [ abortReason copy signal ].
	self checkRoom.
	aCwReadableStream start.
	self send: #( 'pipe' ).
	pump := CwPump
		        session: self
		        id: nextImportId
		        stream: aCwReadableStream
		        writer: (CwWritableStream hook: (CwImportHook on: self addImport)).
	^ pumps add: pump
]

{ #category : 'private' }
CwSession >> read: anExpression [

	^ (CwDeserializer for: self) read: anExpression
]

{ #category : 'private' }
CwSession >> readError: anExpression [
	"JavaScript can throw any value. Here it must be an error."

	| payload |
	payload := self read: anExpression.
	payload release.
	^ (payload value isKindOf: CwError)
		  ifTrue: [ payload value ]
		  ifFalse: [
				  (CwError message: payload value asString)
					  propertyAt: 'value' put: payload value;
					  yourself ]
]

{ #category : 'receiving' }
CwSession >> receive: aString [
	"Handle one message. A wrong one ends the session, and nothing else: no error leaves me. To read the text may take a while, so this happens before the turn, and does not stop the other sessions."

	[
		| reader message |
		reader := CwJsonReader on: aString limits: self limits.
		message := CwLongWork
			           on: aString size
			           do: [
					           self checkSizeOf: aString.
					           reader read ].
		CwTurn
			for: executor
			do: [ abortReason ifNil: [ self handle: message steps: reader steps size: (reader size max: aString size) ] ] ]
		on: Error
		do: [ :error | self abort: (self errorFrom: error) ]
]

{ #category : 'receiving' }
CwSession >> receiveAbort: anArray [
	"`['abort', expression]`: the other side ended the session."

	anArray size < 2 ifTrue: [ self refuseMessage: anArray ].
	self endWith: (self readError: anArray second)
]

{ #category : 'receiving' }
CwSession >> receivePipe: anArray [
	"`['pipe']`: the other side wants to write a stream, and says later who reads it."

	| pipe |
	pipe := CwPipe new.
	self addPushed: ((CwExport hook: (CwWritableHook on: pipe))
			 pipe: pipe;
			 yourself)
]

{ #category : 'receiving' }
CwSession >> receivePull: anArray [
	"`['pull', id]`: the other side wants the result with that number."

	self sendAnswerFor: (self idIn: anArray)
]

{ #category : 'receiving' }
CwSession >> receivePush: anArray [
	"`['push', expression]`: a call, whose result gets the next number."

	self addPush: anArray
]

{ #category : 'receiving' }
CwSession >> receiveReject: anArray [
	"`['reject', id, expression]`: the call failed. The error keeps the memory of its message."

	| id error |
	id := self idIn: anArray.
	anArray size < 3 ifTrue: [ self refuseMessage: anArray ].
	error := self readError: anArray third.
	imports at: id ifPresent: [ :import |
			import resolveWith: ((CwErrorHook error: error)
					 holding: holding;
					 yourself) ]
]

{ #category : 'receiving' }
CwSession >> receiveRelease: anArray [
	"`['release', id, count]`: the other side gives a number back, as many times as it got it."

	| id count |
	id := self idIn: anArray.
	count := anArray at: 3 ifAbsent: [ nil ].
	(count isInteger and: [ count > 0 ]) ifFalse: [ self refuseMessage: anArray ].
	self releaseExport: id count: count
]

{ #category : 'receiving' }
CwSession >> receiveResolve: anArray [
	"`['resolve', id, expression]`: a result. The expression must be read even if nobody wants it any more, to give back the references in it."

	| id hook |
	id := self idIn: anArray.
	anArray size < 3 ifTrue: [ self refuseMessage: anArray ].
	hook := CwValueHook payload: (self read: anArray third).
	imports at: id ifPresent: [ :import | import resolveWith: hook ] ifAbsent: [ hook release ]
]

{ #category : 'receiving' }
CwSession >> receiveStream: anArray [
	"`['stream', expression]`: a call as `push` makes it, but its result goes out by itself, and then its number is free."

	| id |
	id := nextPushId.
	(self addPush: anArray) beReleasedWhenSent.
	self sendAnswerFor: id
]

{ #category : 'private' }
CwSession >> refuseMessage: anObject [

	CwError signal: 'bad RPC message: ' , (CwJsonWriter beginningOf: anObject)
]

{ #category : 'exporting' }
CwSession >> releaseExport: anInteger count: aCount [

	| export |
	export := exports at: anInteger ifAbsent: [ CwError signal: 'no such export ID: ' , anInteger asString ].
	export count < aCount ifTrue: [
			CwError signal: ('refcount would go negative: {1} < {2}' format: {
						 export count.
						 aCount }) ].
	export count = aCount ifTrue: [ exports removeKey: anInteger ].
	export giveBack: aCount
]

{ #category : 'calling' }
CwSession >> releaseImport: anInteger count: aCount [
	"If the count is 0, I was the number of a write, and the other side forgot it by itself."

	imports removeKey: anInteger ifAbsent: [ ^ self ].
	anInteger < 0 ifTrue: [ foreignImportCount := foreignImportCount - 1 ].
	aCount = 0 ifTrue: [
			writeCount := writeCount - 1.
			^ self ].
	self send: {
			'release'.
			anInteger.
			aCount }
]

{ #category : 'accessing' }
CwSession >> remoteMain [
	"Answer the stub for the main object of the other side. To release it is to end the session."

	^ remoteMain
]

{ #category : 'calling' }
CwSession >> run: aBlock [
	"Run a block of the application among the calls of the other side, when it is its turn."

	CwTurn for: executor do: [ executor run: aBlock ]
]

{ #category : 'sending' }
CwSession >> send: anArray [
	"Send one message, and answer its length."

	| text |
	abortReason ifNotNil: [ ^ 0 ].
	text := CwJsonWriter write: anArray.
	transport send: text.
	^ text size
]

{ #category : 'private' }
CwSession >> sendAbort: aCwError [
	"The last message may fail. The session ends anyway."

	[
		self send: {
				'abort'.
				(self expressionForError: aCwError) } ]
		on: Error
		do: [ :error |  ]
]

{ #category : 'answering' }
CwSession >> sendAnswerFor: anInteger [
	"Send the result with that number as soon as it is there. Once is enough."

	| export |
	export := exports at: anInteger ifAbsent: [ CwError signal: 'no such export ID: ' , anInteger asString ].
	export isPulled ifTrue: [ ^ self ].
	export bePulled.
	waitingAnswers := waitingAnswers + 1.
	self wait: export hook toAnswer: export at: anInteger
]

{ #category : 'private' }
CwSession >> sendError: aCwError for: anInteger [

	self send: {
			'reject'.
			anInteger.
			(self expressionForError: aCwError) }
]

{ #category : 'private' }
CwSession >> signalTooManyReferences [

	CwError signal: ('More than {1} references are held.' format: { self limits maxReferences })
]

{ #category : 'accessing' }
CwSession >> spend: anInteger [
	"Count work that the message causes which I handle now."

	executor spend: anInteger
]

{ #category : 'streams' }
CwSession >> streamImport: anInteger path: anArray with: aCwPayload [
	"Call a method of a stream of the other side, and answer a `CwWrite`."

	| arguments size hook result |
	abortReason ifNotNil: [ abortReason copy signal ].
	arguments := ((CwSerializer for: self) write: aCwPayload value) first.
	size := self send: {
			        'stream'.
			        {
				        'pipeline'.
				        anInteger.
				        anArray.
				        arguments } }.
	aCwPayload release.
	writeCount := writeCount + 1.
	hook := CwImportHook on: (self addImport
			         beReleasedByPeer;
			         yourself).
	result := hook pull.
	result whenSettled: [ hook release ].
	^ CwWrite result: result size: size
]

{ #category : 'accessing' }
CwSession >> transport [
	"What carries my messages."

	^ transport
]

{ #category : 'initialization' }
CwSession >> transport: anObject [

	transport := anObject
]

{ #category : 'exporting' }
CwSession >> unexport: aCollection [
	"The message with these numbers was never sent."

	aCollection do: [ :each | (exports includesKey: each) ifTrue: [ self releaseExport: each count: 1 ] ]
]

{ #category : 'private' }
CwSession >> wait: aCwHook toAnswer: aCwExport at: anInteger [
	"If the result is nothing but another promise, the other side learns nothing from it. So wait for that one instead."

	aCwHook pull
		whenResolved: [ :payload |
				[
					CwTurn hop.
					payload promiseHook
						ifNil: [ self answer: aCwExport at: anInteger with: payload ]
						ifNotNil: [ :next | self wait: next toAnswer: aCwExport at: anInteger ] ]
					on: CwError
					do: [ :error | self answer: aCwExport at: anInteger withError: error ] ]
		whenRejected: [ :error | self answer: aCwExport at: anInteger withError: error ]
]

{ #category : 'ending' }
CwSession >> waitUntilFinished: aDuration [
	"Wait until every call of the other side is at its end, and answer whether that is so."

	^ executor waitUntil: [ executor hasFinished ] atMost: aDuration
]

{ #category : 'ending' }
CwSession >> waitUntilIdle: aDuration [
	"Wait until every call of the other side had its turn, and answer whether that is so. One that waits for a result had it."

	^ executor waitUntil: [ executor isIdle ] atMost: aDuration
]

{ #category : 'ending' }
CwSession >> whenDrained [
	"Answer a deferred that has a result once the other side got every result that it asked for, and the end of every stream."

	^ CwTurn do: [
			  whenDrained ifNil: [ whenDrained := CwDeferred new ].
			  self checkDrained.
			  abortReason ifNotNil: [ whenDrained reject: abortReason ].
			  whenDrained ]
]
