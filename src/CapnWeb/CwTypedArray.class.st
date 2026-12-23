"
I am one of the byte containers of JavaScript other than `Uint8Array`, which is a `ByteArray` in Pharo. I keep the name of the container and its bytes, the lowest byte of each element first.

	(CwTypedArray type: 'Float32Array' withAll: #(1.5 -2)) elements.
	CwTypedArray type: 'ArrayBuffer' bytes: #[1 2 3]
"
Class {
	#name : 'CwTypedArray',
	#superclass : 'Object',
	#instVars : [
		'typeName',
		'bytes'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'accessing' }
CwTypedArray class >> elementSizes [
	"Every container of bytes that the protocol names, with the number of bytes of an element."

	^ Dictionary newFromPairs:
		  #( 'ArrayBuffer' 1 'DataView' 1 'Int8Array' 1 'Uint8Array' 1 'Uint8ClampedArray' 1 'Int16Array' 2 'Uint16Array' 2 'Int32Array'
		     4 'Uint32Array' 4 'BigInt64Array' 8 'BigUint64Array' 8 'Float32Array' 4 'Float64Array' 8 )
]

{ #category : 'instance creation' }
CwTypedArray class >> type: aString bytes: aByteArray [
	"Signal a TypeError if aString names no container, or if the last element is not complete."

	| size |
	size := self elementSizes at: aString ifAbsent: [ CwError typeError: 'Unknown bytes type marker: ' , (aString truncateTo: 64) ].
	aByteArray size \\ size = 0 ifFalse: [
			CwError typeError: ('Invalid byte length {1} for {2}; expected a multiple of {3}' format: {
						 aByteArray size.
						 aString.
						 size }) ].
	^ self new
		  typeName: aString bytes: aByteArray;
		  yourself
]

{ #category : 'instance creation' }
CwTypedArray class >> type: aString withAll: aCollectionOfNumbers [

	^ (self type: aString bytes: #[  ])
		  elements: aCollectionOfNumbers;
		  yourself
]

{ #category : 'comparing' }
CwTypedArray >> = anObject [

	^ self species = anObject species and: [ typeName = anObject typeName and: [ bytes = anObject bytes ] ]
]

{ #category : 'visiting' }
CwTypedArray >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitTypedArray: self
]

{ #category : 'accessing' }
CwTypedArray >> bytes [

	^ bytes
]

{ #category : 'private' }
CwTypedArray >> elementFrom: aWord [

	| bits |
	bits := self elementSize * 8.
	self isFloat ifTrue: [
			^ bits = 32
				  ifTrue: [ Float fromIEEE32Bit: aWord ]
				  ifFalse: [ Float fromIEEE64Bit: aWord ] ].
	^ (self isSigned and: [ (aWord bitAt: bits) = 1 ])
		  ifTrue: [ aWord - (1 bitShift: bits) ]
		  ifFalse: [ aWord ]
]

{ #category : 'accessing' }
CwTypedArray >> elementSize [

	^ self class elementSizes at: typeName
]

{ #category : 'accessing' }
CwTypedArray >> elements [
	"Answer the numbers that JavaScript sees. An `ArrayBuffer` and a `DataView` have bytes."

	| size |
	size := self elementSize.
	^ (1 to: bytes size by: size) collect: [ :start | self elementFrom: (self wordAt: start size: size) ]
]

{ #category : 'initialization' }
CwTypedArray >> elements: aCollection [

	| size |
	size := self elementSize.
	bytes := ByteArray streamContents: [ :out |
			         aCollection do: [ :each |
					         | word |
					         word := self wordFrom: each.
					         1 to: size do: [ :index | out nextPut: (word byteAt: index) ] ] ]
]

{ #category : 'comparing' }
CwTypedArray >> hash [

	^ typeName hash bitXor: bytes hash
]

{ #category : 'testing' }
CwTypedArray >> isFloat [

	^ typeName beginsWith: 'Float'
]

{ #category : 'testing' }
CwTypedArray >> isSigned [

	^ #( 'Int8Array' 'Int16Array' 'Int32Array' 'BigInt64Array' ) includes: typeName
]

{ #category : 'copying' }
CwTypedArray >> postCopy [

	super postCopy.
	typeName := typeName copy.
	bytes := bytes copy
]

{ #category : 'printing' }
CwTypedArray >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: typeName;
		space;
		print: bytes size;
		nextPutAll: ' bytes)'
]

{ #category : 'accessing' }
CwTypedArray >> typeName [

	^ typeName
]

{ #category : 'initialization' }
CwTypedArray >> typeName: aString bytes: aByteArray [

	typeName := aString.
	bytes := aByteArray
]

{ #category : 'private' }
CwTypedArray >> wordAt: start size: size [

	| word |
	word := 0.
	start + size - 1 to: start by: -1 do: [ :index | word := (word bitShift: 8) + (bytes at: index) ].
	^ word
]

{ #category : 'private' }
CwTypedArray >> wordFrom: aNumber [

	| bits word |
	bits := self elementSize * 8.
	self isFloat ifTrue: [
			^ bits = 32
				  ifTrue: [ aNumber asFloat asIEEE32BitWord ]
				  ifFalse: [ aNumber asFloat asIEEE64BitWord ] ].
	word := aNumber asInteger bitAnd: (1 bitShift: bits) - 1.
	(self elementFrom: word) = aNumber ifFalse: [
			CwError rangeError: ('{1} does not fit in the elements of {2}' format: {
						 aNumber.
						 typeName }) ].
	^ word
]
