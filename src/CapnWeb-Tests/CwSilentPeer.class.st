"
I take the place of a session behind a transport, and only keep what arrives. A test uses me to send messages that no session would send.
"
Class {
	#name : 'CwSilentPeer',
	#superclass : 'Object',
	#instVars : [
		'texts',
		'isClosed'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'receiving' }
CwSilentPeer >> closed: aCwError [

	isClosed := true
]

{ #category : 'initialization' }
CwSilentPeer >> initialize [

	super initialize.
	texts := OrderedCollection new.
	isClosed := false
]

{ #category : 'testing' }
CwSilentPeer >> isClosed [

	^ isClosed
]

{ #category : 'receiving' }
CwSilentPeer >> receive: aString [

	texts add: aString
]

{ #category : 'accessing' }
CwSilentPeer >> texts [

	^ texts
]
