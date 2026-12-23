"
I am a table of a `CwSession`. My keys are the numbers of the protocol, and the other side chooses many of them.

	CwIdTable new at: -1 put: anImport

In Pharo two integers have the same hash if they differ by a multiple of 2^28. So I compute one as `CwTable` does for strings.
"
Class {
	#name : 'CwIdTable',
	#superclass : 'CwTable',
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'private' }
CwIdTable >> hashOf: anInteger [
	"A number of the protocol has at most 53 bits and a sign. I take it as two digits."

	^ (anInteger bitAnd: 16r3FFFFFF) * multiplier + (anInteger bitShift: -26) \\ self class prime
]
