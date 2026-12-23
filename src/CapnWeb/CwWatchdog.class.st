"
I stop the calls that take too long, and other waits, see `CwDeadline`. There is one of me in the image, `CwWatchdog default`.

I have a process of a high priority, which sleeps until the next deadline. It exists only as long as there is a call to watch.
"
Class {
	#name : 'CwWatchdog',
	#superclass : 'Object',
	#instVars : [
		'activities',
		'process',
		'semaphore'
	],
	#classInstVars : [
		'default'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'accessing' }
CwWatchdog class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'initialization' }
CwWatchdog >> initialize [

	super initialize.
	activities := IdentitySet new.
	semaphore := Semaphore new
]

{ #category : 'testing' }
CwWatchdog >> isIdle [

	^ self isRunning not
]

{ #category : 'testing' }
CwWatchdog >> isRunning [
	"Somebody may have terminated my process, as the test runner of Pharo does."

	^ process isNotNil and: [ process isTerminated not ]
]

{ #category : 'private' }
CwWatchdog >> run [

	| delay |
	[
		delay := CwTurn do: [ self stopLateActivities ].
		delay isNotNil ] whileTrue: [ semaphore waitTimeoutMilliseconds: delay ]
]

{ #category : 'private' }
CwWatchdog >> start [

	process := [ self run ] newProcess.
	process
		name: 'Cap''n Web watchdog';
		priority: Processor userInterruptPriority;
		resume
]

{ #category : 'private' }
CwWatchdog >> stopLateActivities [
	"Answer how many milliseconds I may sleep, or nil if there is nothing left to watch."

	| now |
	now := Time millisecondClockValue.
	activities copy do: [ :each | each deadline <= now ifTrue: [ each timeOut ] ].
	activities ifEmpty: [
			process := nil.
			^ nil ].
	^ (activities detectMin: [ :each | each deadline ]) deadline - now max: 1
]

{ #category : 'watching' }
CwWatchdog >> unwatch: aCwActivity [

	activities remove: aCwActivity ifAbsent: [ ^ self ].
	activities ifEmpty: [ semaphore signal ]
]

{ #category : 'watching' }
CwWatchdog >> watch: aCwActivity [

	activities add: aCwActivity.
	self isRunning
		ifTrue: [ semaphore signal ]
		ifFalse: [ self start ]
]
