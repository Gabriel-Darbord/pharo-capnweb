"
I am a `Blob` of JavaScript: bytes and a media type.

	CwBlob type: 'image/png' bytes: #[1 2 3]

On the wire my bytes go through a pipe, so only a session can send me. All of them are in memory: use a `CwReadableStream` for more than that.
"
Class {
	#name : 'CwBlob',
	#superclass : 'Object',
	#instVars : [
		'type',
		'bytes'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwBlob class >> bytes: aByteArray [

	^ self type: '' bytes: aByteArray
]

{ #category : 'instance creation' }
CwBlob class >> type: aString bytes: aByteArray [

	^ self new
		  type: aString bytes: aByteArray;
		  yourself
]

{ #category : 'comparing' }
CwBlob >> = anObject [

	^ self species = anObject species and: [ type = anObject type and: [ bytes = anObject bytes ] ]
]

{ #category : 'visiting' }
CwBlob >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitBlob: self
]

{ #category : 'accessing' }
CwBlob >> bytes [

	^ bytes
]

{ #category : 'comparing' }
CwBlob >> hash [

	^ type hash bitXor: bytes hash
]

{ #category : 'printing' }
CwBlob >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: type;
		space;
		print: bytes size;
		nextPutAll: ' bytes)'
]

{ #category : 'accessing' }
CwBlob >> size [

	^ bytes size
]

{ #category : 'accessing' }
CwBlob >> type [

	^ type
]

{ #category : 'initialization' }
CwBlob >> type: aString bytes: aByteArray [

	type := aString.
	bytes := aByteArray
]

{ #category : 'converting' }
CwBlob >> utf8Decoded [

	^ bytes utf8Decoded
]
