"
I am a `Blob` of JavaScript: bytes and a media type.

	CwBlob type: 'image/png' bytes: #[1 2 3]

My bytes never change: I keep a copy, and `bytes` answers another one.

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
	"The blob gets bytes of its own, as in JavaScript."

	^ self new
		  type: aString bytes: aByteArray copy;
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
	"Answer a copy: a blob never changes."

	^ bytes copy
]

{ #category : 'comparing' }
CwBlob >> hash [

	^ type hash bitXor: bytes hash
]

{ #category : 'copying' }
CwBlob >> postCopy [
	"Nobody can change the bytes, so both have the same ones."

	super postCopy.
	type := type copy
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
CwBlob >> readStream [

	^ bytes readStream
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
