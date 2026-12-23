Extension { #name : 'Semaphore' }

{ #category : '*CapnWeb' }
Semaphore >> acceptCapnWebVisitor: aVisitor [
	"I am a collection of processes only inside the virtual machine."

	^ aVisitor visitObject: self
]
