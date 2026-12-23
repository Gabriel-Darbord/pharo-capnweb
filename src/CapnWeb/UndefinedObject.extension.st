Extension { #name : 'UndefinedObject' }

{ #category : '*CapnWeb' }
UndefinedObject >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitNil: self
]
