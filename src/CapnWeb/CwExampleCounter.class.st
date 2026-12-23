"
I am a counter that stays in this image while another program counts with it. The client never gets a copy of me, only a stub.

	CwExample counter
"
Class {
	#name : 'CwExampleCounter',
	#superclass : 'Object',
	#instVars : [
		'count'
	],
	#category : 'CapnWeb-Examples',
	#package : 'CapnWeb',
	#tag : 'Examples'
}

{ #category : 'exposed' }
CwExampleCounter >> count [

	<capnwebProperty: 'count'>
	^ count
]

{ #category : 'exposed' }
CwExampleCounter >> increment: anIntegerOrNil [
	"An argument that the client leaves out is nil."

	<capnwebCall: 'increment'>
	^ count := count + (anIntegerOrNil ifNil: [ 1 ])
]

{ #category : 'initialization' }
CwExampleCounter >> initialize [

	super initialize.
	count := 0
]
