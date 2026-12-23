"
I am one block that a `CwApplicationSink` runs when it is its turn. `payload` holds the chunk, `result` is the deferred for who waits.
"
Class {
	#name : 'CwSinkOperation',
	#superclass : 'Object',
	#instVars : [
		'block',
		'payload',
		'result',
		'executor'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwSinkOperation class >> block: aBlock payload: aCwPayload [

	^ self new
		  block: aBlock payload: aCwPayload;
		  yourself
]

{ #category : 'initialization' }
CwSinkOperation >> block: aBlock payload: aCwPayload [

	block := aBlock.
	payload := aCwPayload.
	executor := CwTurn executor.
	result := CwDeferred new
]

{ #category : 'running' }
CwSinkOperation >> failWith: aCwError [

	payload release.
	result reject: aCwError
]

{ #category : 'accessing' }
CwSinkOperation >> result [

	^ result
]

{ #category : 'running' }
CwSinkOperation >> startFor: aCwApplicationSink [
	"Run my block as a call of the other side, and tell aCwApplicationSink when it is done."

	[
		executor
			perform: [
					block value: payload value.
					CwPayload empty ]
			then: [ :ignored | aCwApplicationSink succeeded: self ]
			failing: [ :error | aCwApplicationSink failed: self with: error ] ]
		on: CwError
		do: [ :error | aCwApplicationSink failed: self with: error ]
]

{ #category : 'running' }
CwSinkOperation >> startLastFor: aCwApplicationSink [
	"The session may be over already, but this block must run."

	executor run: [ [ block value: payload value ] ensure: [ CwTurn do: [ aCwApplicationSink succeeded: self ] ] ]
]

{ #category : 'running' }
CwSinkOperation >> succeed [

	payload release.
	result resolve: self
]
