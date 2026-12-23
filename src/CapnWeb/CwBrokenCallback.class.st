"
I am a block that wants to know when something breaks. I run once.

`session` is the one that holds me, if one does. When a promise turns out to be an object of the same session I stay where I am, so that the blocks run in the order in which they were given.
"
Class {
	#name : 'CwBrokenCallback',
	#superclass : 'Object',
	#instVars : [
		'executor',
		'block',
		'session'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'instance creation' }
CwBrokenCallback class >> for: aCwExecutor do: aBlock [

	^ self new
		  executor: aCwExecutor block: aBlock;
		  yourself
]

{ #category : 'accessing' }
CwBrokenCallback >> executor: aCwExecutor block: aBlock [

	executor := aCwExecutor.
	block := aBlock
]

{ #category : 'running' }
CwBrokenCallback >> fire: aCwError [

	| toRun |
	toRun := block ifNil: [ ^ self ].
	block := nil.
	executor run: [ toRun cull: aCwError ]
]

{ #category : 'accessing' }
CwBrokenCallback >> session [

	^ session
]

{ #category : 'accessing' }
CwBrokenCallback >> session: aCwSession [

	session := aCwSession
]
