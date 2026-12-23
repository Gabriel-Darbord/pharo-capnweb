"
I play every scenario between a client and a server of this image, and compare the outcomes with those of Node with Node, which `CwScenarios` keeps. `interop/four-ways.mjs` also mixes both sides, and needs Node.
"
Class {
	#name : 'CwScenarioTest',
	#superclass : 'TestCase',
	#instVars : [
		'server'
	],
	#category : 'CapnWeb-Tests-Interop',
	#package : 'CapnWeb-Tests',
	#tag : 'Interop'
}

{ #category : 'accessing' }
CwScenarioTest >> defaultTimeLimit [
	"One test plays all scenarios, and some of them wait on purpose."

	^ 1 minute
]

{ #category : 'running' }
CwScenarioTest >> setUp [

	super setUp.
	server := CwScenarioServer startOn: 0
]

{ #category : 'running' }
CwScenarioTest >> tearDown [

	server stop.
	super tearDown
]

{ #category : 'tests' }
CwScenarioTest >> testEveryStepIsKnown [
	"A step or a form that only one side knows would fail there. One that nobody uses is left over."

	| used |
	used := CwScenarios all flatCollect: [ :each | (each at: 'scenario') at: 'steps' ].
	self
		assertCollection: ((Pragma allNamed: #scenarioStep: in: CwScenarioPlayer) collect: [ :each | each arguments first ])
		hasSameElements: (used collect: [ :each | each first ] as: Set)
]

{ #category : 'tests' }
CwScenarioTest >> testPharoWithPharo [

	CwScenarios all do: [ :each |
			| outcomes |
			outcomes := CwScenarioPlayer play: { (each at: 'scenario') } at: server address.
			self assert: (CwJsonReader parse: (CwJsonWriter write: outcomes)) equals: (each at: 'outcomes') ]
]
