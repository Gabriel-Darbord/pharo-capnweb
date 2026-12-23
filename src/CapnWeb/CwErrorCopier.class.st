"
I copy an error that a call ends with. Nobody could release a reference in it, so I refuse all of them. A property that holds one is left out, as every property that cannot be sent.
"
Class {
	#name : 'CwErrorCopier',
	#superclass : 'CwCopier',
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'private' }
CwErrorCopier >> refuseReference [

	CwError signal: 'Can''t serialize RPC stubs in this context.'
]

{ #category : 'visiting' }
CwErrorCopier >> visitBlob: aCwBlob [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitBlock: aBlock [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitObject: anObject [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitPromise: aCwPromise [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitReadable: aCwReadableStream [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitStub: aCwStub [

	self refuseReference
]

{ #category : 'visiting' }
CwErrorCopier >> visitWritable: aCwWritableStream [

	self refuseReference
]
