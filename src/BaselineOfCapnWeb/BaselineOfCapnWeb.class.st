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
			spec
				package: 'CapnWeb';
				package: 'CapnWeb-Tests' with: [ spec requires: #( 'CapnWeb' ) ].
			spec
				group: 'default' with: #( 'CapnWeb' );
				group: 'tests' with: #( 'CapnWeb-Tests' );
				group: 'all' with: #( 'default' 'tests' ) ]
]
