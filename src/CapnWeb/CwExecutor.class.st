"
I run the code of the application for one session: the methods that the other side calls, and the blocks that it calls back.

I run one call at a time, in the order in which they came, each one in a process of its own. So two calls of one peer never run at the same time, as in JavaScript. A call that waits for a promise lets the next one start, and goes on when it is its turn again. Two sessions have two executors, and run at the same time.

	executor
		perform: [ CwPayload copying: (counter increment: 1) ]
		then: [ :payload | deferred resolve: payload ]
		failing: [ :error | deferred reject: error ]

The first block runs outside of a turn, and answers a `CwPayload`. The two others run in a turn.

`options` say how long a call may take, and how many may wait. `overflowBlock` is told when the other side asks for too much. `steps` counts the work that the current message caused in the library, and `heldSize` the memory that waits for the other side.

A process that is none of mine can wait with `waitUntil:atMost:` until my calls are done. `nextStep` wakes it up.

`CwExecutor default` runs what belongs to no session, without any limit.
"
Class {
	#name : 'CwExecutor',
	#superclass : 'Object',
	#instVars : [
		'queue',
		'running',
		'waitingCount',
		'overflowBlock',
		'isClosed',
		'options',
		'steps',
		'heldSize',
		'nextStep'
	],
	#classInstVars : [
		'default'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'accessing' }
CwExecutor class >> default [

	^ default ifNil: [ default := self unlimited ]
]

