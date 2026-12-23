Extension { #name : 'ExternalAddress' }

{ #category : '*CapnWeb' }
ExternalAddress >> acceptCapnWebVisitor: aVisitor [
	"My bytes are an address in the memory of this process, which is nobody else's business."

	^ aVisitor visitObject: self
]
