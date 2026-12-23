"
I am one message to a stream of the other side, on its way. `result` is the deferred answer, `size` the length of the message. A `CwFlowController` notes the other things in me when I am sent, and reads them when the answer is there.
"
Class {
	#name : 'CwWrite',
	#superclass : 'Object',
	#instVars : [
		'result',
		'size',
		'sentAt',
		'deliveredAtSend',
		'deliveredTimeAtSend',
		'windowAtSend',
		'filledWindow'
	],
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'instance creation' }
CwWrite class >> result: aCwDeferred size: anInteger [

	^ self new
		  result: aCwDeferred size: anInteger;
		  yourself
]

{ #category : 'accessing' }
CwWrite >> delivered: anInteger at: aNumberOrNil [

	deliveredAtSend := anInteger.
	deliveredTimeAtSend := aNumberOrNil
]

{ #category : 'accessing' }
CwWrite >> deliveredAtSend [
	"How many bytes had arrived when I was sent."

	^ deliveredAtSend
]

{ #category : 'accessing' }
CwWrite >> deliveredTimeAtSend [
	"When the last answer before me came, or nil."

	^ deliveredTimeAtSend
]

{ #category : 'accessing' }
CwWrite >> filledWindow [
	"Answer whether I was the one that filled the window."

	^ filledWindow
]

{ #category : 'accessing' }
CwWrite >> result [

	^ result
]

{ #category : 'initialization' }
CwWrite >> result: aCwDeferred size: anInteger [

	result := aCwDeferred.
	size := anInteger
]

{ #category : 'accessing' }
CwWrite >> sentAt [

	^ sentAt
]

{ #category : 'accessing' }
CwWrite >> sentAt: aNumber [

	sentAt := aNumber
]

{ #category : 'accessing' }
CwWrite >> size [

	^ size
]

{ #category : 'accessing' }
CwWrite >> window: aNumber isFull: aBoolean [

	windowAtSend := aNumber.
	filledWindow := aBoolean
]

{ #category : 'accessing' }
CwWrite >> windowAtSend [

	^ windowAtSend
]
