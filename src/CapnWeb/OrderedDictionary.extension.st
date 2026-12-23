Extension { #name : 'OrderedDictionary' }

{ #category : '*CapnWeb' }
OrderedDictionary >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitDictionary: self
]
