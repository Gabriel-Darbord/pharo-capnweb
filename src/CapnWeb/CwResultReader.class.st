"
I replace the promises in an array or in a dictionary by their results.

	CwResultReader resultsIn: { api call: 'square' with: 3. 'text' }.

I ask for all of them before I wait for the first one, so that they share one round trip.
"
Class {
	#name : 'CwResultReader',
	#superclass : 'CwValueVisitor',
	#instVars : [
		'promiseBlock'
	],
	#category : 'CapnWeb-Stubs',
	#package : 'CapnWeb',
	#tag : 'Stubs'
}

{ #category : 'reading' }
CwResultReader class >> fetch: anObject [
	"Ask for the result of every promise in anObject, and do not wait."

	self new
		promiseBlock: [ :promise |
				promise fetch.
				promise ];
		visit: anObject
]

{ #category : 'reading' }
CwResultReader class >> resultsIn: anObject [
	"Answer anObject with the result of each promise in the place of the promise."

	self fetch: anObject.
	^ self new
		  promiseBlock: [ :promise | promise wait ];
		  visit: anObject
]

{ #category : 'accessing' }
CwResultReader >> promiseBlock: aBlock [
	"aBlock takes each promise, and answers what goes in its place."

	promiseBlock := aBlock
]

{ #category : 'private' }
CwResultReader >> refuse: anObject [
	"Every other value stays as it is."

	^ anObject
]

{ #category : 'visiting' }
CwResultReader >> visitDictionary: aDictionary [

	^ aDictionary collect: [ :each | self visit: each ]
]

{ #category : 'visiting' }
CwResultReader >> visitPromise: aCwPromise [

	^ promiseBlock value: aCwPromise
]

{ #category : 'visiting' }
CwResultReader >> visitSequence: aSequenceableCollection [

	^ aSequenceableCollection collect: [ :each | self visit: each ]
]
