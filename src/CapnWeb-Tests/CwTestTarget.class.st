"
I am the `TestTarget` of the tests of the JavaScript library (`__tests__/test-util.ts`), for Pharo: the same calls under the same names. A server that exposes me takes the place of the one in `__tests__/test-server.ts`.

`notExposed` has no pragma, so the other side never reaches it.
"
Class {
	#name : 'CwTestTarget',
	#superclass : 'Object',
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'exposed' }
CwTestTarget >> callFunction: aCwStub with: aNumber [

	<capnwebCall: 'callFunction'>
	^ { ('result' -> (aCwStub value: aNumber) wait) } asDictionary
]

{ #category : 'exposed' }
CwTestTarget >> callSquare: aCwStub with: aNumber [

	<capnwebCall: 'callSquare'>
	^ { ('result' -> (aCwStub call: 'square' with: aNumber)) } asDictionary
]

{ #category : 'exposed' }
CwTestTarget >> echoBlob: aCwBlob [

	<capnwebCall: 'echoBlob'>
	^ CwBlob type: aCwBlob type bytes: aCwBlob bytes copy
]

{ #category : 'exposed' }
CwTestTarget >> generateFibonacci: anInteger [

	<capnwebCall: 'generateFibonacci'>
	| result |
	result := OrderedCollection with: 0 with: 1.
	[ result size < anInteger ] whileTrue: [ result add: (result last: 2) sum ].
	^ result first: anInteger
]

{ #category : 'exposed' }
CwTestTarget >> incrementCounter: aCwStub by: anInteger [

	<capnwebCall: 'incrementCounter'>
	^ aCwStub call: 'increment' with: (anInteger ifNil: [ 1 ])
]

{ #category : 'exposed' }
CwTestTarget >> makeCounter: anInteger [

	<capnwebCall: 'makeCounter'>
	^ CwTestCounter from: anInteger
]

{ #category : 'not exposed' }
CwTestTarget >> notExposed [
	"If the other side gets this, something is very wrong."

	^ 'secret'
]

{ #category : 'exposed' }
CwTestTarget >> returnNull [

	<capnwebCall: 'returnNull'>
	^ nil
]

{ #category : 'exposed' }
CwTestTarget >> returnNumber: aNumber [

	<capnwebCall: 'returnNumber'>
	^ aNumber
]

{ #category : 'exposed' }
CwTestTarget >> returnUndefined [

	<capnwebCall: 'returnUndefined'>
	
]

{ #category : 'exposed' }
CwTestTarget >> square: aNumber [

	<capnwebCall: 'square'>
	^ aNumber * aNumber
]

{ #category : 'exposed' }
CwTestTarget >> throwError [

	<capnwebCall: 'throwError'>
	CwError rangeError: 'test error'
]
