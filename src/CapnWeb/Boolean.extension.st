Extension { #name : 'Boolean' }

{ #category : '*CapnWeb' }
Boolean >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitBoolean: self
]
