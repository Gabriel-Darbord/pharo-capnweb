"
I am a block that the other side can call as a function. That is all it can do with it: a block has no properties.

An argument that is missing is nil, and one too many is left out, as in JavaScript.
"
Class {
	#name : 'CwBlockTarget',
	#superclass : 'CwTarget',
	#instVars : [
		'block'
	],
	#category : 'CapnWeb-Exposure',
	#package : 'CapnWeb',
	#tag : 'Exposure'
}

{ #category : 'instance creation' }
CwBlockTarget class >> on: aBlock [

	^ self new
		  block: aBlock;
		  yourself
]

{ #category : 'accessing' }
CwBlockTarget >> block: aBlock [

	block := aBlock
]

{ #category : 'calling' }
CwBlockTarget >> callableAt: anArray [

	anArray ifNotEmpty: [ ^ nil ].
	^ [ :arguments | block valueWithEnoughArguments: arguments ]
]
