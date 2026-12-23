Extension { #name : 'ZnRequest' }

{ #category : '*CapnWeb' }
ZnRequest >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitRequest: (CwRequest fromZnRequest: self)
]
