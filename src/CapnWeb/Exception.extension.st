Extension { #name : 'Exception' }

{ #category : '*CapnWeb' }
Exception >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitException: self
]

{ #category : '*CapnWeb' }
Exception >> asCapnWebError [
	"Answer what the other side may know of me: that something went wrong here, and nothing else. `origin` lets the code of this side find me again."

	^ (CwError message: 'Internal error')
		  origin: self;
		  yourself
]
