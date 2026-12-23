"
I load Cap'n Web for Pharo.

	Metacello new
		baseline: 'CapnWeb';
		repository: 'github://Gabriel-Darbord/pharo-capnweb:main/src';
		load

The group `default` holds the library. The group `tests` adds its tests. The group `all` holds everything.
"
Class {
	#name : 'BaselineOfCapnWeb',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfCapnWeb',
	#package : 'BaselineOfCapnWeb'
}

{ #category : 'baselines' }
BaselineOfCapnWeb >> baseline: spec [

	<baseline>
	spec for: #common do: [
		self webSocket: spec.
		spec
			package: 'CapnWeb' with: [ spec requires: #( 'Zinc-WebSocket-Core' ) ];
			package: 'CapnWeb-Tests' with: [ spec requires: #( 'CapnWeb' ) ].
		spec
			group: 'default' with: #( 'CapnWeb' );
			group: 'tests' with: #( 'CapnWeb-Tests' );
			group: 'all' with: #( 'default' 'tests' ) ]
]

{ #category : 'dependencies' }
BaselineOfCapnWeb >> webSocket: spec [
	"Pharo comes with Zinc, but without its WebSocket package. I load this one package alone, at a fixed commit. The baselines of Zinc would replace the Zinc of the image too."

	spec package: 'Zinc-WebSocket-Core' with: [
		spec repository: 'github://svenvc/zinc:fb114d59e982915f15fc166a90ad7d7a1868bb96/repository' ]
]
