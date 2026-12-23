Extension { #name : 'Object' }

{ #category : '*CapnWeb' }
Object >> acceptCapnWebVisitor: aVisitor [
	"Tell aVisitor what I am for Cap'n Web. By default I am an object, which is sent only if its class exposes something."

	^ aVisitor visitObject: self
]
