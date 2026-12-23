"
I am a `URL` of JavaScript, as the exact text that arrived. `ZnUrl` would decode it and write it again in another way.

	(CwUrl text: 'https://example.com/path?q=1') asZnUrl

A `ZnUrl` can also be sent as it is. A URL on the wire is always absolute.
"
Class {
	#name : 'CwUrl',
	#superclass : 'Object',
	#instVars : [
		'text'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwUrl class >> text: aString [

	^ self new
		  text: aString;
		  yourself
]

{ #category : 'comparing' }
CwUrl >> = anObject [

	^ self species = anObject species and: [ text = anObject text ]
]

{ #category : 'visiting' }
CwUrl >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitUrl: self
]

{ #category : 'converting' }
CwUrl >> asString [

	^ text
]

{ #category : 'converting' }
CwUrl >> asZnUrl [

	^ ZnUrl fromString: text
]

{ #category : 'comparing' }
CwUrl >> hash [

	^ text hash
]

{ #category : 'testing' }
CwUrl >> isAbsolute [
	"JavaScript refuses a URL without a scheme, and the session ends if one arrives there."

	| colon |
	colon := text indexOf: $:.
	^ colon > 1 and: [
		  text first isLetter and: [ (text first: colon - 1) allSatisfy: [ :each | each isAlphaNumeric or: [ '+-.' includes: each ] ] ] ]
]

{ #category : 'copying' }
CwUrl >> postCopy [

	super postCopy.
	text := text copy
]

{ #category : 'printing' }
CwUrl >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: text;
		nextPut: $)
]

{ #category : 'accessing' }
CwUrl >> text [

	^ text
]

{ #category : 'initialization' }
CwUrl >> text: aString [

	text := aString
]
