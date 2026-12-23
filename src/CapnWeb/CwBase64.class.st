"
I turn the Base64 text of a message into bytes, and bytes into such a text, without the padding at the end.

	CwBase64 encode: #[ 104 101 108 108 111 ]. ""'aGVsbG8'""
	CwBase64 decode: 'aGVsbG8'

Zinc can do that too. But this happens in a turn, while every other session waits, and I am several times as fast. I know nothing but the 64 digits. A text with anything else goes to Zinc, which skips white space and refuses the rest.

My class side has the `values` of the digits, by their code. Any other character has a value that is greater than three bytes.
"
Class {
	#name : 'CwBase64',
	#superclass : 'Object',
	#classInstVars : [
		'values'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'decoding' }
CwBase64 class >> decode: aString [
	"Answer the bytes, or signal an error. By default Zinc skips every character that it does not know."

	| text |
	text := aString trimRight: [ :each | each = $= ].
	^ (self decodeDigits: text) ifNil: [
			  text := text reject: #isSeparator.
			  ZnBase64Encoder new
				  whitespace: #separator;
				  decode: text , (String new: text size negated \\ 4 withAll: $=) ]
]

{ #category : 'private' }
CwBase64 class >> decodeDigits: aString [
	"Four digits make three bytes, and the two or three digits of an incomplete group one or two. Answer nil if there is anything but digits."

	| bytes group table |
	(aString isWideString or: [ aString size \\ 4 = 1 ]) ifTrue: [ ^ nil ].
	table := self values.
	bytes := ByteArray new: aString size * 3 // 4.
	1 to: aString size // 4 do: [ :index |
			| start target |
			start := index * 4.
			group := ((table at: (aString byteAt: start - 3) + 1) bitShift: 18)
			         + ((table at: (aString byteAt: start - 2) + 1) bitShift: 12)
			         + ((table at: (aString byteAt: start - 1) + 1) bitShift: 6) + (table at: (aString byteAt: start) + 1).
			group > 16rFFFFFF ifTrue: [ ^ nil ].
			target := index * 3.
			bytes at: target - 2 put: (group bitShift: -16).
			bytes at: target - 1 put: ((group bitShift: -8) bitAnd: 255).
			bytes at: target put: (group bitAnd: 255) ].
	aString size \\ 4 = 0 ifTrue: [ ^ bytes ].
	group := (aString last: aString size \\ 4) inject: 0 into: [ :sum :each | sum * 64 + (table at: each asInteger + 1) ].
	group > 16r3FFFF ifTrue: [ ^ nil ].
	aString size \\ 4 = 2 ifTrue: [
			bytes at: bytes size put: (group bitShift: -4).
			^ bytes ].
	bytes at: bytes size - 1 put: (group bitShift: -10).
	bytes at: bytes size put: ((group bitShift: -2) bitAnd: 255).
	^ bytes
]

{ #category : 'accessing' }
CwBase64 class >> digits [

	^ 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' asByteArray
]

{ #category : 'encoding' }
CwBase64 class >> encode: aByteArray [
	"Three bytes make four digits. One or two bytes at the end make two or three. Pharo writes codes faster than characters."

	| text digits group rest |
	digits := self digits.
	text := ByteArray new: (aByteArray size * 4 / 3) ceiling.
	1 to: aByteArray size // 3 do: [ :index |
			| start target |
			start := index * 3.
			group := ((aByteArray at: start - 2) bitShift: 16) + ((aByteArray at: start - 1) bitShift: 8) + (aByteArray at: start).
			target := index * 4.
			text at: target - 3 put: (digits at: (group bitShift: -18) + 1).
			text at: target - 2 put: (digits at: ((group bitShift: -12) bitAnd: 63) + 1).
			text at: target - 1 put: (digits at: ((group bitShift: -6) bitAnd: 63) + 1).
			text at: target put: (digits at: (group bitAnd: 63) + 1) ].
	rest := aByteArray size \\ 3.
	rest = 0 ifTrue: [ ^ text asString ].
	group := (aByteArray at: aByteArray size - rest + 1) bitShift: 16.
	rest = 2 ifTrue: [
			group := group + (aByteArray last bitShift: 8).
			text at: text size put: (digits at: ((group bitShift: -6) bitAnd: 63) + 1) ].
	text at: text size - rest put: (digits at: (group bitShift: -18) + 1).
	text at: text size - rest + 1 put: (digits at: ((group bitShift: -12) bitAnd: 63) + 1).
	^ text asString
]

{ #category : 'class initialization' }
CwBase64 class >> initialize [
	"Forget the table when I am loaded again."

	values := nil
]

{ #category : 'accessing' }
CwBase64 class >> values [

	^ values ifNil: [
			  | table |
			  table := Array new: 256 withAll: 16r1000000.
			  self digits withIndexDo: [ :each :index | table at: each + 1 put: index - 1 ].
			  values := table ]
]
