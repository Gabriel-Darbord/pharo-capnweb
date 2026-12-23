"
I say that the answer did not come within the time that the caller gave with `CwPromise>>wait:`. The other side does not know: the call goes on, and the same promise can be asked again.
"
Class {
	#name : 'CwTimeout',
	#superclass : 'CwError',
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'signalling' }
CwTimeout class >> signalFor: aDuration [

	^ (self name: 'TimeoutError' message: ('There was no answer within {1} seconds.' format: { (aDuration asMilliSeconds / 1000.0) }))
		  signal
]
