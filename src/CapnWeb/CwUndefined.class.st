"
I am `undefined` of JavaScript. Pharo has only nil, which is `null` there, and the two are different on the wire.

	CwUndefined default

A JavaScript function that returns nothing answers me.
"
Class {
	#name : 'CwUndefined',
	#superclass : 'Object',
	#classInstVars : [
		'default'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'accessing' }
CwUndefined class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'visiting' }
CwUndefined >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitUndefined: self
]

{ #category : 'printing' }
CwUndefined >> printOn: aStream [

	aStream nextPutAll: 'undefined'
]
