"
I stand for the main object of the other side. To release me is to end the session.
"
Class {
	#name : 'CwMainHook',
	#superclass : 'CwImportHook',
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'private' }
CwMainHook >> releaseOnce [

	import session close
]
