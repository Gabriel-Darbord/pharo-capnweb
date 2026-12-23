"
I am a `Response` of the Fetch API.

	CwResponse new
		status: 404;
		statusText: 'Not Found';
		body: 'nothing here';
		yourself

`asZnResponse` answers the response of Zinc. A `ZnResponse` can also be sent as it is.
"
Class {
	#name : 'CwResponse',
	#superclass : 'CwMessageBody',
	#instVars : [
		'status',
		'statusText'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwResponse class >> fromZnResponse: aZnResponse [

	^ self new
		  status: aZnResponse code;
		  statusText: aZnResponse statusLine reason;
		  fillFromZnMessage: aZnResponse;
		  yourself
]

{ #category : 'comparing' }
CwResponse >> = anObject [

	^ super = anObject and: [ status = anObject status and: [ statusText = anObject statusText ] ]
]

{ #category : 'visiting' }
CwResponse >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitResponse: self
]

{ #category : 'converting' }
CwResponse >> asZnResponse [

	| response |
	response := ZnResponse statusCode: status.
	response headers: headers asZnHeaders.
	body ifNotNil: [ response entity: self asZnEntity ].
	^ response
]

{ #category : 'comparing' }
CwResponse >> hash [

	^ super hash bitXor: status hash
]

{ #category : 'initialization' }
CwResponse >> initialize [

	super initialize.
	status := 200.
	statusText := ''
]

{ #category : 'copying' }
CwResponse >> postCopy [

	super postCopy.
	statusText := statusText copy
]

{ #category : 'printing' }
CwResponse >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: status;
		nextPut: $)
]

{ #category : 'accessing' }
CwResponse >> status [

	^ status
]

{ #category : 'accessing' }
CwResponse >> status: anInteger [

	status := anInteger
]

{ #category : 'accessing' }
CwResponse >> statusText [

	^ statusText
]

{ #category : 'accessing' }
CwResponse >> statusText: aString [

	statusText := aString
]
