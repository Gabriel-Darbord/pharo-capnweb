"
I run the examples of `CwExample`, so that what the documentation shows stays true.
"
Class {
	#name : 'CwExampleTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Base',
	#package : 'CapnWeb-Tests',
	#tag : 'Base'
}

{ #category : 'tests' }
CwExampleTest >> testExamples [

	self assert: CwExample friend equals: #( 'Ada' 'Alan' ).
	self assert: CwExample friendsOfAda equals: #( 'Alan' 'Grace' ).
	self assert: CwExample counter equals: 6.
	self assert: CwExample callback equals: #( 1 2 3 ).
	self assert: CwExample promises equals: 'There is no such user.'.
	self assert: CwExample stream equals: 500500
]

{ #category : 'tests' }
CwExampleTest >> testNoExampleIsForgotten [

	| test |
	test := self class >> #testExamples.
	CwExample class methods
		select: [ :each | each hasPragmaNamed: #example ]
		thenDo: [ :each | self assert: (test sendsSelector: each selector) ]
]

{ #category : 'tests' }
CwExampleTest >> testPage [

	| server page |
	server := CwExample startOn: 0.
	[ server isListening ] whileFalse: [ 1 milliSecond wait ].
	page := [ ZnClient new get: 'http://127.0.0.1:' , server serverSocket localPort asString , '/page' ] ensure: [ server stop ].
	self assert: (page includesSubstring: 'newHttpBatchRpcSession("/api")')
]
