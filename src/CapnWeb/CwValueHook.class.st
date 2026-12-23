"
I stand for a value that is here: the result of a call, for example. My `payload` belongs to me.

A path goes through the dictionaries and arrays of the value. Where it meets a stub, the stub answers for the rest of the path.

`name` is the property that I am the value of, if a call goes through it. Only the message of an error needs it.
"
Class {
	#name : 'CwValueHook',
	#superclass : 'CwHook',
	#instVars : [
		'payload',
		'name'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwValueHook class >> payload: aCwPayload [

	^ self new
		  payload: aCwPayload;
		  yourself
]

{ #category : 'instance creation' }
CwValueHook class >> value: anObject [
	"anObject is a value that nobody else holds, and that needs no release."

	^ self payload: (CwPayload new
			   value: anObject;
			   yourself)
]

{ #category : 'calling' }
CwValueHook >> callPath: anArray with: aCwPayload [

	^ self
		  protect: [
				  | reader |
				  reader := self read: anArray.
				  reader stub
					  ifNil: [ CwError typeError: (self notAFunction: anArray) ]
					  ifNotNil: [ :stub | stub liveHook callPath: stub path , reader path with: aCwPayload ] ]
		  releasing: aCwPayload
]

{ #category : 'references' }
CwValueHook >> dup [

	^ self protect: [ self class payload: payload duplicate ] releasing: CwPayload new
]

{ #category : 'calling' }
CwValueHook >> getPath: anArray [

	| copy |
	copy := CwPayload new.
	^ self
		  protect: [
				  | reader |
				  reader := self read: anArray.
				  reader isAtEnd
					  ifTrue: [ self class payload: (CwCopier metered copy: reader value) ]
					  ifFalse: [ reader stub liveHook getPath: reader stub path , reader path ] ]
		  releasing: copy
]

{ #category : 'calling' }
CwValueHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	^ self
		  protect: [
				  | reader result |
				  reader := self read: anArray.
				  reader isAtEnd
					  ifFalse: [ reader stub liveHook mapPath: reader stub path , reader path captures: aCwPayload instructions: anotherArray ]
					  ifTrue: [
							  result := (CwMapping captures: aCwPayload instructions: anotherArray) map: reader value.
							  aCwPayload release.
							  self class payload: result ] ]
		  releasing: aCwPayload
]

{ #category : 'accessing' }
CwValueHook >> name: aString [

	name := aString
]

{ #category : 'private' }
CwValueHook >> notAFunction: anArray [
	"The words name the whole path."

	^ super notAFunction: (name ifNil: [ anArray ] ifNotNil: [ { name } , anArray ])
]

{ #category : 'accessing' }
CwValueHook >> payload: aCwPayload [

	payload := aCwPayload
]

{ #category : 'calling' }
CwValueHook >> pull [

	^ CwDeferred resolved: payload
]

{ #category : 'private' }
CwValueHook >> read: anArray [

	^ CwPathReader new follow: anArray from: payload value
]

{ #category : 'private' }
CwValueHook >> releaseOnce [

	payload release
]

{ #category : 'references' }
CwValueHook >> whenBroken: aCwBrokenCallback [
	"A value cannot break, unless it is nothing but a stub."

	(self read: #(  )) stub ifNotNil: [ :stub | stub liveHook whenBroken: aCwBrokenCallback ]
]
