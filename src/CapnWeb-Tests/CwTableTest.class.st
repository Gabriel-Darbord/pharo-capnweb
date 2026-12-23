"
I check the dictionaries whose keys the other side chooses: that keys which collide in Pharo do not collide there, and that they are dictionaries like any other.
"
Class {
	#name : 'CwTableTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Values',
	#package : 'CapnWeb-Tests',
	#tag : 'Values'
}

{ #category : 'asserting' }
CwTableTest >> assertSpread: aCollection in: aCwTable [
	"The keys have one hash in Pharo, and nearly all of them another one in the table."

	self assert: (aCollection collect: [ :each | each hash ] as: Set) size equals: 1.
	self assert: (aCollection collect: [ :each | aCwTable hashOf: each ] as: Set) size > (aCollection size - 5)
]

{ #category : 'tests' }
CwTableTest >> testCopyIsIndependent [

	| record copy |
	record := CwRecord new
		          at: 'a' put: 1;
		          yourself.
	copy := record copy.
	copy at: 'a' put: 2.
	copy at: 'b' put: 3.
	self assert: record associations equals: { ('a' -> 1) }.
	self assert: copy associations equals: {
			('a' -> 2).
			('b' -> 3) }
]

{ #category : 'tests' }
CwTableTest >> testEqualToAnyOrderedDictionary [

	| pairs record dictionary |
	pairs := #( 'name' 'Ada' 'age' 36 ).
	record := CwRecord newFromPairs: pairs.
	dictionary := OrderedDictionary newFromPairs: pairs.
	self assert: record equals: dictionary.
	self assert: dictionary equals: record.
	self assert: record hash equals: dictionary hash.
	record at: 'age' put: 37.
	self deny: record equals: dictionary
]

{ #category : 'tests' }
CwTableTest >> testFindAnyKindOfString [
	"Pharo keeps the same text as a string with one byte, or with four, for each character, or as a symbol."

	| record |
	record := CwRecord new.
	record at: 'name' put: 1.
	self assert: (record at: #name) equals: 1.
	self assert: (record at: 'name' asWideString) equals: 1.
	record at: 'name' asWideString put: 2.
	self assert: record size equals: 1.
	self assert: (record at: 'name') equals: 2
]

{ #category : 'tests' }
CwTableTest >> testKeysOfOtherKinds [

	| record |
	record := CwRecord new.
	record
		at: 1 put: 'one';
		at: nil put: 'nothing';
		at: 1 / 2 put: 'half'.
	self assert: (record at: 1.0) equals: 'one'.
	self assert: (record at: nil) equals: 'nothing'.
	self assert: (record at: 0.5) equals: 'half'
]

{ #category : 'tests' }
CwTableTest >> testNumbersDoNotCollide [

	| table numbers |
	numbers := CwAttack numbersThatCollide: 5000.
	table := CwIdTable new.
	self assertSpread: numbers in: table.
	numbers do: [ :each | table at: each put: each negated ].
	numbers do: [ :each | self assert: (table at: each) equals: each negated ].
	self deny: (table includesKey: -1)
]

{ #category : 'tests' }
CwTableTest >> testOldTableAfterAStart [
	"A new start of the image changes the secret for new tables only."

	| old new |
	old := CwRecord newFromPairs: #( 'a' 1 'b' 2 ).
	CwTable startUp: true.
	new := CwRecord newFromPairs: #( 'a' 1 'b' 2 ).
	self deny: (old dictionary hashOf: 'a') equals: (new dictionary hashOf: 'a').
	self assert: (old at: 'b') equals: 2.
	old at: 'c' put: 3.
	self assert: (old copy at: 'c') equals: 3.
	self deny: old equals: new
]

{ #category : 'tests' }
CwTableTest >> testRecordsMadeFromARecord [

	| record |
	record := CwRecord newFromPairs: #( 'a' 1 'b' 2 'c' 3 ).
	{
		(record collect: [ :each | each * 2 ]).
		(record select: [ :each | each odd ]).
		(record reject: [ :each | each odd ]).
		record copy } with: #( #( 2 4 6 ) #( 1 3 ) #( 2 ) #( 1 2 3 ) ) do: [ :each :values |
			self assert: each class identicalTo: CwRecord.
			self assert: each values asArray equals: values ]
]

{ #category : 'tests' }
CwTableTest >> testRemoveKeysThatCollide [

	| table keys |
	keys := CwAttack keysThatCollide: 10.
	table := CwTable new.
	keys do: [ :each | table at: each put: each size ].
	keys withIndexDo: [ :each :index | index odd ifTrue: [ table removeKey: each ] ].
	table rehash.
	self assert: table size equals: 512.
	keys withIndexDo: [ :each :index | self assert: (table includesKey: each) equals: index even ]
]

{ #category : 'tests' }
CwTableTest >> testStringsDoNotCollide [

	| keys |
	keys := CwAttack keysThatCollide: 12.
	self assertSpread: keys in: CwTable new.
	self assertSpread: (keys collect: [ :each | each , (Character value: 16r4E00) asString ]) in: CwTable new.
	self assertSpread: (keys collect: [ :each | 'the same begin {1} and end' format: { each } ]) in: CwTable new
]
