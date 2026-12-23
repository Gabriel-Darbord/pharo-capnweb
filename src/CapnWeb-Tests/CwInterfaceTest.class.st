Class {
	#name : 'CwInterfaceTest',
	#superclass : 'TestCase',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'helpers' }
CwInterfaceTest >> subclassWith: aCollectionOfSources [
	"Answer a class that is in no package."

	| class |
	class := CwVault newAnonymousSubclass.
	aCollectionOfSources do: [ :each | class compile: each ].
	^ class
]

{ #category : 'tests' }
CwInterfaceTest >> testChangeOfAMethodIsSeen [

	| class |
	class := self subclassWith: { 'one <capnwebCall: ''one''> ^ 1' }.
	self assert: ((CwInterface of: class) names includes: 'one').
	class compile: 'one ^ 1'.
	self deny: ((CwInterface of: class) names includes: 'one').
	class compile: 'one <capnwebProperty: ''one''> ^ 1'.
	self assert: (CwInterface of: class) names asArray equals: #( 'echo' 'hang' 'loop' 'name' 'one' 'square' )
]

{ #category : 'tests' }
CwInterfaceTest >> testClassChangesWhileAnObjectIsExposed [

	| class stub |
	class := self subclassWith: { 'one <capnwebCall: ''one''> ^ 1' }.
	stub := CwStub on: class new.
	self assert: ((stub call: 'one') wait: 1 second) equals: 1.
	class compile: 'one <capnwebCall: ''one''> ^ 11'.
	self assert: ((stub call: 'one') wait: 1 second) equals: 11.
	class compile: 'two <capnwebCall: ''two''> ^ 2'.
	self assert: ((stub call: 'two') wait: 1 second) equals: 2.
	class compile: 'one ^ 1'.
	self should: [ (stub call: 'one') wait: 1 second ] raise: CwError.
	stub release
]

{ #category : 'tests' }
CwInterfaceTest >> testErrorNamesTheWholePath [

	| stub |
	stub := CwStub on: CwVault new.
	self
		should: [ (stub / 'name' call: 'color') wait: 1 second ]
		raise: CwError
		whoseDescriptionIncludes: '''name.color'' is not a function.'
		description: 'The error does not name the path'.
	stub release
]

{ #category : 'tests' }
CwInterfaceTest >> testInheritedMethodIsExposed [

	self assert: (CwInterface of: (self subclassWith: #(  ))) names asArray equals: #( 'echo' 'hang' 'loop' 'name' 'square' )
]

{ #category : 'tests' }
CwInterfaceTest >> testMethodTakenAsAFunction [

	| stub function |
	stub := CwStub on: CwVault new.
	function := stub / 'square' wait: 1 second.
	self assert: ((function value: 7) wait: 1 second) equals: 49.
	self assert: (function / 'class' wait: 1 second) equals: CwUndefined default.
	stub release
]

{ #category : 'tests' }
CwInterfaceTest >> testMethodThatAnswersItsReceiverAnswersUndefined [

	| stub |
	stub := CwStub on: (self subclassWith: { 'nothing <capnwebCall: ''nothing''>' }) new.
	self assert: ((stub call: 'nothing') wait: 1 second) equals: CwUndefined default.
	stub release
]

{ #category : 'tests' }
CwInterfaceTest >> testNames [

	self assert: (CwInterface of: CwVault) names asArray equals: #( 'echo' 'hang' 'loop' 'name' 'square' )
]

{ #category : 'tests' }
CwInterfaceTest >> testNewMethodOfAnExposedClassIsSeen [

	| class |
	class := self subclassWith: #(  ).
	self deny: ((CwInterface of: class) names includes: 'one').
	class compile: 'one <capnwebCall: ''one''> ^ 1'.
	self assert: ((CwInterface of: class) names includes: 'one')
]

{ #category : 'tests' }
CwInterfaceTest >> testNothingOfAnOrdinaryClass [

	{
		Object.
		String.
		SmalltalkImage.
		CwVault class.
		CwStub } do: [ :each | self assertEmpty: (CwInterface of: each) names ]
]

{ #category : 'tests' }
CwInterfaceTest >> testOverriddenMethodIsNotExposedWithoutAPragma [
	"The subclass did not say that its method is safe."

	self
		assert: (CwInterface of: (self subclassWith: { 'square: aNumber ^ self secret' })) names asArray
		equals: #( 'echo' 'hang' 'loop' 'name' )
]

{ #category : 'tests' }
CwInterfaceTest >> testPropertyTakesNoArguments [

	self
		should: [ CwInterface of: (self subclassWith: { 'one: x <capnwebProperty: ''one''> ^ x' }) ]
		raise: Error
		whoseDescriptionIncludes: 'takes arguments'
		description: 'A property cannot take an argument'
]

{ #category : 'tests' }
CwInterfaceTest >> testSubclassTakesTheName [

	| class interface |
	class := self subclassWith: { 'cube: aNumber <capnwebCall: ''square''> ^ aNumber * aNumber * aNumber' }.
	interface := CwInterface of: class.
	self assert: (interface callNamed: 'square') selector equals: #cube:
]

{ #category : 'tests' }
CwInterfaceTest >> testUnknownNamesInOneTurn [
	"A message may ask for many names that do not exist. The class is read once for all of them, and again in the next turn."

	| class interface |
	class := self subclassWith: #(  ).
	interface := CwInterface of: class.
	CwTurn do: [
			self assert: (interface callNamed: 'one') isNil.
			class compile: 'one <capnwebCall: ''one''> ^ 1'.
			self assert: (interface callNamed: 'one') isNil ].
	CwTurn do: [ self assert: (interface callNamed: 'one') selector equals: #one ]
]
