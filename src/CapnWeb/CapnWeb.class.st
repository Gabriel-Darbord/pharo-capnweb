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

{ #category : 'connecting' }
CapnWeb class >> batch: aUrl do: aBlock [
	"Run aBlock with the main object of the server at aUrl, and send all its calls in one HTTP request. Answer the value of aBlock. If this is a promise, or an array or a dictionary with promises, the results are in their places.

		CapnWeb batch: 'http://localhost:8080/api' do: [ :api |
			| user |
			user := api call: 'getUser' with: 42.
			{ user / 'name'. api call: 'friendsOf' with: user / 'id' } ]

	The request goes out at the end of aBlock, or when aBlock waits for a result. Nothing can be called after that."

	^ self batch: aUrl options: CwOptions new do: aBlock
]

{ #category : 'connecting' }
CapnWeb class >> batch: aUrl options: aCwOptions do: aBlock [

	^ (CwBatchRequest to: aUrl options: aCwOptions) valueOf: aBlock
]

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
