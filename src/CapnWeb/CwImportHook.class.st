"
I stand for something of the other side of a session. My `import` is the entry in the table of the session, which I share with all the other hooks for the same thing.
"
Class {
	#name : 'CwImportHook',
	#superclass : 'CwHook',
	#instVars : [
		'import'
	],
	#category : 'CapnWeb-Hooks',
	#package : 'CapnWeb',
	#tag : 'Hooks'
}

{ #category : 'instance creation' }
CwImportHook class >> on: aCwImport [

	^ self new
		  import: aCwImport;
		  yourself
]

{ #category : 'calling' }
CwImportHook >> callPath: anArray with: aCwPayload [

	^ self protect: [ import callPath: anArray with: aCwPayload ] releasing: aCwPayload
]

{ #category : 'references' }
CwImportHook >> dup [

	^ CwImportHook on: import
]

{ #category : 'calling' }
CwImportHook >> flush [

	import session flush
]

{ #category : 'calling' }
CwImportHook >> getPath: anArray [

	^ self protect: [ import getPath: anArray ] releasing: CwPayload empty
]

{ #category : 'accessing' }
CwImportHook >> import: aCwImport [

	import := aCwImport.
	import retain
]

{ #category : 'references' }
CwImportHook >> importIdFor: aCwSession [

	^ import idFor: aCwSession
]

{ #category : 'calling' }
CwImportHook >> mapPath: anArray captures: aCwPayload instructions: anotherArray [

	^ self protect: [ import mapPath: anArray captures: aCwPayload instructions: anotherArray ] releasing: aCwPayload
]

{ #category : 'streams' }
CwImportHook >> newFlow [

	^ import newFlow
]

{ #category : 'calling' }
CwImportHook >> pull [

	^ import pull
]

{ #category : 'private' }
CwImportHook >> releaseOnce [

	import release
]

{ #category : 'streams' }
CwImportHook >> streamPath: anArray with: aCwPayload [

	^ [ import streamPath: anArray with: aCwPayload ]
		  on: Error
		  do: [ :error |
				  aCwPayload release.
				  CwWrite result: (CwDeferred rejected: error asCapnWebError) size: 0 ]
]

{ #category : 'references' }
CwImportHook >> whenBroken: aCwBrokenCallback [

	import whenBroken: aCwBrokenCallback
]
