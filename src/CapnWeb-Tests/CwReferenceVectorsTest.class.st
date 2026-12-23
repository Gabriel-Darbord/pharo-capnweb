Class {
	#name : 'CwReferenceVectorsTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Values',
	#package : 'CapnWeb-Tests',
	#tag : 'Values'
}

{ #category : 'tests' }
CwReferenceVectorsTest >> testCount [
	"Every line of the table is supported. A line that is not would be named here, with its reason."

	self assert: CwReferenceVectors texts size equals: 34
]

{ #category : 'tests' }
CwReferenceVectorsTest >> testReadAndWriteAgain [

	CwReferenceVectors texts do: [ :each | self assert: (CapnWeb serialize: (CapnWeb deserialize: each)) equals: each ]
]

{ #category : 'tests' }
CwReferenceVectorsTest >> testTableHoldsEveryKindOfValue [
	"The kinds of values that the table shows, by the name of their instruction. If the reference adds one, this fails."

	| tags |
	tags := CwReferenceVectors texts
		        collect: [ :each | CwJsonReader parse: each ]
		        thenSelect: [ :each | each isArray and: [ each first isString ] ].
	self
		assertCollection: (tags collect: [ :each | each first ] as: Set)
		hasSameElements:
		#( 'set' 'map' 'bigint' 'date' 'bytes' 'undefined' 'error' 'inf' '-inf' 'nan' 'url' 'regexp' 'headers' 'request' 'response' )
]
