"
I visit a whole message, down to a limited depth.

Some values are not there yet when I visit them: a promise takes a place in the message, and its result is put there before anybody sees the message. So I know at any moment where the visited value goes: `placer` is a block that puts a value at a place of the container, and `place` is that place.
"
Class {
	#name : 'CwTreeVisitor',
	#superclass : 'CwValueVisitor',
	#instVars : [
		'limits',
		'depth',
		'placer',
		'place'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'accessing' }
CwTreeVisitor >> depth: anInteger [
	"The depth at which the visited value stands in the message."

	depth := anInteger
]

{ #category : 'initialization' }
CwTreeVisitor >> initialize [

	super initialize.
	depth := 0.
	limits := CwLimits default
]

{ #category : 'accessing' }
CwTreeVisitor >> limits: aCwLimits [

	limits := aCwLimits
]

{ #category : 'private' }
CwTreeVisitor >> signalTooDeep [

	self subclassResponsibility
]

{ #category : 'visiting' }
CwTreeVisitor >> visit: anObject as: aString [
	"Visit a part of a value where nothing can be put later, such as the key of a map. aString says what it is."

	^ self visit: anObject at: aString placer: nil
]

{ #category : 'visiting' }
CwTreeVisitor >> visit: anObject at: aKey placer: aBlock [
	"Visit a part of a value, one level deeper. aBlock puts another value at the same key."

	| outerPlacer outerPlace result |
	depth + 1 >= limits maxDepth ifTrue: [ self signalTooDeep ].
	outerPlacer := placer.
	outerPlace := place.
	placer := aBlock.
	place := aKey.
	depth := depth + 1.
	result := self visit: anObject.
	depth := depth - 1.
	placer := outerPlacer.
	place := outerPlace.
	^ result
]

{ #category : 'visiting' }
CwTreeVisitor >> visitEach: aSequenceableCollection [

	^ self visitEach: aSequenceableCollection into: (Array new: aSequenceableCollection size)
]

{ #category : 'visiting' }
CwTreeVisitor >> visitEach: aSequenceableCollection into: anArray [
	"Both may be the same."

	| putter |
	putter := [ :index :value | anArray at: index put: value ].
	aSequenceableCollection withIndexDo: [ :each :index | anArray at: index put: (self visit: each at: index placer: putter) ].
	^ anArray
]
