"
I connect two sessions of the same image. Each side has one of me, and what one sends the other one receives, in order.

	pair := CwMemoryTransport pair.
	client := CwSession on: pair first main: nil options: CwOptions new.
	server := CwSession on: pair second main: CwTestTarget new options: CwOptions new.
	pair first session: client. pair second session: server

`log` holds the texts that my side sent. `hold` keeps what arrives, as a slow network does, until `letThrough`. Meanwhile it is in `held`.
"
Class {
	#name : 'CwMemoryTransport',
	#superclass : 'Object',
	#instVars : [
		'peer',
		'session',
		'log',
		'isOpen',
		'held',
		'abortBlock'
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
	CwTurn later: [ peer lost ].
	abortBlock value
]

{ #category : 'sending' }
CwMemoryTransport >> flush [
	"Everything is sent at once."

	
]

{ #category : 'receiving' }
CwMemoryTransport >> hold [
	"Keep the messages for my session from now on."

	held := OrderedCollection new
]

{ #category : 'initialization' }
CwMemoryTransport >> initialize [

	super initialize.
	log := OrderedCollection new.
	isOpen := true.
	abortBlock := [ ]
]

{ #category : 'testing' }
CwMemoryTransport >> isOpen [

	^ isOpen
]

{ #category : 'receiving' }
CwMemoryTransport >> letThrough [

	CwTurn do: [
			| texts |
			texts := held.
			held := nil.
			texts do: [ :each | CwTurn later: [ self receive: each ] ] ]
]

{ #category : 'accessing' }
CwMemoryTransport >> log [

	^ log
]

{ #category : 'closing' }
CwMemoryTransport >> lost [

	isOpen ifTrue: [ session closed: (CwError message: 'The other side is gone.') ]
]

{ #category : 'sending' }
CwMemoryTransport >> newFlow [

	^ CwFlowController new
]

{ #category : 'accessing' }
CwMemoryTransport >> peer: aCwMemoryTransport [

	peer := aCwMemoryTransport
]

{ #category : 'receiving' }
CwMemoryTransport >> receive: aString [

	held ifNotNil: [ ^ held add: aString ].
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

{ #category : 'initialization' }
CwMemoryTransport >> whenAborted: aBlock [
	"aBlock may do what no transport should do."

	abortBlock := aBlock
]
