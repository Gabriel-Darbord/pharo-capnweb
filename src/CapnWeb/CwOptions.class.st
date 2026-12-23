"
I say how a session behaves.

	CwOptions new
		limits: (CwLimits new callTimeout: 5 seconds; yourself);
		onSendError: [ :error | error messageText traceCr. nil ];
		yourself

`limits` are what the other side may ask for.

An error of Pharo, such as a `MessageNotUnderstood`, reaches the other side as ""Internal error"" and nothing else. `revealErrors: true` sends its class, its message and its stack too, which helps while one writes a program and says too much later. In both cases `reporter` hears of it here. It writes a line in the Transcript, unless you give another block with `onInternalError:`.

The block of `onSendError:` sees each error that is about to be sent, and answers the `CwError` to send in its place. The stack of the answer is sent if it has one. Any other answer, such as nil, changes nothing, and no stack is sent. The block must be short, and cannot wait for a promise.
"
Class {
	#name : 'CwOptions',
	#superclass : 'Object',
	#instVars : [
		'limits',
		'revealErrors',
		'errorHandler',
		'reporter',
		'headers'
	],
	#category : 'CapnWeb-Sessions',
	#package : 'CapnWeb',
	#tag : 'Sessions'
}

{ #category : 'errors' }
CwOptions >> errorFrom: anException [
	"An exposed method signalled anException. Answer the error for the caller. This runs while the stack of anException is still there. The caller waits for an answer, so nothing that fails here may leave."

	| error |
	error := anException asCapnWebError.
	error origin ifNil: [ ^ error ].
	[ reporter value: anException ]
		on: Error
		do: [ :failure | CwTurn report: failure ].
	revealErrors ifFalse: [ ^ error ].
	^ [ self revealed: anException ]
		  on: Error
		  do: [ :failure |
				  CwTurn report: failure.
				  error ]
]

{ #category : 'errors' }
CwOptions >> errorToSend: aCwError [
	"Answer an error to send with its stack, or nil if aCwError goes as it is and without one."

	| answer |
	errorHandler ifNil: [ ^ revealErrors ifTrue: [ aCwError ] ].
	answer := [ errorHandler value: aCwError ]
		          on: Error
		          do: [ :error |
				          CwTurn report: error.
				          nil ].
	^ (answer isKindOf: Exception) ifTrue: [ answer asCapnWebError ]
]

{ #category : 'accessing' }
CwOptions >> headerAt: aString put: anotherString [

	headers at: aString put: anotherString
]

{ #category : 'accessing' }
CwOptions >> headers [
	"The HTTP headers that a client adds to the request that opens the session, by their names."

	^ headers
]

{ #category : 'initialization' }
CwOptions >> initialize [

	super initialize.
	limits := CwLimits default.
	revealErrors := false.
	headers := OrderedDictionary new.
	reporter := [ :error | CwTurn report: error ]
]

{ #category : 'accessing' }
CwOptions >> limits [

	^ limits
]

{ #category : 'accessing' }
CwOptions >> limits: aCwLimits [

	limits := aCwLimits
]

{ #category : 'accessing' }
CwOptions >> onInternalError: aBlock [
	"aBlock gets the Pharo exception that an exposed method signalled, in the process that signalled it."

	reporter := aBlock
]

{ #category : 'accessing' }
CwOptions >> onSendError: aBlock [

	errorHandler := aBlock
]

{ #category : 'accessing' }
CwOptions >> revealErrors: aBoolean [

	revealErrors := aBoolean
]

{ #category : 'private' }
CwOptions >> revealed: anException [

	^ (CwError name: anException class name asString message: (anException messageText ifNil: [ '' ]) asString)
		  origin: anException;
		  stack: (self stackOf: anException);
		  yourself
]

{ #category : 'private' }
CwOptions >> stackOf: anException [

	^ String streamContents: [ :out |
		  (anException signalContext stackOfSize: 100) do: [ :each | out print: each ] separatedBy: [ out lf ] ]
]
