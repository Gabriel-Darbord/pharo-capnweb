"
I am the turn of the library: the short time in which it changes its own objects. My class side is the whole of me.

JavaScript has one thread, and the protocol relies on it: a message is handled to its end before the next one. Pharo has many processes. So everything that touches a session, a stub or a promise happens in a turn, and there is one turn at a time in the image.

	CwTurn do: [ session send: message ].
	CwTurn later: [ deferred resolve: 42 ]

`do:` runs a block in a turn. `later:` puts a block at the end of the current turn, as a promise of JavaScript does with its callbacks. They run in order, before the turn is over.

The code of the application never runs in a turn, so it may take its time. A `CwExecutor` runs it. `executor` is the one that the current turn works for.

`number` tells one turn from the next.
"
Class {
	#name : 'CwTurn',
	#superclass : 'Object',
	#classInstVars : [
		'tasks',
		'executor',
		'owner',
		'number',
		'semaphore'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'errors' }
CwTurn class >> attempt: aBlock [
	"Run aBlock. An error in it must not keep the steps after it from running. Nothing in the library should signal one here."

	aBlock
		on: Error
		do: [ :error | self report: error ]
]

{ #category : 'running' }
CwTurn class >> do: aBlock [
	"Run aBlock in a turn, then everything that it left for later, and answer its value. Inside of a turn, just run it."

	^ owner == Processor activeProcess
		  ifTrue: [ aBlock value ]
		  ifFalse: [ semaphore critical: [ self runTurn: aBlock ] ]
]

{ #category : 'accessing' }
CwTurn class >> executor [
	"The executor for which the current turn works."

	^ executor ifNil: [ CwExecutor default ]
]

{ #category : 'running' }
CwTurn class >> for: anExecutor do: aBlock [
	"Run aBlock in a turn that works for anExecutor."

	^ self do: [
			  | outer |
			  outer := executor.
			  executor := anExecutor.
			  aBlock ensure: [ executor := outer ] ]
]

{ #category : 'running' }
CwTurn class >> hop [
	"Count one step along a chain of references. The other side can make a chain that comes back to its start, and nobody may follow it for ever."

	self executor spend: 100
]

{ #category : 'class initialization' }
CwTurn class >> initialize [

	semaphore := Semaphore forMutualExclusion.
	tasks := OrderedCollection new.
	number := 0.
	owner := nil.
	executor := nil
]

{ #category : 'private' }
CwTurn class >> isBusy: aProcess [
	"Answer whether aProcess goes on without help from outside. One that waits for its turn does: a turn is short."

	^ aProcess isReady or: [ aProcess suspendingList == semaphore ]
]

{ #category : 'running' }
CwTurn class >> later: aBlock [
	"Run aBlock at the end of this turn, for the same executor."

	self do: [ self later: aBlock for: executor ]
]

{ #category : 'running' }
CwTurn class >> later: aBlock for: anExecutor [

	self do: [ tasks addLast: anExecutor -> aBlock ]
]

{ #category : 'accessing' }
CwTurn class >> number [
	"Each turn has a number of its own."

	^ number
]

{ #category : 'reporting' }
CwTurn class >> report: anError [
	"Say in the Transcript what went wrong. Nobody else may hear of it."

	Transcript crShow: 'Cap''n Web: ' , anError description
]

{ #category : 'private' }
CwTurn class >> runTasks [

	[ tasks isEmpty ] whileFalse: [
			| task |
			task := tasks removeFirst.
			executor := task key.
			self attempt: task value ]
]

{ #category : 'private' }
CwTurn class >> runTurn: aBlock [

	number := number + 1.
	owner := Processor activeProcess.
	executor := CwCurrentActivity value ifNotNil: [ :activity | activity executor ].
	^ [ aBlock ensure: [ self runTasks ] ] ensure: [
			  executor := nil.
			  owner := nil ]
]

{ #category : 'stopping' }
CwTurn class >> stop: aProcess [
	"Terminate a process that runs code of the application, but never in the middle of a turn: that would leave the objects of the library half changed. The process may have blocks to run on its way out, so nobody waits for its end."

	self stop: aProcess patience: 0 then: [ ]
]

{ #category : 'stopping' }
CwTurn class >> stop: aProcess patience: anInteger then: aBlock [
	"Terminate aProcess as `stop:` does, and run aBlock after its end. If it is busy, give it up to anInteger milliseconds to reach its end, or a place where it waits for something else than its turn."

	| end |
	end := Time millisecondClockValue + anInteger.
	[
		[
		[ ((self isBusy: aProcess) and: [ Time millisecondClockValue < end ]) not and: [ self suspend: aProcess ] ] valueUnpreemptively ]
			whileFalse: [ 1 milliSecond wait ].
		aProcess terminate.
		aBlock value ] forkAt: Processor userBackgroundPriority named: 'Cap''n Web stop'
]

{ #category : 'private' }
CwTurn class >> suspend: aProcess [
	"Answer whether aProcess is outside of a turn, and does not go on. Nothing may happen between the question and the suspension. The list on which aProcess was waiting is only known here. If it is a semaphore for mutual exclusion, `terminate` would later signal it once too often."

	^ [
		  owner ~~ aProcess and: [
				  aProcess isTerminated ifFalse: [
						  | list |
						  list := aProcess suspend.
						  aProcess suspendedContext ifNotNil: [ :context |
							  aProcess suspendedContext: (list handleProcessTerminationOfWaitingContext: context) ] ].
				  true ] ] valueUnpreemptively
]
