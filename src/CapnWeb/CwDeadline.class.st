"
I run a block, in a turn, if nobody cancels me in time. A `CwActivity` watches its own process. I am for a wait that has no process, such as the one of a call for its arguments.

	limit := CwDeadline after: 5 seconds do: [ promise reject: error ].
	limit cancel

`deadline` is a time of the millisecond clock.
"
Class {
	#name : 'CwDeadline',
	#superclass : 'Object',
	#instVars : [
		'deadline',
		'block'
	],
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'instance creation' }
CwDeadline class >> after: aDuration do: aBlock [
	"Answer one that is watched already."

	| result |
	result := self new
		          deadline: Time millisecondClockValue + aDuration asMilliSeconds do: aBlock;
		          yourself.
	CwTurn do: [ CwWatchdog default watch: result ].
	^ result
]

{ #category : 'accessing' }
CwDeadline >> cancel [
	"It came in time."

	CwTurn do: [ CwWatchdog default unwatch: self ]
]

{ #category : 'accessing' }
CwDeadline >> deadline [

	^ deadline
]

{ #category : 'initialization' }
CwDeadline >> deadline: anInteger do: aBlock [

	deadline := anInteger.
	block := aBlock
]

{ #category : 'running' }
CwDeadline >> timeOut [

	self cancel.
	block value
]
