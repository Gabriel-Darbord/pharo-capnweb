"
I do work that grows with the size of a message, such as reading its text, without stopping everybody else. My class side is the whole of me.

	CwLongWork on: text size do: [ CwJsonReader parse: text ]

Zinc serves each connection in a process of a high priority. The methods that the other side calls run at a lower one. So the few seconds of work for one long message would stop the methods of all sessions. I give such work the priority of these methods, and they take turns. A short message is not worth it.

Never use me in a turn of `CwTurn`: everybody would wait for a process that has become slow.
"
Class {
	#name : 'CwLongWork',
	#superclass : 'Object',
	#category : 'CapnWeb-Turns',
	#package : 'CapnWeb',
	#tag : 'Turns'
}

{ #category : 'accessing' }
CwLongWork class >> longSize [
	"The work for less than this takes a few milliseconds."

	^ 65536
]

{ #category : 'running' }
CwLongWork class >> on: anInteger do: aBlock [
	"Answer the value of aBlock, which works on anInteger bytes or characters."

	| process priority |
	process := Processor activeProcess.
	priority := process priority.
	(anInteger < self longSize or: [ priority <= Processor userBackgroundPriority ]) ifTrue: [ ^ aBlock value ].
	process priority: Processor userBackgroundPriority.
	Processor yield.
	^ aBlock ensure: [ process priority: priority ]
]
