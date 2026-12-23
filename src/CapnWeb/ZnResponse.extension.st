Extension { #name : 'ZnResponse' }

{ #category : '*CapnWeb' }
ZnResponse >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitResponse: (CwResponse fromZnResponse: self)
]
