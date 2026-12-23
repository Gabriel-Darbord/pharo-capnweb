"
I am the `Counter` of the tests of the JavaScript library (`__tests__/test-util.ts`), for Pharo.

	(CwTestCounter from: 4) increment: 3 """"7""""

`isGone` is true once the other side has released me.
"
Class {
	#name : 'CwTestCounter',
	#superclass : 'Object',
	#instVars : [
		'count',
		'isGone'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
CwTestCounter class >> from: anInteger [

	^ self new
		  count: anInteger;
		  yourself
]

{ #category : 'initialization' }
CwTestCounter >> count: anInteger [

	count := anInteger
]

{ #category : 'exposed' }
CwTestCounter >> goAway [

	<capnwebRelease>
	isGone := true
]

{ #category : 'exposed' }
CwTestCounter >> increment: anInteger [

	<capnwebCall: 'increment'>
	^ count := count + (anInteger ifNil: [ 1 ])
]

{ #category : 'initialization' }
CwTestCounter >> initialize [

	super initialize.
	count := 0.
	isGone := false
]

{ #category : 'testing' }
CwTestCounter >> isGone [

	^ isGone
]

{ #category : 'exposed' }
CwTestCounter >> value [

	<capnwebProperty: 'value'>
	^ count
]
