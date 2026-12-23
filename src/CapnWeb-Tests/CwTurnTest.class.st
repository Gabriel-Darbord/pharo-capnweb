Class {
	#name : 'CwTurnTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'running' }
CwTurnTest >> assertExcludes: aMutex [
	"Two processes must not be inside at the same time."

	| isInside both |
	isInside := both := false.
	[
		aMutex critical: [
				isInside := true.
				20 milliSeconds wait.
				isInside := false ] ] fork.
	self waitUntil: [ isInside ].
	aMutex critical: [ both := isInside ].
	self deny: both
]

{ #category : 'helpers' }
CwTurnTest >> executorWithTimeout: aDuration [

	^ CwExecutor options: (CwOptions new
			   limits: (CwLimits new
					    callTimeout: aDuration;
					    yourself);
			   yourself)
]

{ #category : 'tests' }
CwTurnTest >> testCallThatTakesTooLong [
	"The caller hears of it, the process goes away, and the next call runs."

	| executor log stopped |
	log := OrderedCollection new.
	stopped := false.
	executor := self executorWithTimeout: 30 milliSeconds.
	CwTurn for: executor do: [
			executor
				perform: [ [ 10 seconds wait ] ensure: [ stopped := true ] ]
				then: [ :payload | log add: 'no' ]
				failing: [ :error | log add: error messageText ].
			executor perform: [ CwPayload empty ] then: [ :payload | log add: 'next' ] failing: [ :error | log add: 'no' ] ].
	self waitUntil: [ stopped and: [ log size = 2 ] ].
	self assert: log asArray equals: #( 'The call took longer than 0.03 seconds.' 'next' ).
	self assert: stopped.
	self assert: executor isIdle.
	self waitUntil: [ CwWatchdog default isIdle ].
	self assert: CwWatchdog default isIdle
]

{ #category : 'tests' }
CwTurnTest >> testCallThatWaitsForSomethingElse [
	"The call ends, wherever its process stands."

	| mutex holder waits |
	mutex := Mutex new.
	holder := [ mutex critical: [ 10 seconds wait ] ] fork.
	Processor yield.
	waits := {
		         [ Semaphore new wait ].
		         [ mutex critical: [ ] ].
		         [ SharedQueue new next ].
		         [ [ true ] whileTrue: [ Processor yield ] ] }.
	waits do: [ :each |
			| executor failure |
			executor := self executorWithTimeout: 30 milliSeconds.
			CwTurn for: executor do: [
					executor
						perform: [
								each value.
								CwPayload empty ]
						then: [ :payload | self fail ]
						failing: [ :error | failure := error ] ].
			self waitUntil: [ failure isNotNil and: [ executor isIdle ] ].
			self assert: failure messageText equals: 'The call took longer than 0.03 seconds.'.
			self assert: executor isIdle ].
	holder terminate
]

{ #category : 'tests' }
CwTurnTest >> testCallThatWaitsTooLong [
	"To wait for a promise counts too."

	| executor failure |
	executor := self executorWithTimeout: 30 milliSeconds.
	CwTurn
		for: executor
		do: [ executor perform: [ CwResolver new promise wait ] then: [ :payload | self fail ] failing: [ :error | failure := error ] ].
	self waitUntil: [ failure isNotNil ].
	self assert: failure messageText equals: 'The call took longer than 0.03 seconds.'
]

{ #category : 'tests' }
CwTurnTest >> testCallbacksBeforeAndAfterTheResult [

	| deferred log |
	log := OrderedCollection new.
	deferred := CwDeferred new.
	deferred whenResolved: [ :value | log add: value ] whenRejected: [ :error | self fail ].
	self assertEmpty: log.
	deferred resolve: 1.
	deferred whenResolved: [ :value | log add: value + 1 ] whenRejected: [ :error | self fail ].
	self assert: log asArray equals: #( 1 2 )
]

{ #category : 'tests' }
CwTurnTest >> testClosedExecutorStartsNothing [

	| executor log |
	log := OrderedCollection new.
	executor := self executorWithTimeout: 1 second.
	CwTurn for: executor do: [
			1 to: 3 do: [ :each |
					executor
						perform: [
								10 milliSeconds wait.
								CwPayload empty ]
						then: [ :payload | log add: each ]
						failing: [ :error | log add: each negated ] ].
			executor close ].
	self waitUntil: [ log size = 3 ].
	self assert: log asArray equals: #( -2 -3 1 )
]

{ #category : 'tests' }
CwTurnTest >> testErrorLeavesTheTurnInOrder [

	self should: [ CwTurn do: [ ZeroDivide signal ] ] raise: ZeroDivide.
	self assert: (CwTurn do: [ 42 ]) equals: 42
]

{ #category : 'tests' }
CwTurnTest >> testFirstResultCounts [

	| deferred |
	deferred := CwDeferred new.
	deferred
		resolve: 1;
		resolve: 2;
		reject: (CwError message: 'late').
	self assert: deferred isResolved.
	self assert: deferred value equals: 1
]

{ #category : 'tests' }
CwTurnTest >> testLaterRunsAtTheEndOfTheTurnInOrder [

	| log |
	log := OrderedCollection new.
	CwTurn do: [
			CwTurn later: [
					log add: 2.
					CwTurn later: [ log add: 4 ] ].
			CwTurn later: [ log add: 3 ].
			log add: 1 ].
	self assert: log asArray equals: #( 1 2 3 4 )
]

{ #category : 'tests' }
CwTurnTest >> testLongWorkGivesWay [
	"Only long work of a process that is above the calls of an application."

	| priorities done |
	priorities := OrderedCollection new.
	done := Semaphore new.
	[
		priorities add: (CwLongWork
				 on: 10
				 do: [ Processor activePriority ]).
		priorities add: (CwLongWork
				 on: 1000000
				 do: [ Processor activePriority ]).
		[
			CwLongWork
				on: 1000000
				do: [ CwError signal: 'enough' ] ]
			on: CwError
			do: [ :error | error return ].
		priorities add: Processor activePriority.
		done signal ] forkAt: Processor userInterruptPriority.
	self deny: (done waitTimeoutSeconds: 5).
	self assert: priorities asArray equals: {
			Processor userInterruptPriority.
			Processor userBackgroundPriority.
			Processor userInterruptPriority }
]

{ #category : 'tests' }
CwTurnTest >> testProcessThatIsTerminatedFromOutside [

	| executor failure |
	executor := self executorWithTimeout: 1 second.
	CwTurn
		for: executor
		do: [
		executor perform: [ Processor activeProcess terminate ] then: [ :payload | self fail ] failing: [ :error | failure := error ] ].
	self waitUntil: [ failure isNotNil ].
	self assert: failure messageText equals: 'The call was stopped.'.
	self assert: executor isIdle
]

{ #category : 'tests' }
CwTurnTest >> testPromiseDo [

	self assert: ((CwPromise do: [ 40 + 2 ]) wait: 1 second) equals: 42.
	self should: [ (CwPromise do: [ CwError rangeError: 'too far' ]) wait: 1 second ] raise: CwError
]

{ #category : 'tests' }
CwTurnTest >> testStopWithPatience [
	"A busy process may reach its end first, and only then the block runs."

	| end events process |
	events := OrderedCollection new.
	process := [
		           end := Time millisecondClockValue + 100.
		           [ Time millisecondClockValue < end ] whileTrue.
		           events add: #ended ] forkAt: Processor userBackgroundPriority.
	self waitUntil: [ end isNotNil ].
	CwTurn stop: process patience: 5000 then: [ events add: #stopped ].
	self waitUntil: [ events includes: #stopped ].
	self assertCollection: events asArray equals: #( #ended #stopped )
]

{ #category : 'tests' }
CwTurnTest >> testStopWithPatienceInFrontOfATurn [
	"A process that waits for its turn holds something that it wants to give away. It gets that turn, and is stopped where it waits next."

	| events process |
	events := OrderedCollection new.
	CwTurn do: [
			process := [
				           CwTurn do: [ events add: #turn ].
				           Semaphore new wait.
				           events add: #tooFar ] forkAt: Processor activePriority + 1.
			CwTurn stop: process patience: 5000 then: [ events add: #stopped ].
			20 milliSeconds wait ].
	self waitUntil: [ events includes: #stopped ].
	self assertCollection: events asArray equals: #( #turn #stopped ).
	self assert: process isTerminated
]

{ #category : 'tests' }
CwTurnTest >> testStoppedCallLeavesAMutexAlone [
	"A call that waits for the mutex of an application is stopped. The mutex must not be open afterwards."

	| mutex holder executor failure |
	mutex := Mutex new.
	holder := Semaphore new.
	[ mutex critical: [ holder wait ] ] fork.
	executor := self executorWithTimeout: 30 milliSeconds.
	CwTurn
		for: executor
		do: [
		executor perform: [ mutex critical: [ CwPayload empty ] ] then: [ :payload | self fail ] failing: [ :error | failure := error ] ].
	self waitUntil: [ failure isNotNil and: [ executor isIdle ] ].
	20 milliSeconds wait.
	holder signal.
	self assertExcludes: mutex
]

{ #category : 'tests' }
CwTurnTest >> testStoppedCallThatWaitsForItsTurn [
	"The same for the semaphore of the library itself."

	| process |
	CwTurn do: [
			process := [ CwTurn do: [ self fail ] ] forkAt: Processor activePriority + 1.
			CwTurn stop: process.
			self waitUntil: [ process isTerminated ] ].
	self assert: process isTerminated.
	self assertExcludes: (CwTurn instVarNamed: 'semaphore')
]

{ #category : 'tests' }
CwTurnTest >> testValueOfATurn [

	self assert: (CwTurn do: [ CwTurn do: [ 42 ] ]) equals: 42
]

{ #category : 'tests' }
CwTurnTest >> testWaitInAPlainProcess [

	| deferred |
	deferred := CwDeferred new.
	self deny: (deferred wait: 5 milliSeconds).
	[
		5 milliSeconds wait.
		deferred resolve: 1 ] fork.
	self assert: (deferred wait: 2 seconds).
	self assert: deferred value equals: 1
]

{ #category : 'helpers' }
CwTurnTest >> waitUntil: aBlock [

	| end |
	end := Time millisecondClockValue + 5000.
	[ aBlock value or: [ Time millisecondClockValue > end ] ] whileFalse: [ 2 milliSeconds wait ]
]
