Extension { #name : 'BlockClosure' }

{ #category : '*CapnWeb' }
BlockClosure >> acceptCapnWebVisitor: aVisitor [
	"The other side gets me as a function that it can call."

	^ aVisitor visitBlock: self
]
