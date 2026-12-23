"
I am a place in a `CwPayload` that a promise takes until its result is there. `placer` is a block that puts an object at a `place`.
"
Class {
	#name : 'CwMissingPart',
	#superclass : 'Object',
	#instVars : [
		'promise',
		'placer',
		'place'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwMissingPart class >> promise: aCwPromise placer: aBlock place: anObject [

	^ self new
		  promise: aCwPromise placer: aBlock place: anObject;
		  yourself
]

{ #category : 'accessing' }
CwMissingPart >> hook [
	"The reference behind the promise."

	^ promise liveHook
]

{ #category : 'accessing' }
CwMissingPart >> promise: aCwPromise placer: aBlock place: anObject [

	promise := aCwPromise.
	placer := aBlock.
	place := anObject
]

{ #category : 'completing' }
CwMissingPart >> put: anObject [

	placer value: place value: anObject
]

{ #category : 'accessing' }
CwMissingPart >> result [
	"Answer the deferred payload of the promise."

	^ promise result
]
