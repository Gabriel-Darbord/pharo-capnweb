Extension { #name : 'CompiledCode' }

{ #category : '*CapnWeb' }
CompiledCode >> acceptCapnWebVisitor: aVisitor [
	"I am a collection of bytecodes only inside the virtual machine."

	^ aVisitor visitObject: self
]
