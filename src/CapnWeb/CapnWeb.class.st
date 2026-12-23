"
I am where to start with Cap'n Web, on my class side.

A value can be written and read without any session:

	CapnWeb serialize: { 1. 'two'. nil }.
	CapnWeb deserialize: '[[1,""two"",null]]'
"
Class {
	#name : 'CapnWeb',
	#superclass : 'Object',
	#category : 'CapnWeb-Base',
	#package : 'CapnWeb',
	#tag : 'Base'
}

{ #category : 'values' }
CapnWeb class >> deserialize: aString [
	"Answer the value for which aString stands."

	^ self deserialize: aString limits: CwLimits default
]

{ #category : 'values' }
CapnWeb class >> deserialize: aString limits: aCwLimits [

	| session tree |
	session := CwNoSession new
		           limits: aCwLimits;
		           yourself.
	tree := CwJsonReader parse: aString maxDepth: aCwLimits maxJsonDepth.
	^ ((CwDeserializer for: session) read: tree) value
]

{ #category : 'values' }
CapnWeb class >> serialize: anObject [
	"Answer the text that stands for anObject in a message. A reference to an object needs a session, and is an error here."

	| payload |
	payload := CwPayload copying: anObject.
	^ CwJsonWriter write: ((CwSerializer for: CwNoSession new) visit: payload value)
]
