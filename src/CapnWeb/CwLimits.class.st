"
I say how much the other side of a session may ask for. A peer that goes beyond one of my limits gets an error, or loses its session. Nobody else notices.

	CwLimits new
		maxMessageSize: 1024 * 1024;
		callTimeout: 10 seconds;
		yourself

`maxDepth`, `maxBigIntDigits` and `maxMessageSize` are those of the JavaScript library, with the same defaults. A message is measured in UTF-16 units, as there.

The others are mine. `maxReferences` is how many calls and objects the other side may hold here, how many of its objects this side holds, and how many calls of this side may wait for a result. `maxWaitingCalls` is the number of calls that came and are not finished, `callTimeout` the time that one call may take, with the time in which it waits for its arguments. `maxSteps` is the work that one message may cause inside of the library, from the reading of its text on. `maxWaitingBytes` is what a session may keep in memory for the other side: the values of a message, messages that a slow peer has not taken, chunks that nobody reads, blobs that are not complete, the arguments of calls that are not finished, and the results and errors that the other side has not given back. `batchTimeout` is the time that one HTTP request may take with all its calls, and `maxSilence` the time after which a silent WebSocket is asked whether somebody is still there.
"
Class {
	#name : 'CwLimits',
	#superclass : 'Object',
	#instVars : [
		'maxDepth',
		'maxBigIntDigits',
		'maxMessageSize',
		'maxReferences',
		'maxWaitingCalls',
		'maxSteps',
		'maxWaitingBytes',
		'callTimeout',
		'batchTimeout',
		'maxSilence'
	],
	#category : 'CapnWeb-Messages',
	#package : 'CapnWeb',
	#tag : 'Messages'
}

{ #category : 'instance creation' }
CwLimits class >> default [

	^ self new
]

{ #category : 'instance creation' }
CwLimits class >> unlimited [
	"For the code of this side. The depth keeps its limit, because a value that contains itself has no end."

	^ self new
		  maxReferences: Float infinity;
		  maxWaitingCalls: Float infinity;
		  maxSteps: Float infinity;
		  maxWaitingBytes: Float infinity;
		  callTimeout: nil;
		  yourself
]

{ #category : 'accessing' }
CwLimits >> batchTimeout [
	"How long one HTTP request may take with all its calls, on the side of the client and on that of the server."

	^ batchTimeout
]

{ #category : 'accessing' }
CwLimits >> batchTimeout: aDuration [

	batchTimeout := aDuration
]

{ #category : 'accessing' }
CwLimits >> callTimeout [
	"How long one call may take, with the time in which it waits. nil means as long as it wants."

	^ callTimeout
]

{ #category : 'accessing' }
CwLimits >> callTimeout: aDurationOrNil [

	callTimeout := aDurationOrNil
]

{ #category : 'initialization' }
CwLimits >> initialize [

	super initialize.
	maxDepth := 256.
	maxBigIntDigits := 16384.
	maxMessageSize := 32 * 1024 * 1024.
	maxReferences := 10000.
	maxWaitingCalls := 10000.
	maxSteps := 1000000.
	maxWaitingBytes := 64 * 1024 * 1024.
	callTimeout := 1 minute.
	batchTimeout := 5 minutes.
	maxSilence := 30 seconds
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

{ #category : 'accessing' }
CwLimits >> maxReferences [
	"How many objects of each side a session may hold for the other one."

	^ maxReferences
]

{ #category : 'accessing' }
CwLimits >> maxReferences: anInteger [

	maxReferences := anInteger
]

{ #category : 'accessing' }
CwLimits >> maxSilence [
	"How long a WebSocket may be silent. Then I ask whether the other side is still there, and the connection ends if nothing comes back in the same time."

	^ maxSilence
]

{ #category : 'accessing' }
CwLimits >> maxSilence: aDuration [

	maxSilence := aDuration
]

{ #category : 'accessing' }
CwLimits >> maxSteps [
	"How much work one message may cause in the library itself. One step reads or copies one value or one key, or 16 characters or bytes, or runs one instruction of a `map`. A long bigint takes thousands."

	^ maxSteps
]

{ #category : 'accessing' }
CwLimits >> maxSteps: anInteger [

	maxSteps := anInteger
]

{ #category : 'accessing' }
CwLimits >> maxWaitingBytes [
	"How much memory a session may take for the other side: messages for a slow peer, streams that nobody reads, and the values of one message."

	^ maxWaitingBytes
]

{ #category : 'accessing' }
CwLimits >> maxWaitingBytes: anInteger [

	maxWaitingBytes := anInteger
]

{ #category : 'accessing' }
CwLimits >> maxWaitingCalls [
	"How many calls may wait for their turn, or for a result."

	^ maxWaitingCalls
]

{ #category : 'accessing' }
CwLimits >> maxWaitingCalls: anInteger [

	maxWaitingCalls := anInteger
]

{ #category : 'errors' }
CwLimits >> tooMuchMemory [
	"Answer the error for a session that reached `maxWaitingBytes`."

	^ CwError message: ('More than {1} bytes wait in memory.' format: { maxWaitingBytes })
]

{ #category : 'errors' }
CwLimits >> tooMuchWork [
	"Answer the error for a message that reached `maxSteps`."

	^ CwError message: 'One message caused too much work.'
]
