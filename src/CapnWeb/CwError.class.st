"
I am an error of Cap'n Web: one that came from the other side, one that the library found, or one that an exposed method signals on purpose.

The other side sees my `name`, which is the class of the error in JavaScript, my message and my `properties`. It sees nothing of any other Pharo error.

	CwError signal: 'No such user'.
	CwError rangeError: 'The amount must be positive'.
	(CwError name: 'NotFound' message: 'No such user')
		propertyAt: 'id' put: 42;
		signal

`stack` is the stack that the other side sent, if it sent one. `origin` is the Pharo exception that I stand for, if there is one: it never leaves the image unless the user asks for it.
"
Class {
	#name : 'CwError',
	#superclass : 'Error',
	#instVars : [
		'name',
		'properties',
		'stack',
		'origin'
	],
	#category : 'CapnWeb-Values',
	#package : 'CapnWeb',
	#tag : 'Values'
}

{ #category : 'instance creation' }
CwError class >> message: aString [

	^ self name: 'Error' message: aString
]

{ #category : 'instance creation' }
CwError class >> name: aString message: anotherString [

	^ self new
		  name: aString;
		  messageText: anotherString;
		  yourself
]

{ #category : 'instance creation' }
CwError class >> range: aString [

	^ self name: 'RangeError' message: aString
]

{ #category : 'signalling' }
CwError class >> rangeError: aString [

	^ (self range: aString) signal
]

{ #category : 'signalling' }
CwError class >> syntaxError: aString [

	^ (self name: 'SyntaxError' message: aString) signal
]

{ #category : 'instance creation' }
CwError class >> type: aString [

	^ self name: 'TypeError' message: aString
]

{ #category : 'signalling' }
CwError class >> typeError: aString [

	^ (self type: aString) signal
]

{ #category : 'converting' }
CwError >> asCapnWebError [

	^ self
]

{ #category : 'comparing' }
CwError >> hasSameContentsAs: aCwError [
	"Two exceptions are never equal, so this is what a test can ask."

	^ self name = aCwError name and: [ self messageText = aCwError messageText and: [ self properties = aCwError properties ] ]
]

{ #category : 'accessing' }
CwError >> messageText [

	^ messageText ifNil: [ '' ]
]

{ #category : 'accessing' }
CwError >> name [

	^ name ifNil: [ 'Error' ]
]

{ #category : 'accessing' }
CwError >> name: aString [

	name := aString
]

{ #category : 'accessing' }
CwError >> origin [

	^ origin
]

{ #category : 'accessing' }
CwError >> origin: anException [

	origin := anException
]

{ #category : 'printing' }
CwError >> printOn: aStream [

	aStream nextPutAll: self name.
	self messageText ifNotEmpty: [ :text |
			aStream
				nextPutAll: ': ';
				nextPutAll: text ]
]

{ #category : 'accessing' }
CwError >> properties [
	"Answer the other fields of the error, such as `cause` or `code`, by name."

	^ properties ifNil: [ properties := OrderedDictionary new ]
]

{ #category : 'accessing' }
CwError >> propertyAt: aString [

	^ self properties at: aString ifAbsent: [ CwUndefined default ]
]

{ #category : 'accessing' }
CwError >> propertyAt: aString put: anObject [

	^ self properties at: aString put: anObject
]

{ #category : 'accessing' }
CwError >> stack [

	^ stack
]

{ #category : 'accessing' }
CwError >> stack: aString [

	stack := aString
]

{ #category : 'copying' }
CwError >> withoutProperties [
	"Answer a new error with my name and my message, which nobody has signalled yet."

	^ (self class name: self name copy message: self messageText copy)
		  stack: stack copy;
		  origin: origin;
		  yourself
]
