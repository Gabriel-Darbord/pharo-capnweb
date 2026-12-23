Extension { #name : 'String' }

{ #category : '*CapnWeb' }
String >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitString: self
]

{ #category : '*CapnWeb' }
String >> asCapnWebUtf8 [
	"Answer my bytes. JSON can carry one half of a pair that makes a character in UTF-16. UTF-8 has no bytes for it, and JavaScript writes the replacement character instead."

	self isAsciiString ifTrue: [ ^ self asByteArray ].
	self isWideString ifFalse: [ ^ self utf8Encoded ].
	^ (self collect: [ :each |
			   (each asInteger between: 16rD800 and: 16rDFFF)
				   ifTrue: [ 16rFFFD asCharacter ]
				   ifFalse: [ each ] ]) utf8Encoded
]
