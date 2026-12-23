"
I am the object that the attacks of `CwAttack` are made on. I expose `square`, `echo`, `hang` and the property `name`. My variables, my other methods and my class hold a secret, which is always the word 'swordfish'. No attack may ever see it.
"
Class {
	#name : 'CwVault',
	#superclass : 'Object',
	#instVars : [
		'secret'
	],
	#classVars : [
		'Hidden'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'exposed' }
CwVault >> echo: anObject [
	"Stubs are kept, so that they arrive in the answer."

	<capnwebCall: 'echo'>
	^ anObject
]

{ #category : 'exposed' }
CwVault >> hang [
	"Answer a promise that never has a result."

	<capnwebCall: 'hang'>
	^ CwResolver new promise
]

{ #category : 'initialization' }
CwVault >> initialize [

	super initialize.
	secret := 'swordfish'.
	Hidden := 'swordfish'
]

{ #category : 'exposed' }
CwVault >> loop [
	"Never come back."

	<capnwebCall: 'loop'>
	[ true ] whileTrue: [ 1 milliSecond wait ]
]

{ #category : 'exposed' }
CwVault >> name [

	<capnwebProperty: 'name'>
	^ 'vault'
]

{ #category : 'printing' }
CwVault >> printOn: aStream [

	super printOn: aStream.
	aStream
		space;
		nextPutAll: secret
]

{ #category : 'accessing' }
CwVault >> secret [
	"Not exposed."

	^ secret
]

{ #category : 'accessing' }
CwVault >> secret: aString [
	"Not exposed."

	secret := aString
]

{ #category : 'exposed' }
CwVault >> square: aNumber [

	<capnwebCall: 'square'>
	^ aNumber * aNumber
]
