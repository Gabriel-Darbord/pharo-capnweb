"
I invent the messages of a client that has lost its mind. The same seed always gives the same messages.

	(CwMessageGenerator seed: 42) messages: 20

Most of my messages have the form that the protocol asks for, and most of the numbers in them exist, so that they get deep into the server. `damaged:` breaks one text at a random place.

`pushes` is the number of calls so far, `exports` the number of objects that I claimed to have sent, and `pipes` are the numbers of the pipes that nobody reads yet.
"
Class {
	#name : 'CwMessageGenerator',
	#superclass : 'Object',
	#instVars : [
		'random',
		'pushes',
		'exports',
		'pipes'
	],
	#category : 'CapnWeb-Tests-Hostile',
	#package : 'CapnWeb-Tests',
	#tag : 'Hostile'
}

{ #category : 'instance creation' }
CwMessageGenerator class >> seed: anInteger [

	^ self new
		  seed: anInteger;
		  yourself
]

{ #category : 'expressions' }
CwMessageGenerator >> call [

	^ {
		  'pipeline'.
		  (self oneOf: {
				   0.
				   (self callNumber) }).
		  self path.
		  ((1 to: (random nextInteger: 2)) collect: [ :each | self expression: 3 ]) }
]

{ #category : 'numbers' }
CwMessageGenerator >> callNumber [
	"Mostly that of a call that was made."

	(self chance: 0.005) ifTrue: [ ^ self oneOf: #( -1 1.5 99999 'x' nil 1.0e300 ) ].
	pushes = 0 ifTrue: [ ^ 0 ].
	^ random nextInteger: pushes
]

{ #category : 'choosing' }
CwMessageGenerator >> chance: aNumber [
	"Answer true in about that share of the cases."

	^ random next < aNumber
]

{ #category : 'damaging' }
CwMessageGenerator >> damaged: aString [
	"Answer aString with one thing wrong."

	| position end |
	aString ifEmpty: [ ^ '[' ].
	position := random nextInteger: aString size.
	end := aString size min: position + (random nextInteger: 10).
	^ self oneOf: {
			  (aString first: position - 1).
			  (aString copyReplaceFrom: position to: end with: '').
			  (aString
				   copyReplaceFrom: position
				   to: position
				   with: (self oneOf: #( '[' ']' '{' '}' '"' ',' '-' '9' '\u0000' '\' 'null' '1e999' ))).
			  (aString copyReplaceFrom: position to: position with: (random nextInteger: 16r2FFF) asCharacter asString).
			  (aString copyReplaceFrom: position to: position - 1 with: (aString copyFrom: position to: end)) }
]

{ #category : 'numbers' }
CwMessageGenerator >> exportNumber [
	"Mostly that of an object that the client sent."

	(self chance: 0.05) ifTrue: [ ^ self oneOf: #( 0 7 -99999 0.5 'x' nil ) ].
	^ (random nextInteger: exports + 1) negated
]

{ #category : 'expressions' }
CwMessageGenerator >> expression: anInteger [
	"Answer an expression that is nested at most as deeply as anInteger says."

	| kind inner readable |
	anInteger = 0 ifTrue: [ ^ self plain ].
	inner := [ self expression: anInteger - 1 ].
	kind := self oneOf:
		        #( plain plain array object set map error export export promise writable readable blob pipeline import request ).
	kind = #plain ifTrue: [ ^ self plain ].
	kind = #array ifTrue: [ ^ { ((1 to: (random nextInteger: 4)) collect: [ :each | inner value ]) } ].
	kind = #object ifTrue: [
			^ OrderedDictionary newFromPairs: {
					  'a'.
					  inner value.
					  'toString'.
					  inner value } ].
	kind = #set ifTrue: [
			^ {
				  'set'.
				  {
					  self plainOrStrange.
					  self plain } } ].
	kind = #map ifTrue: [
			^ {
				  'map'.
				  { {
					  self plain.
					  self plainOrStrange } } } ].
	kind = #error ifTrue: [
			^ {
				  'error'.
				  'Error'.
				  'random'.
				  nil.
				  (OrderedDictionary newFromPairs: {
						   'p'.
						   self plainOrStrange }) } ].
	kind = #pipeline ifTrue: [ ^ self call ].
	kind = #import ifTrue: [
			^ {
				  'import'.
				  self callNumber } ].
	(#( #export #promise #writable ) includes: kind) ifTrue: [
			^ {
				  kind asString.
				  self newExport } ].
	readable := self readable.
	kind = #request ifTrue: [
			^ {
				  'request'.
				  'http://example.com/'.
				  (OrderedDictionary newFromPairs: {
						   'method'.
						   'PUT'.
						   'body'.
						   readable }) } ].
	(kind = #readable or: [ readable isNil ]) ifTrue: [ ^ readable ].
	^ {
		  'blob'.
		  'text/plain'.
		  readable }
]

{ #category : 'initialization' }
CwMessageGenerator >> initialize [

	super initialize.
	pushes := 0.
	exports := 0.
	pipes := OrderedCollection new
]

{ #category : 'expressions' }
CwMessageGenerator >> map [

	^ {
		  'remap'.
		  self callNumber.
		  (self oneOf: #( #(  ) #( 'list' ) )).
		  (self oneOf: #( #(  ) #( #( 'import' 0 ) ) )).
		  (self oneOf: #( #( #( 'pipeline' 0 ) ) #( 1 ) #( #( 'pipeline' -1 #( 'echo' ) #( #( 'pipeline' 0 ) ) )
			         #( 'pipeline' 1 ) ) #( #( 'pipeline' -1 #( 'make' ) #(  ) ) #( 'pipeline' 1 ) )
			      #( #( 'remap' 0 #(  ) #(  ) #( #( 'pipeline' 0 ) ) ) 1 ) )) }
]

{ #category : 'messages' }
CwMessageGenerator >> message [

	| kind |
	kind := self oneOf: #( push push push push push pull pull stream stream stream pipe pipe release resolve reject other ).
	kind = #push ifTrue: [ ^ self push ].
	kind = #pipe ifTrue: [ ^ self pipe ].
	kind = #stream ifTrue: [ ^ self stream ].
	kind = #pull ifTrue: [
			^ {
				  'pull'.
				  self callNumber } ].
	kind = #release ifTrue: [ ^ self release ].
	kind = #other ifTrue: [ ^ self strangeMessage ].
	^ {
		  kind asString.
		  self exportNumber.
		  (self expression: 3) }
]

{ #category : 'messages' }
CwMessageGenerator >> messages: anInteger [
	"Answer the texts of that many messages."

	^ (1 to: anInteger) collect: [ :each | CwJsonWriter write: self message ]
]

{ #category : 'numbers' }
CwMessageGenerator >> newExport [

	(self chance: 0.98) ifTrue: [ exports := exports + 1 ].
	^ exports negated
]

{ #category : 'choosing' }
CwMessageGenerator >> oneOf: aCollection [

	^ aCollection atRandom: random
]

{ #category : 'expressions' }
CwMessageGenerator >> path [

	^ (1 to: (random nextInteger: 2)) collect: [ :each |
		  self oneOf: #( 'echo' 'echo' 'ask' 'wait' 'make' 'make' 'read' 'write' 'stream' 'blob' 'list' 0 1 'class' 'length' ) ]
]

{ #category : 'messages' }
CwMessageGenerator >> pipe [

	pushes := pushes + 1.
	pipes add: pushes.
	^ #( 'pipe' )
]

{ #category : 'numbers' }
CwMessageGenerator >> pipeNumber [
	"Mostly that of a pipe that nobody reads."

	^ (pipes isEmpty or: [ self chance: 0.02 ])
		  ifTrue: [ self callNumber ]
		  ifFalse: [ pipes removeFirst ]
]

{ #category : 'expressions' }
CwMessageGenerator >> plain [
	"A value that is the same on both sides."

	^ self oneOf:
		  #( nil true false 0 1 -7 1.5 1.0e300 '' 'text' #( 'undefined' ) #( 'nan' ) #( 'inf' ) #( 'date' 1234 ) #( 'date' nil )
		     #( 'bigint' '12345678901234567890' ) #( 'bytes' 'aGVsbG8h' ) #( 'error' 'TypeError' 'no' ) #( 'url' 'http://example.com/' )
		     #( 'regexp' 'a+' 'g' ) #( 'headers' #( #( 'a' 'b' ) ) ) #( 'set' #( 1 2 ) ) #( 'map' #( #( 1 2 ) ) ) )
]

{ #category : 'expressions' }
CwMessageGenerator >> plainOrStrange [
	"Not every value may stand everywhere."

	^ (self chance: 0.95)
		  ifTrue: [ self plain ]
		  ifFalse: [ self expression: 1 ]
]

{ #category : 'messages' }
CwMessageGenerator >> push [

	| expression |
	expression := self oneOf: {
			              self call.
			              self call.
			              self call.
			              self map.
			              (self expression: 3) }.
	pushes := pushes + 1.
	^ {
		  'push'.
		  expression }
]

{ #category : 'expressions' }
CwMessageGenerator >> readable [
	"Mostly a pipe that nobody reads."

	(pipes isEmpty and: [ self chance: 0.99 ]) ifTrue: [ ^ nil ].
	^ {
		  'readable'.
		  self pipeNumber }
]

{ #category : 'messages' }
CwMessageGenerator >> release [
	"What is released cannot be used again, so this is mostly the last call."

	(pushes < 5 or: [ self chance: 0.8 ]) ifTrue: [ ^ self push ].
	^ {
		  'release'.
		  self callNumber.
		  1 }
]

{ #category : 'initialization' }
CwMessageGenerator >> seed: anInteger [

	random := Random seed: anInteger
]

{ #category : 'messages' }
CwMessageGenerator >> strangeMessage [
	"Most of these end the session, so they are rare."

	(self chance: 0.8) ifTrue: [ ^ self push ].
	^ self oneOf: {
			  (Array with: 'abort' with: (self expression: 2)).
			  (self expression: 3).
			  #(  ).
			  #( 'push' ).
			  #( 'dance' 1 ) }
]

{ #category : 'messages' }
CwMessageGenerator >> stream [

	| message |
	message := {
		           'stream'.
		           {
			           'pipeline'.
			           self callNumber.
			           { (self oneOf: #( 'write' 'write' 'write' 'close' 'abort' 'echo' )) }.
			           { (self expression: 2) } } }.
	pushes := pushes + 1.
	^ message
]
