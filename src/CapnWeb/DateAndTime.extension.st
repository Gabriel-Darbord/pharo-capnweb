Extension { #name : 'DateAndTime' }

{ #category : '*CapnWeb' }
DateAndTime >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitDate: self
]
