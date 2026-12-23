"
I am an error that fails when somebody asks what happened, as an error of an application may. The one who called must get an answer nevertheless.

	[ CwSpeechlessError signal ] on: Error do: [ :error | error messageText ]
"
Class {
	#name : 'CwSpeechlessError',
	#superclass : 'Error',
	#category : 'CapnWeb-Tests-Sessions',
	#package : 'CapnWeb-Tests',
	#tag : 'Sessions'
}

{ #category : 'accessing' }
CwSpeechlessError >> messageText [

	^ self error: 'No words'
]
