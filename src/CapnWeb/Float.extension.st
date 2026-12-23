Extension { #name : 'Float' }

{ #category : '*CapnWeb' }
Float >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitFloat: self
]
