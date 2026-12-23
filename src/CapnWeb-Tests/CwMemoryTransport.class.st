"
I connect two sessions of the same image. Each side has one of me, and what one sends the other one receives, in order.

	pair := CwMemoryTransport pair.
	client := CwSession on: pair first main: nil options: CwOptions new.
	server := CwSession on: pair second main: CwTestTarget new options: CwOptions new.
	pair first session: client. pair second session: server

`log` holds the texts that my side sent.
"
Class {
	#name : 'CwMemoryTransport',
	#superclass : 'Object',
	#instVars : [
		'peer',
		'session',
		'log',
		'isOpen'
	],
	#category : 'CapnWeb-Tests-Support',
	#package : 'CapnWeb-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
CwMemoryTransport class >> pair [

	| one other |
	one := self new.
	other := self new.
	one peer: other.
	other peer: one.
	^ {
		  one.
		  other }
]

{ #category : 'closing' }
CwMemoryTransport >> abort: aCwError [
	"What is on its way still arrives. Then the other side hears that nothing more will come."

	isOpen := false.
	CwTurn later: [ peer lost ]
]

{ #category : 'sending' }
CwMemoryTransport >> flush [
	"Everything is sent at once."

	
]

{ #category : 'initialization' }
CwMemoryTransport >> initialize [

	super initialize.
	log := OrderedCollection new.
	isOpen := true
]

{ #category : 'testing' }
CwMemoryTransport >> isOpen [

	^ isOpen
]

{ #category : 'accessing' }
CwMemoryTransport >> log [

	^ log
]

{ #category : 'closing' }
CwMemoryTransport >> lost [

	isOpen ifTrue: [ session closed: (CwError message: 'The other side is gone.') ]
]

{ #category : 'accessing' }
CwMemoryTransport >> peer: aCwMemoryTransport [

	peer := aCwMemoryTransport
]

{ #category : 'receiving' }
CwMemoryTransport >> receive: aString [

	isOpen ifTrue: [ session receive: aString ]
]

{ #category : 'sending' }
CwMemoryTransport >> send: aString [

	log add: aString.
	CwTurn later: [ peer receive: aString ]
]

{ #category : 'accessing' }
CwMemoryTransport >> session: aCwSession [

	session := aCwSession
]
