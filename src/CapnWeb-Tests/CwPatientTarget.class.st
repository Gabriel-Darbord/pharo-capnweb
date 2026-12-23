"
I am the main object for random messages. My methods take whatever comes, so that an error of Pharo in the server can only be a mistake of the library.
"
Class {
	#name : 'CwPatientTarget',
	#superclass : 'Object',
	#category : 'CapnWeb-Tests-Hostile',
	#package : 'CapnWeb-Tests',
	#tag : 'Hostile'
}

{ #category : 'exposed' }
CwPatientTarget >> ask: anObject [
	"Call whatever it is, if it can be called."

	<capnwebCall: 'ask'>
	^ (anObject isKindOf: CwStub) ifTrue: [ anObject call: 'echo' with: 1 ]
]

{ #category : 'exposed' }
CwPatientTarget >> blob [

	<capnwebCall: 'blob'>
	^ CwBlob type: 'text/plain' bytes: #[ 1 2 3 ]
]

{ #category : 'exposed' }
CwPatientTarget >> echo: anObject [

	<capnwebCall: 'echo'>
	^ anObject
]

{ #category : 'exposed' }
CwPatientTarget >> list [

	<capnwebProperty: 'list'>
	^ #( 1 #( 2 3 ) 'four' )
]

{ #category : 'exposed' }
CwPatientTarget >> make [

	<capnwebCall: 'make'>
	^ self class new
]

{ #category : 'exposed' }
CwPatientTarget >> read: anObject [

	<capnwebCall: 'read'>
	^ (anObject isKindOf: CwReadableStream) ifTrue: [ anObject upToEnd ]
]

{ #category : 'exposed' }
CwPatientTarget >> stream [

	<capnwebCall: 'stream'>
	^ CwReadableStream chunks: (1 to: 20)
]

{ #category : 'exposed' }
CwPatientTarget >> wait: anObject [
	"The same, and wait for the result."

	<capnwebCall: 'wait'>
	^ (anObject isKindOf: CwStub) ifTrue: [ (anObject value: 1) wait ]
]

{ #category : 'exposed' }
CwPatientTarget >> write: anObject [

	<capnwebCall: 'write'>
	(anObject isKindOf: CwWritableStream) ifTrue: [
			anObject
				nextPut: #( 1 2 );
				close ].
	^ 'written'
]
