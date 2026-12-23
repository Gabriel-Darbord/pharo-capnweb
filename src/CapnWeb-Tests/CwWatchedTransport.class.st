"
I am a WebSocket that counts the messages that my session sends, by their kind.

	transport := CwWatchedTransport connectTo: 'ws://127.0.0.1:8080/api' main: nil options: CwOptions new.
	(transport session remoteMain call: 'square' with: 3) wait.
	transport sent: 'pull'. ""1""

A scenario asks me how many results the library asked for.
"
Class {
	#name : 'CwWatchedTransport',
	#superclass : 'CwWebSocketTransport',
	#instVars : [
		'sentKinds'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'initialization' }
CwWatchedTransport >> initialize [

	super initialize.
	sentKinds := Bag new
]

{ #category : 'sending' }
CwWatchedTransport >> send: aString [

	sentKinds add: (CwJsonReader parse: aString) first.
	super send: aString
]

{ #category : 'accessing' }
CwWatchedTransport >> sent: aString [
	"Answer how many messages of that kind went out."

	^ sentKinds occurrencesOf: aString
]
