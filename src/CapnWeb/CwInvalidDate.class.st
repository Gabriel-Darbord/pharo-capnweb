"
I am the date of JavaScript that is no date, such as `new Date(""nonsense"")`. Pharo has no `DateAndTime` for it.

	CwInvalidDate default
"
Class {
	#name : 'CwInvalidDate',
	#superclass : 'Object',
	#classInstVars : [
		'default'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'accessing' }
CwInvalidDate class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'visiting' }
CwInvalidDate >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitInvalidDate: self
]

{ #category : 'printing' }
CwInvalidDate >> printOn: aStream [

	aStream nextPutAll: 'Invalid Date'
]
