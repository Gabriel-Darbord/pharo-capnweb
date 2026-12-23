Extension { #name : 'Integer' }

{ #category : '*CapnWeb' }
Integer >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitInteger: self
]
