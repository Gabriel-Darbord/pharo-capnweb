"
I am one exposed method of an object, taken as a function. The other side gets me when it reads the name of a method as if it were a property, such as `let square = api.square`.

`owner` is the target of the object.
"
Class {
	#name : 'CwMethodTarget',
	#superclass : 'CwTarget',
	#instVars : [
		'owner',
		'name'
	],
	#category : 'CapnWeb-Exposure',
	#package : 'CapnWeb',
	#tag : 'Exposure'
}

{ #category : 'instance creation' }
CwMethodTarget class >> name: aString of: aCwTarget [

	^ self new
		  name: aString of: aCwTarget;
		  yourself
]

{ #category : 'calling' }
CwMethodTarget >> callableAt: anArray [

	^ anArray ifEmpty: [ owner callableAt: { name } ] ifNotEmpty: [ nil ]
]

{ #category : 'references' }
CwMethodTarget >> lastReferenceReleased [

	owner release
]

{ #category : 'accessing' }
CwMethodTarget >> name: aString of: aCwTarget [

	name := aString.
	owner := aCwTarget.
	owner retain
]
