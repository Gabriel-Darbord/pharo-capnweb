Extension { #name : 'ZnHeaders' }

{ #category : '*CapnWeb' }
ZnHeaders >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitHeaders: (CwHeaders fromZnHeaders: self)
]
