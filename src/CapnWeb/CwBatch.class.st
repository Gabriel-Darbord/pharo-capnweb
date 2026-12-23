"
I am the transport of a session that lasts for one HTTP request. The request holds all the messages of the client, one on each line, and the answer holds all those of the server.

So I only collect what my session sends. My subclasses decide when it goes out: `CwBatchRequest` is the side of the client, and `CwBatchAnswer` the side of the server.
"
Class {
	#name : 'CwBatch',
	#superclass : 'Object',
	#instVars : [
		'session',
		'messages',
		'waitingSize',
		'isCollecting'
	],
	#category : 'CapnWeb-HTTP',
	#package : 'CapnWeb',
	#tag : 'HTTP'
}

{ #category : 'closing' }
CwBatch >> abort: aCwError [
	"My session is over. What it said before still goes out."

	
]

{ #category : 'sending' }
CwBatch >> flush [
	"Somebody waits for an answer."

	self subclassResponsibility
]

{ #category : 'initialization' }
CwBatch >> initialize [

	super initialize.
	messages := OrderedCollection new.
	waitingSize := 0.
	isCollecting := true
]

{ #category : 'sending' }
CwBatch >> newFlow [
	"Nobody can answer before the batch is over."

	^ CwBatchFlow new
]

{ #category : 'receiving' }
CwBatch >> receiveAll: aString [
	"Give my session one line after the other, until it is over. An empty text holds no message at all. A text of nothing but line ends would make millions of strings, so I never have all lines at once."

	| start end |
	aString ifEmpty: [ ^ self ].
	start := 1.
	[
		end := aString indexOf: Character lf startingAt: start ifAbsent: [ aString size + 1 ].
		session receive: (aString copyFrom: start to: end - 1).
		start := end + 1.
		session isOpen and: [ end <= aString size ] ] whileTrue
]

{ #category : 'sending' }
CwBatch >> send: aString [
	"What comes after the text went out is lost. The other side hears of it in no other way."

	isCollecting ifFalse: [ ^ self ].
	messages add: aString.
	waitingSize := waitingSize + aString size.
	waitingSize > session limits maxWaitingBytes ifTrue: [ self tooMuch ]
]

{ #category : 'accessing' }
CwBatch >> session [

	^ session
]

{ #category : 'converting' }
CwBatch >> takeText [
	"Answer all messages as one text. From now on I collect nothing more."

	^ CwTurn do: [
			  isCollecting := false.
			  String lf join: messages ]
]

{ #category : 'converting' }
CwBatch >> textIn: aZnEntityOrNil [
	"Zinc answers bytes if the message does not say that it holds a text. The messages are always in UTF-8."

	| contents |
	aZnEntityOrNil ifNil: [ ^ '' ].
	contents := aZnEntityOrNil contents.
	^ contents isString
		  ifTrue: [ contents ]
		  ifFalse: [
				  CwLongWork
					  on: contents size
					  do: [ contents utf8Decoded ] ]
]

{ #category : 'private' }
CwBatch >> tooMuch [

	messages removeAll.
	waitingSize := 0.
	CwTurn later: [ session abort: (CwError message: 'The messages of the batch are too long.') ]
]
