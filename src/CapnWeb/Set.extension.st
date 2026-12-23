Extension { #name : 'Set' }

{ #category : '*CapnWeb' }
Set >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitSet: self
]
