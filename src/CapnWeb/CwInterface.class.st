"
I know what a class exposes to the other side: the methods that say so themselves, with a pragma that also gives the name.

	Counter >> increment: anInteger
		<capnwebCall: 'increment'>
		^ value := value + (anInteger ifNil: [ 1 ])

	Counter >> value
		<capnwebProperty: 'value'>
		^ value

	Counter >> goAway
		<capnwebRelease>
		file close

A call takes as many arguments as the method has, and nil for those that are missing. A property takes none. The method with `capnwebRelease` runs when the other side has released its last reference to the object.

A method counts if the class would really run it. So a method that is overridden without a pragma is exposed no more, and nothing comes from `Object` unless it is overridden with one. A name from the other side is only looked up in my tables. It is never made into a selector.

	(CwInterface of: Counter) names

When a method of the class changes, I read the pragmas again before the next call. So you can write a class while a server runs. I also read them again for a name that I do not know, but only once in a turn: `turnNumber` is the turn in which I did. A message that asks for ten thousand unknown names must not cost ten thousand readings.
"
Class {
	#name : 'CwInterface',
	#superclass : 'Object',
	#instVars : [
		'targetClass',
		'calls',
		'properties',
		'releaseMethod',
		'turnNumber'
	],
	#category : 'CapnWeb-Exposure',
	#package : 'CapnWeb',
	#tag : 'Exposure'
}

{ #category : 'instance creation' }
CwInterface class >> of: aClass [

	^ self new
		  targetClass: aClass;
		  yourself
]

{ #category : 'private' }
CwInterface >> add: aPragma of: aCompiledMethod [

	aPragma selector == #capnwebRelease ifTrue: [ releaseMethod ifNil: [ releaseMethod := aCompiledMethod ] ].
	aPragma selector == #capnwebCall: ifTrue: [ calls at: aPragma arguments first asString ifAbsentPut: [ aCompiledMethod ] ].
	aPragma selector == #capnwebProperty: ifTrue: [
			aCompiledMethod numArgs = 0 ifFalse: [
				self error: ('{1} is exposed as a property, but takes arguments' format: { aCompiledMethod }) ].
			properties at: aPragma arguments first asString ifAbsentPut: [ aCompiledMethod ] ]
]

{ #category : 'accessing' }
CwInterface >> callNamed: aName [
	"Answer the method to call, or nil."

	^ self methodAt: aName in: [ calls ]
]

{ #category : 'private' }
CwInterface >> isCurrent: aCompiledMethod [
	"Answer whether this is still the method that the class would run."

	^ (targetClass lookupSelector: aCompiledMethod selector) == aCompiledMethod
]

{ #category : 'testing' }
CwInterface >> isEmpty [

	^ calls isEmpty and: [ properties isEmpty ]
]

{ #category : 'private' }
CwInterface >> methodAt: aName in: aBlock [
	"aBlock answers one of my tables. If the class may have changed since I read it, read it again."

	| method |
	method := aBlock value at: aName ifAbsent: [ nil ].
	method ifNil: [ turnNumber = CwTurn number ifTrue: [ ^ nil ] ] ifNotNil: [ (self isCurrent: method) ifTrue: [ ^ method ] ].
	self readPragmas.
	turnNumber := CwTurn number.
	^ aBlock value at: aName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
CwInterface >> names [
	"Answer all the names that the other side can use."

	^ (calls keys , properties keys) sorted
]

{ #category : 'printing' }
CwInterface >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: targetClass;
		nextPut: $)
]

{ #category : 'accessing' }
CwInterface >> propertyNamed: aName [
	"Answer the method that answers the property, or nil."

	^ self methodAt: aName in: [ properties ]
]

{ #category : 'private' }
CwInterface >> readPragmas [
	"The class itself goes before its superclasses."

	calls := Dictionary new.
	properties := Dictionary new.
	releaseMethod := nil.
	targetClass withAllSuperclassesDo: [ :class |
			class methodsDo: [ :method |
				(method hasProperties and: [ self isCurrent: method ]) ifTrue: [ method pragmas do: [ :pragma | self add: pragma of: method ] ] ] ]
]

{ #category : 'accessing' }
CwInterface >> releaseMethod [

	^ releaseMethod
]

{ #category : 'initialization' }
CwInterface >> targetClass: aClass [

	targetClass := aClass.
	self readPragmas
]
