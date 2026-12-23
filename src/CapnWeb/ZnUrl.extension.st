Extension { #name : 'ZnUrl' }

{ #category : '*CapnWeb' }
ZnUrl >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitUrl: (CwUrl text: self asString)
]
