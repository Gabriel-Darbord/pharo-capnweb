"
I am a server that shows what the session of a batch still holds, so that a scenario can check it. `/watched`, in `interop/server.mjs`, does the same in Node.

	delegate := CwWatchedDelegate mainFrom: [ CwScenarioTarget new ].
	delegate takeBatches

`batches` holds pairs: a session, and the size of its two tables when its answer went out.
"
Class {
	#name : 'CwWatchedDelegate',
	#superclass : 'CwServerDelegate',
	#instVars : [
		'batches'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'private' }
CwWatchedDelegate >> finish: aCwSession [
	"The answer is ready."

	CwTurn do: [ batches add: aCwSession -> (self tablesOf: aCwSession) ].
	super finish: aCwSession
]

{ #category : 'initialization' }
CwWatchedDelegate >> initialize [

	super initialize.
	batches := OrderedCollection new
]

{ #category : 'accessing' }
CwWatchedDelegate >> tablesOf: aCwSession [

	^ {
		  aCwSession importCount.
		  aCwSession exportCount }
]

{ #category : 'accessing' }
CwWatchedDelegate >> takeBatches [
	"Answer the tables of each batch, when its answer went out and now. I forget them then."

	| taken |
	CwTurn do: [
			taken := batches asArray.
			batches removeAll ].
	^ taken collect: [ :each |
			  OrderedDictionary newFromPairs: {
					  'answered'.
					  each value.
					  'ended'.
					  (self tablesOf: each key) } ]
]
