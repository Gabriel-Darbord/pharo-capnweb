"
I am one run of code of the application, in a process of its own. A `CwExecutor` starts me, and decides when I may go on.

`semaphore` holds my process while I wait for a promise. `deadline` is the time, in milliseconds of the clock, at which `CwWatchdog` stops me. nil means never. `spentTime` is what the call took before, while it waited for its arguments. `isOptional` says that there is no need to start me once the session ended.
"
Class {
	#name : 'CwActivity',
	#superclass : 'Object',
	#instVars : [
		'executor',
		'block',
		'successBlock',
		'failureBlock',
		'process',
		'semaphore',
		'isOver',
		'deadline',
		'isOptional',
		'spentTime'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'accessing' }
CwActivity >> block: aBlock [

	block := aBlock
]

{ #category : 'accessing' }
CwActivity >> deadline [

	^ deadline
]

{ #category : 'private' }
CwActivity >> end: aBlock [

	isOver ifTrue: [ ^ self ].
	isOver := true.
	deadline ifNotNil: [ CwWatchdog default unwatch: self ].
	CwTurn for: executor do: aBlock.
	executor stopped: self
]

{ #category : 'accessing' }
CwActivity >> executor [

	^ executor
]

{ #category : 'accessing' }
CwActivity >> executor: aCwExecutor [

	executor := aCwExecutor
]

{ #category : 'ending' }
CwActivity >> failWith: anError [

	self end: [ failureBlock value: anError ]
]

{ #category : 'initialization' }
CwActivity >> initialize [

	super initialize.
	isOver := false.
	spentTime := 0.
	semaphore := Semaphore new
]

{ #category : 'testing' }
CwActivity >> isDroppable [

	^ isOptional and: [ process isNil ]
]

{ #category : 'accessing' }
CwActivity >> isOptional: aBoolean [

	isOptional := aBoolean
]

{ #category : 'testing' }
CwActivity >> isOver [

	^ isOver
]

{ #category : 'waiting' }
CwActivity >> renew [
	"A stream moved on. So the call is not stuck, and gets its whole time again."

	deadline ifNotNil: [ deadline := Time millisecondClockValue + executor callTimeout asMilliSeconds ]
]

{ #category : 'private' }
CwActivity >> run [
	"This is the whole life of my process."

	CwCurrentActivity value: self during: [
			[
				[
					| payload |
					payload := block value.
					CwTurn do: [ self succeedWith: payload ] ]
					on: self unwantedExceptions
					do: [ :error |
							| answer |
							answer := executor errorFrom: error.
							CwTurn do: [ self failWith: answer ] ] ] ifCurtailed: [
				CwTurn do: [ self failWith: (CwError message: 'The call was stopped.') ] ] ]
]

{ #category : 'accessing' }
CwActivity >> spentTime: anInteger [
	"How many milliseconds the call has taken before it came to me."

	spentTime := anInteger
]

{ #category : 'private' }
CwActivity >> start [

	executor callTimeout ifNotNil: [ :duration |
			deadline := Time millisecondClockValue + duration asMilliSeconds - spentTime.
			CwWatchdog default watch: self ].
	process := [ self run ] newProcess.
	process
		name: 'Cap''n Web call';
		priority: Processor userBackgroundPriority;
		resume
]

{ #category : 'ending' }
CwActivity >> succeedWith: aCwPayload [
	"A result that comes too late is given back."

	isOver ifTrue: [ ^ aCwPayload release ].
	self end: [ successBlock value: aCwPayload ]
]

{ #category : 'running' }
CwActivity >> takeTurn [

	process ifNil: [ self start ] ifNotNil: [ semaphore signal ]
]

{ #category : 'ending' }
CwActivity >> timeOut [
	"I took too long. Say so to who waits for me, then stop my process."

	self failWith: executor timeoutError.
	CwTurn stop: process
]

{ #category : 'private' }
CwActivity >> unwantedExceptions [
	"Everything that would open a debugger. A notification goes on by itself, unless it is a warning."

	^ Warning , (Exception - Notification)
]

{ #category : 'waiting' }
CwActivity >> waitFor: aCwDeferred atMost: aDurationOrNil [
	"Let the other calls run until aCwDeferred has a result, then wait for my turn."

	| goOn isBack |
	isBack := false.
	goOn := [
		        isBack ifFalse: [
				        isBack := true.
				        executor schedule: self ] ].
	CwTurn do: [
			aCwDeferred whenSettled: goOn.
			executor stopped: self ].
	aDurationOrNil ifNotNil: [
			(semaphore waitTimeoutMilliseconds: aDurationOrNil asMilliSeconds) ifFalse: [ ^ self ].
			CwTurn do: goOn ].
	semaphore wait
]

{ #category : 'accessing' }
CwActivity >> whenDone: aBlock whenFailed: anotherBlock [

	successBlock := aBlock.
	failureBlock := anotherBlock
]
