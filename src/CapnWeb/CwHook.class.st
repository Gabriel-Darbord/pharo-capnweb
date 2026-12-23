"
I am what stands behind a `CwStub`: one reference to something that can be called. My subclasses say where it is: an object of this image, a value, an object of the other side, or something that is not known yet.

	hook callPath: #('user' 'rename') with: payload

A path is an array of names, and of integers that count from 0. `callPath:with:` and `getPath:` answer at once, with a hook for the result. `pull` answers a `CwDeferred` for the value of the result, as a `CwPayload`.

Who holds me must release me, once. `dup` answers another reference to the same thing, to release on its own. A call takes over the payload of its arguments, and releases it when it is done, whatever happens.

Everything I do happens in a turn.
"
Class {
	#name : 'CwHook',
	#superclass : 'Object',
	#instVars : [
		'isReleased'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'calling' }
CwHook >> callPath: anArray with: aCwPayload [
	"Call what stands at the path, with the array in aCwPayload as arguments, and answer a hook for the result. The payload is mine from now on."

	^ self subclassResponsibility
]

{ #category : 'references' }
CwHook >> dup [
	"Answer another reference to the same thing."

	^ self subclassResponsibility
]

{ #category : 'calling' }
CwHook >> flush [
	"Somebody is about to wait for my value. This is the moment to send what was collected. It runs outside of a turn."

	
]

{ #category : 'calling' }
CwHook >> getPath: anArray [
	"Answer a hook for what stands at the path."

	^ self subclassResponsibility
]

{ #category : 'references' }
CwHook >> importIdFor: aCwSession [
	"Answer the number under which the other side of aCwSession knows me, if I am one of its objects, or nil."

	^ nil
]

{ #category : 'initialization' }
CwHook >> initialize [

	super initialize.
	isReleased := false
]

{ #category : 'testing' }
CwHook >> isReleased [

	^ isReleased
]

{ #category : 'calling' }
CwHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [
	"Follow the instructions of a `CwRecorder` for what stands at the path, and answer a hook for the result. The references of aCwPayload are what the instructions use from elsewhere. The payload is mine from now on."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
CwHook >> name: aString [
	"A call goes through me, the value of the property aString. Whoever signals an error about the rest of the path may want to know it."

	
]

{ #category : 'streams' }
CwHook >> newFlow [
	"Answer who decides how much may be on its way to a stream that I stand for. Here there is no way: the next chunk waits until this one is written."

	^ CwLockStep new
]

{ #category : 'private' }
CwHook >> notAFunction: anArray [
	"The words of the JavaScript library."

	^ String streamContents: [ :out |
			  out nextPut: $'.
			  anArray do: [ :each | out nextPutAll: each asString ] separatedBy: [ out nextPut: $. ].
			  out nextPutAll: ''' is not a function.' ]
]

{ #category : 'references' }
CwHook >> numberFor: aCwRecorder [
	"Answer my number in the instructions of aCwRecorder, if I am one of its placeholders, or nil."

	^ nil
]

{ #category : 'private' }
CwHook >> protect: aBlock releasing: aCwPayload [
	"Answer the hook of aBlock. If it fails, answer a hook for the error instead: the caller finds it where it looks for the result."

	^ aBlock
		  on: Error
		  do: [ :error |
				  aCwPayload release.
				  CwErrorHook error: error asCapnWebError ]
]

{ #category : 'calling' }
CwHook >> pull [
	"Answer the deferred payload of my value. The payload stays mine."

	^ self subclassResponsibility
]

{ #category : 'references' }
CwHook >> release [
	"Give this reference back. Doing it again changes nothing."

	isReleased ifTrue: [ ^ self ].
	isReleased := true.
	self releaseOnce
]

{ #category : 'private' }
CwHook >> releaseOnce [

	self subclassResponsibility
]

{ #category : 'streams' }
CwHook >> streamPath: anArray with: aCwPayload [
	"Call a method of a stream, and answer a `CwWrite`. Nobody has to ask for the result, or to release it. The payload is mine from now on."

	| answer result |
	answer := self callPath: anArray with: aCwPayload.
	result := CwDeferred new.
	answer pull
		whenResolved: [
				answer release.
				result resolve: self ]
		whenRejected: [ :error |
				answer release.
				result reject: error ].
	^ CwWrite result: result size: 0
]

{ #category : 'references' }
CwHook >> whenBroken: aCwBrokenCallback [
	"Tell aCwBrokenCallback when I can no longer be used, because the connection is lost or because the result is an error."

	self subclassResponsibility
]
