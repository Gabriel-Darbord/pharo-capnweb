Extension { #name : 'SmallDictionary' }

{ #category : '*CapnWeb' }
SmallDictionary >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitDictionary: self
]
