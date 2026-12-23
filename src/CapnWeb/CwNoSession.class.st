"
I take the place of a session when a value is written or read outside of one. Plain values need no session. A reference to an object needs one, and I refuse it.
"
Class {
	#name : 'CwNoSession',
	#superclass : 'Object',
	#instVars : [
		'limits'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'exporting' }
CwNoSession >> errorToSend: aCwError [

	^ aCwError
]

{ #category : 'initialization' }
CwNoSession >> initialize [

	super initialize.
	limits := CwLimits default
]

{ #category : 'accessing' }
CwNoSession >> limits [

	^ limits
]

{ #category : 'accessing' }
CwNoSession >> limits: aCwLimits [

	limits := aCwLimits
]
