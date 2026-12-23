"
I am the server of a session that lasts for one HTTP request.

	(CwBatchAnswer main: CwTestTarget new options: CwOptions new)
		answerTo: '[""push"",[""pipeline"",0,[""square""],[7]]]
	[""pull"",1]'

`answerTo:` answers the text to send back, once every result that the client asked for is there and every other call had its turn. A call whose result nobody asked for may still wait for something then. It can go on until somebody closes my session, which gives back everything it held.

The client cannot answer me any more. A method that waits for the result of a callback gets an error at once. It may still call it without waiting, or pass the promise on as its own result.
"
Class {
	#name : 'CwBatchAnswer',
	#superclass : 'CwBatch',
	#category : 'CapnWeb-HTTP',
	#package : 'CapnWeb',
	#tag : 'HTTP'
}

{ #category : 'instance creation' }
CwBatchAnswer class >> main: anObject options: aCwOptions [

	^ self new
		  main: anObject options: aCwOptions;
		  yourself
]

{ #category : 'answering' }
CwBatchAnswer >> answerTo: aString [
	"Handle all messages in aString, and answer the text that goes back. An error of the protocol is in that text too. Afterwards somebody must close my session. A call whose result nobody asked for may still wait for something then."

	(self messagesIn: aString) do: [ :each | session receive: each ].
	session inputEnded: (CwError message: 'The client of a batch cannot answer the server.').
	self waitForResults.
	^ self takeText
]

{ #category : 'sending' }
CwBatchAnswer >> flush [
	"Everything goes out at the end."

	
]

{ #category : 'initialization' }
CwBatchAnswer >> main: anObject options: aCwOptions [

	session := CwSession on: self main: anObject options: aCwOptions
]

{ #category : 'private' }
CwBatchAnswer >> waitForResults [
	"Then wait for the calls whose result nobody asked for. They run too, and what they send goes into the answer."

	| end |
	end := Time millisecondClockValue + session limits batchTimeout asMilliSeconds.
	(session whenDrained wait: session limits batchTimeout) ifFalse: [
		^ session abort: (CwError message: 'The batch took too long.') ].
	session isOpen ifTrue: [ session waitUntilIdle: (Duration milliSeconds: (end - Time millisecondClockValue max: 0)) ]
]
