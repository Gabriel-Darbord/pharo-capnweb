"
I am one entry in the table of what a session holds for the other side. `count` says how many times the other side got my number. When it gave all of them back, my hook is released.

`isPulled` is true once the other side asked for my value, which it does only once. `isReleasedWhenSent` is true for a write to a stream: nobody releases it.
"
Class {
	#name : 'CwExport',
	#superclass : 'Object',
	#instVars : [
		'hook',
		'count',
		'isPulled',
		'isReleasedWhenSent'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'instance creation' }
CwExport class >> hook: aCwHook [

	^ self new
		  hook: aCwHook;
		  yourself
]

{ #category : 'accessing' }
CwExport >> bePulled [

	isPulled := true
]

{ #category : 'accessing' }
CwExport >> beReleasedWhenSent [

	isReleasedWhenSent := true
]

{ #category : 'accessing' }
CwExport >> count [

	^ count
]

{ #category : 'references' }
CwExport >> giveBack: anInteger [
	"The other side gave my number back anInteger times. Answer whether it still holds it."

	count := count - anInteger.
	count = 0 ifTrue: [ hook release ].
	^ count > 0
]

{ #category : 'accessing' }
CwExport >> hook [

	^ hook
]

{ #category : 'accessing' }
CwExport >> hook: aCwHook [

	hook := aCwHook
]

{ #category : 'initialization' }
CwExport >> initialize [

	super initialize.
	count := 1.
	isPulled := false.
	isReleasedWhenSent := false
]

{ #category : 'testing' }
CwExport >> isPulled [

	^ isPulled
]

{ #category : 'testing' }
CwExport >> isReleasedWhenSent [

	^ isReleasedWhenSent
]
