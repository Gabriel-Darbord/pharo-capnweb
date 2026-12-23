"
I hold what a request and a response of the Fetch API have in common: headers and a body.

The body is nil, a string, a `ByteArray` or a `CwReadableStream`. JavaScript always sends a stream. `contents` answers all the bytes of any of them.
"
Class {
	#name : 'CwMessageBody',
	#superclass : 'Object',
	#instVars : [
		'headers',
		'body'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'comparing' }
CwMessageBody >> = anObject [

	^ self species = anObject species and: [ headers = anObject headers and: [ body = anObject body ] ]
]

{ #category : 'converting' }
CwMessageBody >> asZnEntity [

	| type |
	type := ZnMimeType fromString: (headers at: 'content-type' ifAbsent: [ 'application/octet-stream' ]).
	^ (ZnByteArrayEntity type: type)
		  bytes: self contents;
		  yourself
]

{ #category : 'accessing' }
CwMessageBody >> body [

	^ body
]

{ #category : 'accessing' }
CwMessageBody >> body: anObject [
	"nil, a string, a `ByteArray` or a `CwReadableStream`."

	body := anObject
]

{ #category : 'accessing' }
CwMessageBody >> contents [
	"Answer all the bytes of the body. If it is a stream, this waits for the end of it, and keeps the bytes."

	(body isKindOf: CwReadableStream) ifTrue: [ body := body bytes ].
	body ifNil: [ ^ #[  ] ].
	^ body isString
		  ifTrue: [ body asCapnWebUtf8 ]
		  ifFalse: [ body asByteArray ]
]

{ #category : 'initialization' }
CwMessageBody >> fillFromZnMessage: aZnMessage [

	headers := CwHeaders fromZnHeaders: aZnMessage headers.
	aZnMessage hasEntity ifTrue: [ body := aZnMessage contents ]
]

{ #category : 'comparing' }
CwMessageBody >> hash [

	^ headers hash bitXor: body hash
]

{ #category : 'accessing' }
CwMessageBody >> headerAt: aString put: aValue [

	^ headers at: aString put: aValue
]

{ #category : 'accessing' }
CwMessageBody >> headers [

	^ headers
]

{ #category : 'accessing' }
CwMessageBody >> headers: aCwHeaders [

	headers := aCwHeaders
]

{ #category : 'initialization' }
CwMessageBody >> initialize [

	super initialize.
	headers := CwHeaders new
]

{ #category : 'copying' }
CwMessageBody >> postCopy [

	super postCopy.
	headers := headers copy
]

{ #category : 'accessing' }
CwMessageBody >> text [

	^ self contents utf8Decoded
]
