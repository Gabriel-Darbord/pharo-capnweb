"
I stand for a stream of this image into which the other side writes. It calls `write`, `close` and `abort` on me, and nothing else. My `sink` does the work.
"
Class {
	#name : 'CwWritableHook',
	#superclass : 'CwHook',
	#instVars : [
		'sink'
	],
	#classInstVars : [
		'messages'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'class initialization' }
CwWritableHook class >> initialize [
	"Forget the table when I am loaded again."

	messages := nil
]

{ #category : 'accessing' }
CwWritableHook class >> messages [
	"The message of mine for each method of a stream, by its name on the wire."

	^ messages ifNil: [ messages := Dictionary newFromPairs: #( 'write' #write: 'close' #close: 'abort' #abort: ) ]
]

{ #category : 'instance creation' }
CwWritableHook class >> on: aCwSink [

	^ self new
		  sink: aCwSink;
		  yourself
]

{ #category : 'writing' }
CwWritableHook >> abort: aCwPayload [

	| reason |
	reason := aCwPayload value at: 1 ifAbsent: [ CwUndefined default ].
	aCwPayload release.
	^ sink fail: reason
]

{ #category : 'calling' }
CwWritableHook >> callPath: anArray with: aCwPayload [

	^ self
		  protect: [
				  | message |
				  isReleased ifTrue: [ CwError signal: 'Attempted to use a WritableStreamStubHook after it was disposed.' ].
				  (anArray size = 1 and: [ anArray first isString ]) ifFalse: [
					  CwError signal: 'WritableStream stub only supports direct method calls' ].
				  message := self class messages
					             at: anArray first
					             ifAbsent: [ CwError signal: 'Unknown WritableStream method: ' , (anArray first truncateTo: 100) ].
				  self run: message with: aCwPayload ]
		  releasing: aCwPayload
]

{ #category : 'writing' }
CwWritableHook >> close: aCwPayload [

	aCwPayload release.
	^ sink finish
]

{ #category : 'references' }
CwWritableHook >> dup [

	^ self class on: sink
]

{ #category : 'calling' }
CwWritableHook >> getPath: anArray [

	^ CwErrorHook error: (CwError message: 'Cannot access properties on a WritableStream stub')
]

{ #category : 'calling' }
CwWritableHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	aCwPayload release.
	^ CwErrorHook error: (CwError message: 'Cannot use map() on a WritableStream')
]

{ #category : 'calling' }
CwWritableHook >> pull [

	^ CwDeferred rejected: (CwError message: 'Cannot pull a WritableStream stub')
]

{ #category : 'private' }
CwWritableHook >> releaseOnce [

	sink release
]

{ #category : 'private' }
CwWritableHook >> run: aSelector with: aCwPayload [
	"Answer a hook for undefined once the sink is done."

	| result |
	result := sink enter: aCwPayload then: [ self perform: aSelector with: aCwPayload ].
	^ CwPromiseHook on: (result then: [ :ignored | CwValueHook value: CwUndefined default ])
]

{ #category : 'initialization' }
CwWritableHook >> sink: aCwSink [

	sink := aCwSink.
	sink retain
]

{ #category : 'references' }
CwWritableHook >> whenBroken: aCwBrokenCallback [
	"A stream of this image does not break in this sense."

	
]

{ #category : 'writing' }
CwWritableHook >> write: aCwPayload [

	aCwPayload value ifEmpty: [ aCwPayload value: { CwUndefined default } ].
	^ sink take: aCwPayload
]
