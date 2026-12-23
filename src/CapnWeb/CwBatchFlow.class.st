"
I am for a stream in an HTTP batch. The whole stream is part of the one request or the one answer, and nobody can say that a chunk arrived. So nobody waits for it. `maxWaitingBytes` limits the batch as a whole.
"
Class {
	#name : 'CwBatchFlow',
	#superclass : 'CwLockStep',
	#category : 'CapnWeb-Streams',
	#package : 'CapnWeb',
	#tag : 'Streams'
}

{ #category : 'testing' }
CwBatchFlow >> isAnswered [

	^ false
]

{ #category : 'writing' }
CwBatchFlow >> sent: aCwWrite [

	super sent: aCwWrite.
	^ false
]
