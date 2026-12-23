"
I stand for an object or a block of this image. My `target` is a `CwTarget`, which knows what may be called on it.
"
Class {
	#name : 'CwTargetHook',
	#superclass : 'CwHook',
	#instVars : [
		'target'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwTargetHook class >> on: aCwTarget [

	^ self new
		  target: aCwTarget;
		  yourself
]

{ #category : 'calling' }
CwTargetHook >> callPath: anArray with: aCwPayload [

	anArray size > 1 ifTrue: [ ^ self throughPropertyOf: anArray do: [ :hook :rest | hook callPath: rest with: aCwPayload ] ].
	^ self
		  protect: [
				  | method |
				  method := (target callableAt: anArray) ifNil: [ CwError typeError: (self notAFunction: anArray) ].
				  self run: [ :arguments | CwCopier new copyAnswer: (method value: arguments) arguments: aCwPayload ] with: aCwPayload ]
		  releasing: aCwPayload
]

{ #category : 'references' }
CwTargetHook >> dup [

	^ self class on: target
]

{ #category : 'private' }
CwTargetHook >> finish: aCwPayload with: aBlock [

	aBlock value.
	aCwPayload release.
	target release
]

{ #category : 'calling' }
CwTargetHook >> getPath: anArray [

	anArray size > 1 ifTrue: [ ^ self throughPropertyOf: anArray do: [ :hook :rest | hook getPath: rest ] ].
	^ anArray
		  ifEmpty: [ CwErrorHook error: (CwError type: 'Can''t dup an RpcTarget stub as a promise.') ]
		  ifNotEmpty: [ target property: anArray first of: self ]
]

{ #category : 'calling' }
CwTargetHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [
	"I am one element, if the path is empty."

	| element |
	element := anArray ifEmpty: [ CwValueHook payload: (CwPayload new adopt: self dup) ] ifNotEmpty: [ self getPath: anArray ].
	^ [ element mapPath: #(  ) captures: aCwPayload instructions: anotherArray ] ensure: [ element release ]
]

{ #category : 'calling' }
CwTargetHook >> pull [

	^ CwDeferred rejected: (CwError message: 'Tried to resolve a non-promise stub.')
]

{ #category : 'calling' }
CwTargetHook >> read: aBlock [
	"aBlock answers the value of a property. A stub in it stays with the object, and the other side gets a reference of its own each time."

	^ self protect: [ self run: [ :arguments | CwCopier new copy: aBlock value ] with: CwPayload empty ] releasing: CwPayload empty
]

{ #category : 'private' }
CwTargetHook >> releaseOnce [

	target release
]

{ #category : 'calling' }
CwTargetHook >> run: aBlock with: aCwPayload [
	"Run aBlock with the arguments, in a process of the application, once all of them are there. It answers the payload of the result. Answer a hook for that."

	| result executor begin |
	result := CwDeferred new.
	target retain.
	aCwPayload isComplete ifTrue: [
			self
				start: aBlock
				with: aCwPayload
				into: result
				after: 0.
			^ CwPromiseHook on: result ].
	executor := CwTurn executor.
	begin := Time millisecondClockValue.
	(aCwPayload completeFor: executor)
		whenResolved: [
				executor callEnded.
				self
					start: aBlock
					with: aCwPayload
					into: result
					after: Time millisecondClockValue - begin ]
		whenRejected: [ :error |
				executor callEnded.
				self finish: aCwPayload with: [ result resolve: (CwErrorHook error: error countedFor: executor) ] ].
	executor callAdded.
	^ CwPromiseHook on: result
]

{ #category : 'private' }
CwTargetHook >> start: aBlock with: aCwPayload into: aCwDeferred after: anInteger [
	"The call has taken anInteger milliseconds already. What comes out of it counts as long as the other side holds it."

	| executor failure |
	executor := CwTurn executor.
	failure := [ :error | self finish: aCwPayload with: [ aCwDeferred resolve: (CwErrorHook error: error countedFor: executor) ] ].
	[
		executor
			perform: [ (aBlock value: aCwPayload value) countFor: executor ]
			after: anInteger
			then: [ :payload | self finish: aCwPayload with: [ aCwDeferred resolve: (CwValueHook payload: payload) ] ]
			failing: failure ]
		on: CwError
		do: failure
]

{ #category : 'accessing' }
CwTargetHook >> target: aCwTarget [

	target := aCwTarget.
	target retain
]

{ #category : 'private' }
CwTargetHook >> throughPropertyOf: anArray do: aBlock [
	"Read the first property, and let aBlock go on with what is there."

	| property |
	property := self getPath: (anArray first: 1).
	property name: anArray first.
	^ [ aBlock value: property value: anArray allButFirst ] ensure: [ property release ]
]

{ #category : 'references' }
CwTargetHook >> whenBroken: aCwBrokenCallback [
	"An object of this image does not break."

	
]
