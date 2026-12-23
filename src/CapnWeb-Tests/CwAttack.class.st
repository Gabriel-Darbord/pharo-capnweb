"
I am one thing that a hostile peer can try on a server whose main object is a `CwVault`: the texts of its messages, and what the last answer of the server must look like.

	CwAttack all.
	CwAttack all first messages

`endsSession` is true if the server must end the session. Otherwise the session goes on. In no case an answer may contain the word 'swordfish'.

The list was written before the server. The same list is played on a session alone, on the HTTP server and on the WebSocket server.
"
Class {
	#name : 'CwAttack',
	#superclass : 'Object',
	#instVars : [
		'name',
		'messages',
		'pattern',
		'endsSession'
	],
	#category : 'CapnWeb-Tests-Hostile',
	#package : 'CapnWeb-Tests',
	#tag : 'Hostile'
}

{ #category : 'attacks' }
CwAttack class >> all [

	^ {
		  self onNames.
		  self onPaths.
		  self onNumbers.
		  self onSizes.
		  self onCounts.
		  self onShapes.
		  self onReferences.
		  self onMaps.
		  self onStreams } flattened
]

{ #category : 'instance creation' }
CwAttack class >> answer: aString with: aCollection expect: aRegexString [
	"The server must answer the last pull with a text in which the expression matches, and go on."

	^ self new
		  name: aString
		  messages: aCollection
		  pattern: aRegexString
		  endsSession: false;
		  yourself
]

{ #category : 'attacks' }
CwAttack class >> echo: anExpression times: anInteger expect: aRegexString [
	"The server must refuse an array with so many of these."

	^ self
		  end: ('{1} times {2}' format: {
					   anInteger.
					   (anExpression truncateTo: 20) })
		  with: { ('["push",["pipeline",0,["echo"],[[[{1}]]]]]' format: { (',' join: (Array new: anInteger withAll: anExpression)) }) }
		  expect: aRegexString
]

{ #category : 'instance creation' }
CwAttack class >> end: aString with: aCollection expect: aRegexString [
	"The server must end the session, with an error in which the expression matches."

	^ self new
		  name: aString
		  messages: aCollection
		  pattern: aRegexString
		  endsSession: true;
		  yourself
]

{ #category : 'accessing' }
CwAttack class >> keysThatCollide: anInteger [
	"Answer 2^anInteger strings with the same hash in Pharo. The two blocks change the hash in the same way, so they can take each other's place anywhere in a string."

	^ (0 to: (1 bitShift: anInteger) - 1) collect: [ :number |
			  String streamContents: [ :out |
				  1 to: anInteger do: [ :index | out nextPutAll: (#( 'eilbcn' 'spvbeu' ) at: (number bitAt: index) + 1) ] ] ]
]

{ #category : 'attacks' }
CwAttack class >> mapWith: aString expect: aRegexString [
	"The captures and instructions of aString give an error, or something harmless, and the session goes on."

	^ self
		  answer: 'map with ' , aString
		  with: {
				  '["push",["pipeline",0,["echo"],[[[1,2,3]]]]]'.
				  ('["push",["remap",1,[],{1}]]' format: { aString }).
				  '["pull",2]' }
		  expect: aRegexString
]

{ #category : 'accessing' }
CwAttack class >> numbersThatCollide: anInteger [
	"Answer so many numbers of objects with the same hash in Pharo, which looks at 28 bits only."

	^ (1 to: anInteger) collect: [ :each | (each bitShift: 28) negated ]
]

{ #category : 'attacks' }
CwAttack class >> onCounts [
	"A few bytes in a text may need much more memory, or much work, when they are read."

	| keys ones twins |
	keys := ',' join: ((1 to: 11000) collect: [ :each | '"k' , each printString , '":1' ]).
	ones := ',' join: (Array new: 9000 withAll: '1').
	twins := ',' join: ((self keysThatCollide: 9) collect: [ :each | '"' , each , '":1' ]).
	^ {
		  (self echo: '{}' times: 5000 expect: 'bytes wait in memory').
		  (self echo: '[[]]' times: 10500 expect: 'too much work').
		  (self echo: 'null' times: 25000 expect: 'too much work').
		  (self echo: '["undefined"]' times: 6000 expect: 'too much work').
		  (self echo: ('["bigint","{1}"]' format: { (String new: 16384 withAll: $9) }) times: 3 expect: 'too much work').
		  (self
			   echo: ('["bytes","{1}"]' format: { (String new: 400000 withAll: $A) })
			   times: 3
			   expect: 'bytes wait in memory|too much work').
		  (self end: 'many keys' with: { ('["push",{1}]' format: { ('{' , keys , '}') }) } expect: 'too much work').
		  (self
			   answer: 'keys that collide'
			   with: {
					   ('["push",["pipeline",0,["echo"],[{1}]]]' format: { ('{' , twins , '}') }).
					   '["pull",1]' }
			   expect: '"(spvbeu)+"').
		  (self end: 'a long wrong message' with: { ('["what",[{1}]]' format: { ones }) } expect: 'bad RPC message') }
]

{ #category : 'attacks' }
CwAttack class >> onMaps [
	"Instructions that the server follows for each element of an array."

	| echo |
	echo := '["push",["pipeline",0,["echo"],[[[1,2,3]]]]]'.
	^ {
		  (self mapWith: '[],[]' expect: 'Invalid empty mapper').
		  (self mapWith: '[],[["export",-1]]' expect: 'cannot refer to exports').
		  (self mapWith: '[],[["promise",-1]]' expect: 'cannot refer to exports').
		  (self mapWith: '[],[["pipeline",1]]' expect: 'no such entry').
		  (self mapWith: '[],[["pipeline",-1]]' expect: 'no such entry').
		  (self mapWith: '[],[["evaluate","1+1"],1]' expect: 'unknown special value').
		  (self mapWith: '[["import",0]],[["pipeline",-1,["secret"],[]]]' expect: 'is not a function').
		  (self mapWith: '[],[["pipeline",0,["class"]]]' expect: '\["undefined"\]').
		  (self mapWith: '[],[["remap",0,[],[["import",-1]],[1]]]' expect: 'no such entry').
		  (self end: 'map over nothing' with: { '["push",["remap",99,[],[],[1]]]' } expect: 'no such entry').
		  (self
			   end: 'map without instructions'
			   with: {
					   echo.
					   '["push",["remap",1,[],[]]]' }
			   expect: 'unknown special value').
		  (self
			   end: 'map with instructions that are no array'
			   with: {
					   echo.
					   '["push",["remap",1,[],[],"x"]]' }
			   expect: 'unknown special value').
		  (self
			   end: 'map with a strange capture'
			   with: {
					   echo.
					   '["push",["remap",1,[],[["pipeline",0]],[1]]]' }
			   expect: 'unknown map capture').
		  (self
			   end: 'map with a capture that does not exist'
			   with: {
					   echo.
					   '["push",["remap",1,[],[["import",0],["import",99]],[1]]]' }
			   expect: 'no such entry').
		  (self
			   end: 'map that grows'
			   with: { echo } , ((1 to: 12) collect: [ :each |
					    '["push",["remap",{1},[],[],[[[["pipeline",0],["pipeline",0],["pipeline",0],["pipeline",0]]]]]]' format: { each } ])
				   , { '["pull",13]' }
			   expect: 'too much work').
		  (self
			   end: 'long text for each element'
			   with: {
					   ('["push",["pipeline",0,["echo"],[[[{1}]]]]]' format: { (',' join: (Array new: 1000 withAll: '1')) }).
					   ('["push",["remap",1,[],[],["{1}"]]]' format: { (String new: 10000 withAll: $a) }).
					   '["pull",2]' }
			   expect: 'too much work').
		  (self
			   end: 'long name for each element'
			   with: {
					   ('["push",["pipeline",0,["echo"],[[[{1}]]]]]' format: { (',' join: (Array new: 100 withAll: '{}')) }).
					   ('["push",["remap",1,[],[],[["pipeline",0,["{1}"]]]]]' format: { (String new: 10000 withAll: $a) }).
					   '["pull",2]' }
			   expect: 'too much work') }
]

{ #category : 'attacks' }
CwAttack class >> onNames [
	"Names of methods that an object has, but does not expose."

	^ #( 'class' 'perform:' 'perform' 'perform:with:' 'halt' 'inspect' 'copy' 'yourself' 'secret' 'secret:' 'square:' 'printString'
	     'instVarAt:' 'instVarNamed:' 'become:' 'initialize' 'evaluate:' 'compile:' 'subclassResponsibility' 'doesNotUnderstand:'
	     'value' 'Smalltalk' 'Object' '' ' square' 'Square' '__proto__' 'constructor' 'toString' 'then' ) , {
		  'n\u0061me\u0000'.
		  (String new: 10000 withAll: $a) } collect: [ :each |
		  self push: ('["pipeline",0,["{1}"],["secret"]]' format: { each }) expect: '"TypeError".*is not a function' ]
]

{ #category : 'attacks' }
CwAttack class >> onNumbers [
	"Numbers of objects that do not exist, or do not exist any more, and wrong counts."

	| unknown |
	unknown := 'no such'.
	^ {
		  (self end: 'pull nothing' with: { '["pull",99]' } expect: unknown).
		  (self end: 'pull a text' with: { '["pull","0"]' } expect: 'bad RPC message').
		  (self end: 'pull half' with: { '["pull",0.5]' } expect: 'bad RPC message').
		  (self end: 'pull without a number' with: { '["pull"]' } expect: 'bad RPC message').
		  (self end: 'call on nothing' with: { '["push",["pipeline",99,["square"],[1]]]' } expect: unknown).
		  (self end: 'call on a negative number' with: { '["push",["pipeline",-1,["square"],[1]]]' } expect: unknown).
		  (self end: 'call on itself' with: { '["push",["pipeline",1,["square"],[1]]]' } expect: unknown).
		  (self end: 'import nothing' with: { '["push",["pipeline",0,["echo"],[["import",-7]]]]' } expect: unknown).
		  (self end: 'release nothing' with: { '["release",99,1]' } expect: unknown).
		  (self end: 'release too often at once' with: { '["release",0,2]' } expect: 'refcount').
		  (self
			   end: 'release twice'
			   with: { '["push",["pipeline",0,["square"],[1]]]'. '["release",1,1]'. '["release",1,1]' }
			   expect: unknown).
		  (self
			   end: 'use after a release'
			   with: { '["push",["pipeline",0,["square"],[1]]]'. '["release",1,1]'. '["push",["pipeline",1,["square"],[1]]]' }
			   expect: unknown).
		  (self end: 'release none' with: { '["release",0,0]' } expect: 'bad RPC message').
		  (self end: 'release less than none' with: { '["release",0,-5]' } expect: 'bad RPC message').
		  (self end: 'release half' with: { '["release",0,0.5]' } expect: 'bad RPC message').
		  (self end: 'release without a count' with: { '["release",0]' } expect: 'bad RPC message').
		  (self end: 'release very often' with: { '["release",0,1e300]' } expect: 'refcount|bad RPC message').
		  (self
			   end: 'export with the number of a call'
			   with: { '["push",["pipeline",0,["echo"],[["export",5]]]]' }
			   expect: 'cannot have the number').
		  (self
			   end: 'export with the number of the main object'
			   with: { '["push",["pipeline",0,["echo"],[["export",0]]]]' }
			   expect: 'cannot have the number').
		  (self end: 'promise twice' with: { '["push",["pipeline",0,["echo"],[["promise",-1],["promise",-1]]]]' } expect: 'reusing') }
]

{ #category : 'attacks' }
CwAttack class >> onPaths [
	"Properties that lead into an object, or into the library."

	| undefined |
	undefined := '\["undefined"\]'.
	^ {
		  (self push: '["pipeline",0,["secret"]]' expect: undefined).
		  (self push: '["pipeline",0,["class"]]' expect: undefined).
		  (self push: '["pipeline",0,["class","name"]]' expect: 'TypeError').
		  (self push: '["pipeline",0,["name","size"]]' expect: undefined).
		  (self push: '["pipeline",0,["name",0]]' expect: undefined).
		  (self push: '["pipeline",0,["square","selector"]]' expect: undefined).
		  (self push: '["pipeline",0,["square","block"]]' expect: undefined).
		  (self push: '["pipeline",0,["square","perform:"],["secret"]]' expect: 'is not a function').
		  (self push: '["pipeline",0,["name"],[]]' expect: 'is not a function').
		  (self push: '["pipeline",0,[0]]' expect: undefined).
		  (self push: '["pipeline",0,[1]]' expect: undefined).
		  (self push: '["pipeline",0,[-1]]' expect: undefined).
		  (self push: '["pipeline",0,[1.5]]' expect: undefined).
		  (self push: '["pipeline",0,[1],[]]' expect: 'is not a function').
		  (self push: '["pipeline",0,[],[]]' expect: 'is not a function').
		  (self push: '["pipeline",0,[]]' expect: 'as a promise').
		  (self
			   answer: 'element of an array'
			   with: { '["push",["pipeline",0,["echo"],[[[1,2,3]]]]]'. '["push",["pipeline",1,[-1]]]'. '["pull",2]' }
			   expect: undefined).
		  (self
			   answer: 'far element of an array'
			   with: { '["push",["pipeline",0,["echo"],[[[1,2,3]]]]]'. '["push",["pipeline",1,[1e300]]]'. '["pull",2]' }
			   expect: undefined).
		  (self
			   answer: 'size of an array'
			   with: { '["push",["pipeline",0,["echo"],[[[1,2,3]]]]]'. '["push",["pipeline",1,["size"]]]'.
			   '["pull",2]' }
			   expect: undefined).
		  (self end: 'path with an object' with: { '["push",["pipeline",0,[{"a":1}]]]' } expect: 'unknown special value').
		  (self end: 'path that is no array' with: { '["push",["pipeline",0,"name"]]' } expect: 'unknown special value') }
]

{ #category : 'attacks' }
CwAttack class >> onReferences [
	"Values that point to themselves, and values that grow."

	^ {
		  (self
			   end: 'promise that is its own result'
			   with: { '["push",["promise",-1]]'. '["resolve",-1,["import",1]]'. '["push",["pipeline",1,["a"]]]' }
			   expect: 'too much work').
		  (self
			   end: 'value that doubles'
			   with: { '["push",["pipeline",0,["echo"],["a"]]]' }
				   ,
				   ((1 to: 25) collect: [ :each | '["push",["pipeline",0,["echo"],[[[["pipeline",{1}],["pipeline",{1}]]]]]]' format: { each } ])
				   , { '["pull",26]' }
			   expect: 'too much work') }
]

{ #category : 'attacks' }
CwAttack class >> onShapes [
	"Messages that are none."

	| bad |
	bad := 'bad RPC message'.
	^ {
		  (self end: 'empty text' with: { '' } expect: 'Error').
		  (self end: 'no JSON' with: { 'hello' } expect: 'SyntaxError').
		  (self end: 'two values' with: { '["pull",0] ["pull",0]' } expect: 'SyntaxError').
		  (self end: 'half a message' with: { '["push",["pipe' } expect: 'SyntaxError').
		  (self end: 'number' with: { '3' } expect: bad).
		  (self end: 'null' with: { 'null' } expect: bad).
		  (self end: 'object' with: { '{"push":1}' } expect: bad).
		  (self end: 'empty array' with: { '[]' } expect: bad).
		  (self end: 'array in an array' with: { '[["push",1]]' } expect: bad).
		  (self end: 'unknown message' with: { '["receivePush:",1]' } expect: bad).
		  (self end: 'message with the name of a method' with: { '["abort:",1]' } expect: bad).
		  (self end: 'push nothing' with: { '["push"]' } expect: bad).
		  (self end: 'resolve nothing' with: { '["resolve",1]' } expect: bad).
		  (self end: 'unknown instruction' with: { '["push",["evaluate","1+1"]]' } expect: 'unknown special value').
		  (self end: 'instruction with the name of a method' with: { '["push",["readDate:",1]]' } expect: 'unknown special value').
		  (self end: 'empty instruction' with: { '["push",[]]' } expect: 'unknown special value').
		  (self end: 'instruction without its parts' with: { '["push",["pipeline"]]' } expect: 'unknown special value').
		  (self end: 'too many parts' with: { '["push",["pipeline",0,["echo"],[],1]]' } expect: 'unknown special value').
		  (self end: 'arguments that are no array' with: { '["push",["pipeline",0,["echo"],"x"]]' } expect: 'unknown special value').
		  (self end: 'wrong base 64' with: { '["push",["bytes","%%%%"]]' } expect: 'unknown special value').
		  (self
			   end: 'error with a wrong property bag'
			   with: { '["push",["error","Error","x",null,"y"]]' }
			   expect: 'unknown special value') }
]

{ #category : 'attacks' }
CwAttack class >> onSizes [
	"What costs little to send and much to read."

	^ {
		  (self
			   end: 'deep arrays'
			   with: { ('["push",{1}]' format: { (self
						     put: '[['
						     and: ']]'
						     around: '1'
						     times: 1000) }) }
			   expect: 'depth|deeply').
		  (self
			   end: 'very deep arrays'
			   with: { (self
					    put: '['
					    and: ']'
					    around: '1'
					    times: 200000) }
			   expect: 'depth|deeply').
		  (self
			   end: 'deep objects'
			   with: { ('["push",{1}]' format: { (self
						     put: '{"a":'
						     and: '}'
						     around: '1'
						     times: 1000) }) }
			   expect: 'depth|deeply').
		  (self
			   end: 'deep calls'
			   with: { ('["push",{1}]' format: { (self
						     put: '["pipeline",0,["echo"],['
						     and: ']]'
						     around: '1'
						     times: 1000) }) }
			   expect: 'depth|deeply').
		  (self end: 'open arrays' with: { (String new: 200000 withAll: $[) } expect: 'depth|deeply').
		  (self
			   end: 'long bigint'
			   with: { ('["push",["bigint","{1}"]]' format: { (String new: 16385 withAll: $9) }) }
			   expect: 'maximum length').
		  (self push: '["pipeline",0,["square"],[1e999999999]]' expect: '\["(inf|error)"').
		  (self push: '["pipeline",0,["echo"],[1e-999999999]]' expect: '0').
		  (self push: ('["pipeline",0,["echo"],[{1}]]' format: { (String new: 100000 withAll: $9) }) expect: '\["(inf|error)"').
		  (self push: '["date",1e300]' expect: '\["date",null\]') }
]

{ #category : 'attacks' }
CwAttack class >> onStreams [
	"Streams without an end, and pipes that are used in a way for which they are not made."

	| pipe long |
	pipe := '["pipe"]'.
	long := String new: 100000 withAll: $a.
	^ {
		  (self
			   end: 'endless stream that nobody reads'
			   with: { pipe } , (Array new: 20 withAll: '["stream",["pipeline",1,["write"],["' , long , '"]]]')
			   expect: 'wait in memory').
		  (self
			   end: 'endless blob'
			   with: {
					   pipe.
					   '["push",["pipeline",0,["echo"],[["blob","",["readable",1]]]]]' }
				   , (Array new: 20 withAll: '["stream",["pipeline",1,["write"],[["bytes","' , long , '"]]]]')
			   expect: 'wait in memory').
		  (self end: 'many pipes' with: (Array new: 210 withAll: pipe) expect: 'references are held').
		  (self
			   end: 'read a pipe twice'
			   with: { pipe } , (Array new: 2 withAll: '["push",["pipeline",0,["echo"],[["readable",1]]]]')
			   expect: 'already consumed').
		  (self end: 'read the main object' with: { '["push",["pipeline",0,["echo"],[["readable",0]]]]' } expect: 'is not a pipe').
		  (self end: 'read nothing' with: { '["push",["pipeline",0,["echo"],[["readable",77]]]]' } expect: 'is not a pipe').
		  (self end: 'read a text' with: { '["push",["pipeline",0,["echo"],[["readable","1"]]]]' } expect: 'unknown special value').
		  (self
			   end: 'write to the number of a call'
			   with: { '["push",["pipeline",0,["echo"],[["writable",3]]]]' }
			   expect: 'cannot have the number').
		  (self
			   end: 'blob without a stream'
			   with: { '["push",["pipeline",0,["echo"],[["blob","",7]]]]' }
			   expect: 'must be serialized as a ReadableStream').
		  (self end: 'write to nothing' with: { '["stream",["pipeline",99,["write"],[1]]]' } expect: 'no such entry').
		  (self
			   end: 'write to a released pipe'
			   with: {
					   pipe.
					   '["release",1,1]'.
					   '["stream",["pipeline",1,["write"],[1]]]' }
			   expect: 'no such entry').
		  (self
			   answer: 'write after the end'
			   with: {
					   pipe.
					   '["stream",["pipeline",1,["close"],[]]]'.
					   '["stream",["pipeline",1,["write"],[1]]]' }
			   expect: 'The stream is closed').
		  (self
			   answer: 'other method of a pipe'
			   with: {
					   pipe.
					   '["stream",["pipeline",1,["class"],[]]]' }
			   expect: 'Unknown WritableStream method').
		  (self
			   answer: 'property of a pipe'
			   with: {
					   pipe.
					   '["push",["pipeline",1,["chunks"]]]'.
					   '["pull",2]' }
			   expect: 'Cannot access properties').
		  (self
			   answer: 'stream to a method that is not exposed'
			   with: { '["stream",["pipeline",0,["secret"],[]]]' }
			   expect: 'is not a function') }
]

{ #category : 'instance creation' }
CwAttack class >> push: anExpression expect: aRegexString [
	"Ask for the value of one expression."

	^ self
		  answer: anExpression
		  with: {
				  ('["push",' , anExpression , ']').
				  '["pull",1]' }
		  expect: aRegexString
]

{ #category : 'private' }
CwAttack class >> put: aString and: anotherString around: aThing times: anInteger [

	^ String streamContents: [ :out |
			  anInteger timesRepeat: [ out nextPutAll: aString ].
			  out nextPutAll: aThing.
			  anInteger timesRepeat: [ out nextPutAll: anotherString ] ]
]

{ #category : 'testing' }
CwAttack >> endsSession [

	^ endsSession
]

{ #category : 'testing' }
CwAttack >> isAnsweredBy: aString [
	"Answer whether the last answer of the server is the expected one."

	^ (endsSession
		   ifTrue: [ '^\["abort",.*' , pattern ]
		   ifFalse: [ '^\["(resolve|reject)",.*' , pattern ]) asRegex search: aString
]

{ #category : 'accessing' }
CwAttack >> messages [

	^ messages
]

{ #category : 'accessing' }
CwAttack >> name [

	^ name
]

{ #category : 'initialization' }
CwAttack >> name: aString messages: aCollection pattern: aRegexString endsSession: aBoolean [

	name := aString.
	messages := aCollection.
	pattern := aRegexString.
	endsSession := aBoolean
]

{ #category : 'printing' }
CwAttack >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ': ';
		nextPutAll: name
]
