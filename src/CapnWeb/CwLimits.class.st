"
I say how much the other side of a session may ask for. A peer that goes beyond one of my limits gets an error, or loses its session. Nobody else notices.

	CwLimits new
		maxMessageSize: 1024 * 1024;
		yourself

`maxDepth`, `maxBigIntDigits` and `maxMessageSize` are those of the JavaScript library, with the same defaults. A message is measured in UTF-16 units, as there.
"
Class {
	#name : 'CwLimits',
	#superclass : 'Object',
	#instVars : [
		'maxDepth',
		'maxBigIntDigits',
		'maxMessageSize'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwLimits class >> default [

	^ self new
]

{ #category : 'initialization' }
CwLimits >> initialize [

	super initialize.
	maxDepth := 256.
	maxBigIntDigits := 16384.
	maxMessageSize := 32 * 1024 * 1024
]

{ #category : 'accessing' }
CwLimits >> maxBigIntDigits [
	"How many characters a large integer may have."

	^ maxBigIntDigits
]

{ #category : 'accessing' }
CwLimits >> maxBigIntDigits: anInteger [

	maxBigIntDigits := anInteger
]

{ #category : 'accessing' }
CwLimits >> maxDepth [
	"How deeply the values of a message may be nested."

	^ maxDepth
]

{ #category : 'accessing' }
CwLimits >> maxDepth: anInteger [

	maxDepth := anInteger
]

{ #category : 'accessing' }
CwLimits >> maxJsonDepth [
	"A value takes at most three levels of JSON, as the entry of a map does. The rest is for the instruction around it."

	^ maxDepth * 3 + 16
]

{ #category : 'accessing' }
CwLimits >> maxMessageSize [
	"How long one message may be, in UTF-16 units."

	^ maxMessageSize
]

{ #category : 'accessing' }
CwLimits >> maxMessageSize: anInteger [

	maxMessageSize := anInteger
]
