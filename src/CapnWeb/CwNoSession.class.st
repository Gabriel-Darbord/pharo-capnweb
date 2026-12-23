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

{ #category : 'importing' }
CwNoSession >> claimPipe: anInteger [

	CwError signal: 'Cannot retrieve pipe readable without an RPC session.'
]

{ #category : 'exporting' }
CwNoSession >> errorToSend: aCwError [

	^ nil
]

{ #category : 'importing' }
CwNoSession >> exportAt: anInteger [

	CwError signal: 'no such entry on exports table: ' , anInteger asString
]

{ #category : 'exporting' }
CwNoSession >> exportPromise: aCwHook [

	self refuseReference: 'Cannot serialize RPC stubs without an RPC session.' of: aCwHook
]

{ #category : 'exporting' }
CwNoSession >> exportStub: aCwHook [

	self refuseReference: 'Cannot serialize RPC stubs without an RPC session.' of: aCwHook
]

{ #category : 'accessing' }
CwNoSession >> holding [
	"Nobody counts what a value takes."

	^ nil
]

{ #category : 'exporting' }
CwNoSession >> importIdOf: aCwHook [

	^ nil
]

{ #category : 'importing' }
CwNoSession >> importPromise: anInteger [

	CwError signal: 'Cannot deserialize RPC stubs without an RPC session.'
]

{ #category : 'importing' }
CwNoSession >> importStub: anInteger [

	CwError signal: 'Cannot deserialize RPC stubs without an RPC session.'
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

{ #category : 'exporting' }
CwNoSession >> pumpFor: aCwReadableStream [

	CwError signal: 'Cannot create pipes without an RPC session.'
]

{ #category : 'private' }
CwNoSession >> refuseReference: aString of: aCwHook [

	aCwHook release.
	CwError signal: aString
]

{ #category : 'accessing' }
CwNoSession >> spend: anInteger [
	"Nobody waits for this work."

	
]

{ #category : 'exporting' }
CwNoSession >> unexport: aCollection [
	"Nothing was exported."

	
]
