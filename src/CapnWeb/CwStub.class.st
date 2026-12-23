"
I stand for an object that is somewhere else, most often on the other side of a session. What you call on me is called on it.

	api := CapnWeb connect: 'ws://localhost:8080/api'.
	(api call: 'square' with: 7) wait.
	((api call: 'getUser' with: 42) / 'profile' / 'name') wait.

`call:` and its friends answer a `CwPromise` at once. `/` takes a property of what I stand for, by its name, or an element of an array, by its index from 0. A function of JavaScript is called with `value`, `value:` and so on. `map:` runs a block for each element of an array over there, so that a list and a call for each of its elements still take one round trip.

	ids map: [ :id | (api call: 'getUser' with: id) / 'name' ]

I look like the call that I make on purpose: `getUser: 42` cannot be sent to me. A selector of Pharo does not say which name it means in JavaScript, and a message that Pharo itself sends to every object, such as `printString`, must never go over the network.

I hold the object over there until I am released, or until the session ends. Pharo does not see when nobody needs me any more, so say it:

	counter releaseAfter: [ :each | (each call: 'increment') wait ].
	counter release

A stub that comes as an argument is released when the method returns. Keep what `dup` answers if you need it longer. A stub that your method answers belongs to the other side from then on.
"
Class {
	#name : 'CwStub',
	#superclass : 'Object',
	#instVars : [
		'hook'
	],
	#category : 'CapnWeb-Stubs',
	#package : 'CapnWeb',
	#tag : 'Stubs'
}

{ #category : 'instance creation' }
CwStub class >> hook: aCwHook [

	^ self new
		  hook: aCwHook;
		  yourself
]

{ #category : 'instance creation' }
CwStub class >> on: anObject [
	"Answer a stub for an object of this image: one with exposed methods, a block, or a value. It behaves as a stub of the other side does."

	| payload |
	payload := CwPayload copying: anObject.
	^ CwStub hook: payload asHook
]

{ #category : 'accessing' }
CwStub >> / aNameOrIndex [
	"Answer a promise for a property, by its name, or for an element of an array, by its index from 0. Nothing is sent until somebody needs it. The promise holds nothing of its own: release me, not it."

	^ CwPromise hook: hook path: self path , { (aNameOrIndex isInteger
			   ifTrue: [ aNameOrIndex ]
			   ifFalse: [ aNameOrIndex asString ]) }
]

{ #category : 'visiting' }
CwStub >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitStub: self
]

{ #category : 'calling' }
CwStub >> call: aString [
	"Call the method aString, and answer a promise for its result."

	^ self call: aString withArguments: #(  )
]

{ #category : 'calling' }
CwStub >> call: aString with: anObject [

	^ self call: aString withArguments: { anObject }
]

{ #category : 'calling' }
CwStub >> call: aString with: anObject with: anotherObject [

	^ self call: aString withArguments: {
			  anObject.
			  anotherObject }
]

{ #category : 'calling' }
CwStub >> call: aString with: firstObject with: secondObject with: thirdObject [

	^ self call: aString withArguments: {
			  firstObject.
			  secondObject.
			  thirdObject }
]

{ #category : 'calling' }
CwStub >> call: aString withArguments: anArray [
	"Call the method aString. An argument that cannot be sent is an error here and now. Every other error comes with the promise."

	^ self callPath: self path , { aString asString } withArguments: anArray
]

{ #category : 'private' }
CwStub >> callPath: aPath withArguments: anArray [

	| arguments |
	arguments := CwPayload copying: anArray asArray.
	^ CwPromise hook: (CwCurrentRecorder value
			   ifNil: [ CwTurn do: [ self liveHook callPath: aPath with: arguments ] ]
			   ifNotNil: [ :recorder | recorder call: self liveHook path: aPath with: arguments ])
]

{ #category : 'references' }
CwStub >> dup [
	"Answer another stub for the same object, to be released on its own."

	^ CwTurn do: [ CwStub hook: self liveHook dup ]
]

{ #category : 'accessing' }
CwStub >> hook: aCwHook [

	hook := aCwHook
]

{ #category : 'testing' }
CwStub >> isPromise [

	^ false
]

{ #category : 'testing' }
CwStub >> isReleased [

	^ hook isReleased
]

{ #category : 'accessing' }
CwStub >> liveHook [
	"Answer the reference that I hold, or one that fails if I was released. For the library itself."

	^ hook isReleased
		  ifTrue: [ CwErrorHook released ]
		  ifFalse: [ hook ]
]

{ #category : 'calling' }
CwStub >> map: aBlock [
	"Answer a promise for what aBlock makes of my value: for an array, of each of its elements. null and undefined stay as they are.

		(api call: 'users') map: [ :user | api call: 'photoOf' with: user / 'id' ]

	aBlock runs once, now, with a promise for an element that does not exist. The other side repeats the calls that aBlock made, for each element. So aBlock can call, take properties, build arrays and dictionaries, and use `map:` again. It cannot wait for a result, or decide something by it."

	^ CwPromise hook: (CwRecorder new map: self liveHook path: self path with: aBlock)
]

{ #category : 'references' }
CwStub >> onBroken: aBlock [
	"Run aBlock with the error when I can no longer be used: the connection was lost, or I am a promise that failed. Nothing runs if I am released before."

	CwTurn do: [ self liveHook whenBroken: (CwBrokenCallback for: CwTurn executor do: aBlock) ]
]

{ #category : 'accessing' }
CwStub >> path [
	"What is still to read from my hook."

	^ #(  )
]

{ #category : 'printing' }
CwStub >> printOn: aStream [

	super printOn: aStream.
	self isReleased ifTrue: [ aStream nextPutAll: ' (released)' ]
]

{ #category : 'references' }
CwStub >> release [
	"Tell the other side that I do not need the object any more. Whatever is called on me from now on is an error."

	CwTurn do: [ hook release ]
]

{ #category : 'references' }
CwStub >> releaseAfter: aBlock [
	"Answer the value of aBlock, which takes me, and release me at the end in any case."

	^ [ aBlock cull: self ] ensure: [ self release ]
]

{ #category : 'evaluating' }
CwStub >> value [
	"Call me as a function without arguments."

	^ self valueWithArguments: #(  )
]

{ #category : 'evaluating' }
CwStub >> value: anObject [

	^ self valueWithArguments: { anObject }
]

{ #category : 'evaluating' }
CwStub >> value: anObject value: anotherObject [

	^ self valueWithArguments: {
			  anObject.
			  anotherObject }
]

{ #category : 'evaluating' }
CwStub >> value: firstObject value: secondObject value: thirdObject [

	^ self valueWithArguments: {
			  firstObject.
			  secondObject.
			  thirdObject }
]

{ #category : 'evaluating' }
CwStub >> valueWithArguments: anArray [
	"Call me as a function."

	^ self callPath: self path withArguments: anArray
]
