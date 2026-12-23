"
I compare `CwBase64` with what Zinc does.
"
Class {
	#name : 'CwBase64Test',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Values',
	#package : 'CapnWeb-Tests',
	#tag : 'Values'
}

{ #category : 'tests' }
CwBase64Test >> testSameAsZinc [

	| random |
	random := Random seed: 42.
	0 to: 300 do: [ :size |
			| bytes text |
			bytes := ByteArray new: size.
			1 to: size do: [ :index | bytes at: index put: (random nextInteger: 256) - 1 ].
			text := bytes base64Encoded.
			self assert: (CwBase64 encode: bytes) equals: (text copyWithout: $=).
			self assert: (CwBase64 decode: text) equals: bytes.
			self assert: (CwBase64 decode: (text copyWithout: $=)) equals: bytes ]
]

{ #category : 'tests' }
CwBase64Test >> testSpaceBetweenTheDigits [

	self assert: (CwBase64 decode: 'aGVs bG8') equals: 'hello' asByteArray
]

{ #category : 'tests' }
CwBase64Test >> testWrongText [

	#( 'aGVs*bG8' 'aGVsbG8*' 'aGVs*G8aa' 'a' 'aGVsb' 'aG=Vs' ) do: [ :each |
		self should: [ CwBase64 decode: each ] raise: ZnCharacterEncodingError ]
]
