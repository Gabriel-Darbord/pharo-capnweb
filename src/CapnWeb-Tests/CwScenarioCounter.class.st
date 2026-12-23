"
I am the counter of the scenarios. I run `whenGone` when the other side has released me, so that a scenario can see it.
"
Class {
	#name : 'CwScenarioCounter',
	#superclass : 'CwTestCounter',
	#instVars : [
		'whenGone'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'exposed' }
CwScenarioCounter >> goAway [

	<capnwebRelease>
	super goAway.
	whenGone value
]

{ #category : 'initialization' }
CwScenarioCounter >> initialize [

	super initialize.
	whenGone := [ ]
]

{ #category : 'initialization' }
CwScenarioCounter >> whenGone: aBlock [

	whenGone := aBlock
]
