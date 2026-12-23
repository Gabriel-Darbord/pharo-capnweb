"
I am an object of the scenarios that holds a stub of its own. Who releases me does not release that stub.

	(CwScenarioKeeper on: (CwScenarioCounter from: 1)) whenGone: [ Transcript show: 'gone' ]
"
Class {
	#name : 'CwScenarioKeeper',
	#superclass : 'Object',
	#instVars : [
		'counter',
		'whenGone'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'instance creation' }
CwScenarioKeeper class >> on: aCwScenarioCounter [

	^ self new
		  counter: aCwScenarioCounter;
		  yourself
]

{ #category : 'exposed' }
CwScenarioKeeper >> counter [

	<capnwebProperty: 'counter'>
	^ counter
]

{ #category : 'initialization' }
CwScenarioKeeper >> counter: anObject [

	counter := CwStub on: anObject
]

{ #category : 'exposed' }
CwScenarioKeeper >> goAway [

	<capnwebRelease>
	whenGone value
]

{ #category : 'initialization' }
CwScenarioKeeper >> initialize [

	super initialize.
	whenGone := [ ]
]

{ #category : 'initialization' }
CwScenarioKeeper >> whenGone: aBlock [

	whenGone := aBlock
]
