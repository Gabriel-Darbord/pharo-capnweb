"
I am an object of JavaScript that came from the other side: an `OrderedDictionary`, equal to any other one with the same entries.

	(CwJsonReader parse: '{""name"":""Ada""}') at: 'name'

The other side chooses my keys, so I keep them in a `CwTable`. My copies do so too, and what `collect:`, `select:` and `reject:` answer.

A `Dictionary` or a `Set` that you fill with my keys has the hash of Pharo again. Do not do that with thousands of keys from a peer that you do not trust.
"
Class {
	#name : 'CwRecord',
	#superclass : 'OrderedDictionary',
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'enumerating' }
CwRecord >> collect: aBlock [

	^ self class newFrom: (self associations collect: [ :each | each key -> (aBlock value: each value) ])
]

{ #category : 'private' }
CwRecord >> dictionaryClass [

	^ CwTable
]

{ #category : 'enumerating' }
CwRecord >> select: aBlock [

	^ self class newFrom: (self associations select: [ :each | aBlock value: each value ])
]

{ #category : 'private' }
CwRecord >> species [
	"I am equal to any other ordered dictionary with the same entries."

	^ OrderedDictionary
]
