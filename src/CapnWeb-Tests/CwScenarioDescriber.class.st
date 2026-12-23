"
I give a value the form in which the outcomes of the scenarios are compared: plain JSON, close to what goes over the wire. A reference is only `[""stub""]`, because its number means nothing, and a blob or a body is there with all its bytes. `describe()`, in `interop/client.mjs`, is the same in JavaScript.

	(CwScenarioDescriber for: CwNoSession new) visit: (CwBlob type: 'text/plain' bytes: #[97])
"
Class {
	#name : 'CwScenarioDescriber',
	#superclass : 'CwSerializer',
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'visiting' }
CwScenarioDescriber >> visitBlob: aCwBlob [

	^ {
		  'blob'.
		  aCwBlob type.
		  aCwBlob bytes base64Encoded }
]

{ #category : 'visiting' }
CwScenarioDescriber >> visitException: aCwError [
	"The stack is another one in each implementation."

	| properties |
	properties := OrderedDictionary new.
	aCwError properties keysAndValuesDo: [ :key :value | properties at: key put: (self visit: value) ].
	^ {
		  'error'.
		  aCwError name.
		  aCwError messageText.
		  properties }
]

{ #category : 'visiting' }
CwScenarioDescriber >> visitReadable: aCwReadableStream [

	^ #( 'readable' )
]

{ #category : 'visiting' }
CwScenarioDescriber >> visitRequest: aCwRequest [

	^ {
		  'request'.
		  aCwRequest url asString.
		  aCwRequest method.
		  aCwRequest headers pairs.
		  aCwRequest text }
]

{ #category : 'visiting' }
CwScenarioDescriber >> visitResponse: aCwResponse [

	^ {
		  'response'.
		  aCwResponse status.
		  aCwResponse statusText.
		  aCwResponse headers pairs.
		  aCwResponse text }
]

{ #category : 'visiting' }
CwScenarioDescriber >> visitStub: aCwStub [

	^ #( 'stub' )
]
