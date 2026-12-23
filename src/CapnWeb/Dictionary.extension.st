Extension { #name : 'Dictionary' }

{ #category : '*CapnWeb' }
Dictionary >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitDictionary: self
]
