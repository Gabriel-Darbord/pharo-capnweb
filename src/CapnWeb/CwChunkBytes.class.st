"
I answer the bytes of a chunk: of a `ByteArray`, of a `CwTypedArray`, or of a string in UTF-8. Any other chunk is refused.

	CwChunkBytes new visit: 'text'
"
Class {
	#name : 'CwChunkBytes',
	#superclass : 'CwValueVisitor',
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'private' }
CwChunkBytes >> refuse: anObject [

	CwError typeError: 'A stream of bytes cannot have a chunk of another kind.'
]

{ #category : 'visiting' }
CwChunkBytes >> visitBytes: aByteArray [

	^ aByteArray
]

{ #category : 'visiting' }
CwChunkBytes >> visitString: aString [

	^ aString asCapnWebUtf8
]

{ #category : 'visiting' }
CwChunkBytes >> visitTypedArray: aCwTypedArray [

	^ aCwTypedArray bytes
]
