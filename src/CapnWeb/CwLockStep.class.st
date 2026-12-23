"
I let one chunk after the other go to a stream of this image: the next one waits for the answer to the last one.

I am the simplest of the three objects that say how much may be on its way. `sent:` answers whether the writer has to wait now, and `acknowledged:` whether it may go on. `isAnswered` is false if no answer ever comes.
"
Class {
	#name : 'CwLockStep',
	#superclass : 'Object',
	#instVars : [
		'waiting'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'writing' }
CwLockStep >> acknowledged: aCwWrite [
	"Answer whether the writer may go on."

	waiting := waiting - 1.
	^ waiting = 0
]

{ #category : 'writing' }
CwLockStep >> failed: aCwWrite [

	waiting := waiting - 1
]

{ #category : 'initialization' }
CwLockStep >> initialize [

	super initialize.
	waiting := 0
]

{ #category : 'testing' }
CwLockStep >> isAnswered [
	"Answer whether the writer hears what became of its chunks."

	^ true
]

{ #category : 'writing' }
CwLockStep >> sent: aCwWrite [
	"Answer whether the writer has to wait now."

	waiting := waiting + 1.
	^ true
]
