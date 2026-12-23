"
I read a pipe to its end, and make a `CwBlob` of it. On the wire a blob is `[""blob"", type, [""readable"", id]]`, and the message that holds it is complete only when I am done.

I work in a turn. `holding` counts what I collected, so that a blob without end ends the session and does not fill the memory.
"
Class {
	#name : 'CwBlobCollector',
	#superclass : 'Object',
	#instVars : [
		'pipe',
		'type',
		'holding',
		'bytes',
		'result'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwBlobCollector class >> collect: aCwPipe type: aString [
	"Answer a hook for the blob that arrives in aCwPipe."

	| collector |
	collector := self new
		             pipe: aCwPipe type: aString;
		             yourself.
	collector collect.
	^ CwPromiseHook on: collector result
]

{ #category : 'private' }
CwBlobCollector >> add: aChunk [

	(aChunk isKindOf: ByteArray) ifFalse: [ CwError typeError: 'Received non-Uint8Array chunk' ].
	holding add: aChunk size.
	bytes nextPutAll: aChunk
]

{ #category : 'collecting' }
CwBlobCollector >> collect [

	pipe read
		whenResolved: [ :payload | payload ifNil: [ self finish ] ifNotNil: [ self take: payload ] ]
		whenRejected: [ :error | self failWith: error ]
]

{ #category : 'private' }
CwBlobCollector >> failWith: aCwError [

	holding release.
	result reject: aCwError
]

{ #category : 'private' }
CwBlobCollector >> finish [

	| payload |
	payload := CwPayload new
		           value: (CwBlob new
				            type: type bytes: bytes contents;
				            yourself);
		           hold: holding;
		           yourself.
	holding release.
	result resolve: (CwValueHook payload: payload)
]

{ #category : 'initialization' }
CwBlobCollector >> initialize [

	super initialize.
	bytes := WriteStream on: #[  ].
	result := CwDeferred new.
	holding := CwTurn executor newHolding.
	holding retain
]

{ #category : 'initialization' }
CwBlobCollector >> pipe: aCwPipe type: aString [

	pipe := aCwPipe.
	type := aString
]

{ #category : 'accessing' }
CwBlobCollector >> result [
	"Answer the deferred hook for the blob."

	^ result
]

{ #category : 'private' }
CwBlobCollector >> take: aCwPayload [

	[ self add: aCwPayload value first ]
		on: CwError
		do: [ :error |
				aCwPayload release.
				pipe cancel: error.
				^ self failWith: error ].
	aCwPayload release.
	self collect
]
