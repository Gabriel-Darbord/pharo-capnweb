Extension { #name : 'String' }

{ #category : '*CapnWeb' }
String >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitString: self
]