{ #category : 'accessing' }
CwExecutor class >> options: aCwOptions [

	^ self new
		  options: aCwOptions;
		  yourself
]

{ #category : 'accessing' }
CwExecutor class >> unlimited [
	"For code of this side, which nobody else can start."

	^ self options: (CwOptions new
			   limits: CwLimits unlimited;
			   yourself)
]

{ #category : 'counting' }
CwExecutor >> callAdded [
	"Count a call that waits for something: its turn, or a result that is not there yet."

	waitingCount >= self limits maxWaitingCalls ifTrue: [
		self overflow: ('More than {1} calls wait.' format: { self limits maxWaitingCalls }) ].
	waitingCount := waitingCount + 1
]

{ #category : 'counting' }
CwExecutor >> callEnded [

	waitingCount := waitingCount - 1.
	self stepDone
]

{ #category : 'accessing' }
CwExecutor >> callTimeout [
	"How long a call may take, or nil."

	^ self limits callTimeout
]

{ #category : 'closing' }
CwExecutor >> close [
	"Start no call any more. One that runs already goes on to its end."

	| dropped |
	isClosed := true.
	dropped := queue select: [ :each | each isDroppable ].
	queue removeAll: dropped.
	dropped do: [ :each | each failWith: self closedError ]
]

{ #category : 'private' }
CwExecutor >> closedError [

	^ CwError message: 'The session ended before the call started.'
]

{ #category : 'errors' }
CwExecutor >> errorFrom: anException [

	^ options errorFrom: anException
]

{ #category : 'testing' }
CwExecutor >> hasFinished [
	"Answer whether every call is at its end."

	^ self isIdle and: [ waitingCount = 0 ]
]

{ #category : 'limits' }
CwExecutor >> heldSize [
	"How many bytes or characters wait in memory for the other side."

	^ heldSize
]

{ #category : 'limits' }
CwExecutor >> hold: anInteger [
	"Count bytes or characters that wait in memory for the other side."

	heldSize := heldSize + anInteger.
	heldSize > self limits maxWaitingBytes ifTrue: [
		self overflow: ('More than {1} bytes wait in memory.' format: { self limits maxWaitingBytes }) ]
]

{ #category : 'initialization' }
CwExecutor >> initialize [

	super initialize.
	options := CwOptions new.
	queue := OrderedCollection new.
	waitingCount := 0.
	steps := 0.
	heldSize := 0.
	isClosed := false.
	overflowBlock := [ :error |  ]
]

{ #category : 'testing' }
CwExecutor >> isIdle [

	^ running isNil and: [ queue isEmpty ]
]

{ #category : 'limits' }
CwExecutor >> letGo: anInteger [

	heldSize := heldSize - anInteger
]

{ #category : 'accessing' }
CwExecutor >> limits [

	^ options limits
]

{ #category : 'counting' }
CwExecutor >> messageArrived [
	"Each message of the other side may cause some work, but not without end."

	steps := 0
]

{ #category : 'limits' }
CwExecutor >> newHolding [
	"Answer an object that counts some memory for me."

	^ CwHolding new
		  executor: self;
		  yourself
]

{ #category : 'accessing' }
CwExecutor >> options: aCwOptions [

	options := aCwOptions
]

{ #category : 'private' }
CwExecutor >> overflow: aString [

	| error |
	error := CwError message: aString.
	overflowBlock value: error.
	error signal
]

{ #category : 'running' }
CwExecutor >> perform: aBlock after: anInteger then: successBlock failing: failureBlock [
	"The same for a call that has taken anInteger milliseconds already."

	isClosed ifTrue: [ ^ CwTurn later: [ failureBlock value: self closedError ] ].
	self callAdded.
	self schedule: (CwActivity new
			 executor: self;
			 block: aBlock;
			 isOptional: true;
			 spentTime: anInteger;
			 whenDone: [ :payload |
					 self callEnded.
					 successBlock value: payload ]
			 whenFailed: [ :error |
					 self callEnded.
					 failureBlock value: error ];
			 yourself)
]

{ #category : 'running' }
CwExecutor >> perform: aBlock then: successBlock failing: failureBlock [
	"Run aBlock when it is its turn. A closed executor never runs it."

	self
		perform: aBlock
		after: 0
		then: successBlock
		failing: failureBlock
]

{ #category : 'running' }
CwExecutor >> run: aBlock [
	"Run a block of the application whose value nobody needs. It runs even if I am closed: this is how an object learns that nobody needs it any more."

	self schedule: (CwActivity new
			 executor: self;
			 block: [
					 aBlock value.
					 CwPayload empty ];
			 isOptional: false;
			 whenDone: [ :payload |  ] whenFailed: [ :error |  ];
			 yourself)
]

{ #category : 'scheduling' }
CwExecutor >> schedule: aCwActivity [
	"Let aCwActivity start, or go on, when it is its turn."

	queue addLast: aCwActivity.
	self startNext
]

{ #category : 'counting' }
CwExecutor >> spend: anInteger [
	"Count some work that the library does for the other side."

	steps := steps + anInteger.
	steps > self limits maxSteps ifTrue: [ self overflow: 'One message caused too much work.' ]
]

{ #category : 'private' }
CwExecutor >> startNext [

	[ running isNil and: [ queue isNotEmpty ] ] whileTrue: [
			| next |
			next := queue removeFirst.
			next isOver ifFalse: [
					running := next.
					next takeTurn ] ]
]

{ #category : 'private' }
CwExecutor >> stepDone [

	nextStep ifNotNil: [ nextStep resolve: self ].
	nextStep := nil
]

{ #category : 'scheduling' }
CwExecutor >> stopped: aCwActivity [
	"aCwActivity ended, or waits for something else than its turn."

	running == aCwActivity ifFalse: [ ^ self ].
	running := nil.
	self startNext.
	self stepDone
]

{ #category : 'errors' }
CwExecutor >> timeoutError [

	^ CwError message: ('The call took longer than {1} seconds.' format: { (self callTimeout asMilliSeconds / 1000.0) })
]

{ #category : 'waiting' }
CwExecutor >> waitUntil: aBlock atMost: aDuration [
	"Let the current process, which is none of mine, wait until aBlock answers true, and answer whether it does. I ask it between two turns, each time a call of mine ends or stops to wait: only then nothing is left for later."

	| end next |
	end := Time millisecondClockValue + aDuration asMilliSeconds.
	[
		next := CwTurn do: [
				        aBlock value ifTrue: [ ^ true ].
				        nextStep ifNil: [ nextStep := CwDeferred new ] ].
		next wait: (Duration milliSeconds: (end - Time millisecondClockValue max: 0)) ] whileTrue.
	^ false
]

{ #category : 'accessing' }
CwExecutor >> whenOverflow: aBlock [
	"aBlock gets the error when the other side asks for too much."

	overflowBlock := aBlock
]
