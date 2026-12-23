"
I am a regular expression of JavaScript: its source and its flags. I do not match anything, because the expressions of Pharo have another syntax, and a wrong match is worse than none.

	CwRegExp source: 'foo\d+' flags: 'gi'
"
Class {
	#name : 'CwRegExp',
	#superclass : 'Object',
	#instVars : [
		'source',
		'flags'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwRegExp class >> source: aString [

	^ self source: aString flags: ''
]

{ #category : 'instance creation' }
CwRegExp class >> source: aString flags: anotherString [

	^ self new
		  source: aString flags: anotherString;
		  yourself
]

{ #category : 'comparing' }
CwRegExp >> = anObject [

	^ self species = anObject species and: [ source = anObject source and: [ flags = anObject flags ] ]
]

{ #category : 'visiting' }
CwRegExp >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitRegExp: self
]

{ #category : 'accessing' }
CwRegExp >> flags [

	^ flags
]

{ #category : 'comparing' }
CwRegExp >> hash [

	^ source hash bitXor: flags hash
]

{ #category : 'copying' }
CwRegExp >> postCopy [

	super postCopy.
	source := source copy.
	flags := flags copy
]

{ #category : 'printing' }
CwRegExp >> printOn: aStream [

	aStream
		nextPut: $/;
		nextPutAll: source;
		nextPut: $/;
		nextPutAll: flags
]

{ #category : 'accessing' }
CwRegExp >> source [

	^ source
]

{ #category : 'initialization' }
CwRegExp >> source: aString flags: anotherString [

	source := aString.
	flags := anotherString
]
