Extension { #name : 'Text' }

{ #category : '*CapnWeb' }
Text >> acceptCapnWebVisitor: aVisitor [
	"My attributes would be lost. Send my string instead."

	^ aVisitor visitObject: self
]
