Extension { #name : 'ByteArray' }

{ #category : '*CapnWeb' }
ByteArray >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitBytes: self
]
