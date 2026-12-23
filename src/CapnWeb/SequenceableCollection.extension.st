Extension { #name : 'SequenceableCollection' }

{ #category : '*CapnWeb' }
SequenceableCollection >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitSequence: self
]
