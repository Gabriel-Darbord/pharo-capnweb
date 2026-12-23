"
I am a `Request` of the Fetch API.

	(CwRequest url: 'https://example.com/')
		method: 'DELETE';
		headerAt: 'x-foo' put: 'bar';
		yourself

`options` keeps the settings that mean something only to a browser, such as `redirect` or `credentials`, under their JavaScript names. A copy of me has copies of them. `asZnRequest` answers a request that Zinc can send, without them. A `ZnRequest` can also be sent as it is.
"
Class {
	#name : 'CwRequest',
	#superclass : 'CwMessageBody',
	#instVars : [
		'url',
		'method',
		'options'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwRequest class >> fromZnRequest: aZnRequest [

	^ (self url: aZnRequest url asString)
		  method: aZnRequest method asString;
		  fillFromZnMessage: aZnRequest;
		  yourself
]

{ #category : 'accessing' }
CwRequest class >> optionDefaults [
	"The settings of a request that are sent only if they differ from the default, in the order in which JavaScript writes them."

	^ OrderedDictionary newFromPairs:
		  #( 'cache' 'default' 'redirect' 'follow' 'integrity' '' 'mode' 'cors' 'credentials' 'same-origin' 'referrer' 'about:client'
		     'referrerPolicy' '' 'keepalive' false )
]

{ #category : 'instance creation' }
CwRequest class >> url: aString [

	^ self new
		  url: aString;
		  yourself
]

{ #category : 'comparing' }
CwRequest >> = anObject [

	^ super = anObject and: [ url = anObject url and: [ method = anObject method and: [ options = anObject options ] ] ]
]

{ #category : 'visiting' }
CwRequest >> acceptCapnWebVisitor: aVisitor [

	^ aVisitor visitRequest: self
]

{ #category : 'converting' }
CwRequest >> asZnRequest [

	| request |
	request := ZnRequest method: method asSymbol url: url.
	headers asZnHeaders headersDo: [ :name :value | request headers at: name add: value ].
	body ifNotNil: [ request entity: self asZnEntity ].
	^ request
]

{ #category : 'comparing' }
CwRequest >> hash [

	^ super hash bitXor: url hash
]

{ #category : 'initialization' }
CwRequest >> initialize [

	super initialize.
	method := 'GET'.
	options := OrderedDictionary new
]

{ #category : 'accessing' }
CwRequest >> method [

	^ method
]

{ #category : 'accessing' }
CwRequest >> method: aString [

	method := aString
]

{ #category : 'accessing' }
CwRequest >> optionAt: aString put: anObject [

	^ options at: aString put: anObject
]

{ #category : 'accessing' }
CwRequest >> options [

	^ options
]

{ #category : 'accessing' }
CwRequest >> options: aDictionary [

	options := aDictionary
]

{ #category : 'copying' }
CwRequest >> postCopy [

	super postCopy.
	url := url copy.
	method := method copy.
	options := options copy
]

{ #category : 'printing' }
CwRequest >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: method;
		space;
		nextPutAll: url asString;
		nextPut: $)
]

{ #category : 'accessing' }
CwRequest >> url [

	^ url
]

{ #category : 'accessing' }
CwRequest >> url: aString [

	url := aString
]
