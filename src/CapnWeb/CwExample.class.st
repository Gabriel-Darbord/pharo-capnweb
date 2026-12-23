"
I am a small address book, to try Cap'n Web with.

	server := CwExample startOn: 8080.

Then open http://localhost:8080/page in a browser: the page there calls me. Or call me from Pharo:

	api := CapnWeb connect: 'ws://localhost:8080/api'.
	((api call: 'getUser' with: 1) / 'profile' / 'name') wait. ""'Ada'""
	api release.
	server stop

Only this machine can reach the server. My methods with a pragma are what a client can call. The methods with `<example>` on my class side show how to call them, each with a server of its own.
"
Class {
	#name : 'CwExample',
	#superclass : 'Object',
	#instVars : [
		'users'
	],
	#category : 'CapnWeb-Examples',
	#package : 'CapnWeb',
	#tag : 'Examples'
}

{ #category : 'examples' }
CwExample class >> callback [
	"The server calls a block of the client."

	<example>
	^ self withServer: [ :address |
			  Array streamContents: [ :out |
				  CapnWeb connect: 'ws://' , address do: [ :api | api call: 'countTo' with: 3 with: [ :number | out nextPut: number ] ] ] ]
]

{ #category : 'examples' }
CwExample class >> counter [
	"The counter stays on the server until it is released, here at the end of the block."

	<example>
	^ self withServer: [ :address |
			  CapnWeb connect: 'ws://' , address do: [ :api |
					  (api call: 'makeCounter') releaseAfter: [ :counter |
							  counter call: 'increment'.
							  counter call: 'increment' with: 5.
							  (counter / 'count') wait ] ] ]
]

{ #category : 'examples' }
CwExample class >> friend [
	"The second call needs a result of the first one. Both go out in one HTTP request."

	<example>
	^ self withServer: [ :address |
			  CapnWeb batch: 'http://' , address do: [ :api |
					  | ada friend |
					  ada := api call: 'getUser' with: 1.
					  friend := api call: 'getUser' with: ada / 'friends' / 0.
					  {
						  (ada / 'profile' / 'name').
						  (friend / 'profile' / 'name') } ] ]
]

{ #category : 'examples' }
CwExample class >> friendsOfAda [
	"One request, although the client does not know how many friends there are."

	<example>
	^ self withServer: [ :address |
			  CapnWeb
				  batch: 'http://' , address
				  do: [ :api | (api call: 'getUser' with: 1) / 'friends' map: [ :id | (api call: 'getUser' with: id) / 'profile' / 'name' ] ] ]
]

{ #category : 'accessing' }
CwExample class >> page [

	^ '<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Pharo calls</title>
<h1 id="name"></h1>
<p id="friends"></p>
<p id="count"></p>
<script type="module">
import { newHttpBatchRpcSession, newWebSocketRpcSession }
  from "https://cdn.jsdelivr.net/npm/capnweb@0.13.1/dist/index.js";

const show = (id, text) => document.getElementById(id).textContent = text;

// Each call needs a result of the one before, and still there is one HTTP request.
const batch = newHttpBatchRpcSession("/api");
const ada = batch.getUser(1);
const friends = ada.friends.map(id => batch.getUser(id).profile.name);
const [name, names] = await Promise.all([ada.profile.name, friends]);
show("name", name);
show("friends", `knows ${names.join(" and ")}`);

// Pharo calls a function of this page.
const api = newWebSocketRpcSession(`ws://${location.host}/api`);
await api.countTo(10, number => show("count", `Pharo counts: ${number}`));
</script>
</html>
'
]

{ #category : 'examples' }
CwExample class >> promises [
	"Do not wait: give a block for the result, and one for the error."

	<example>
	^ self withServer: [ :address |
			  | heard |
			  heard := SharedQueue new.
			  CapnWeb connect: 'ws://' , address do: [ :api |
					  (api call: 'getUser' with: 7)
						  onSuccessDo: [ :user | heard nextPut: user ];
						  onFailureDo: [ :error | heard nextPut: error messageText ].
					  heard next ] ]
]

{ #category : 'instance creation' }
CwExample class >> startOn: aPort [
	"Answer a server for this machine only, which offers an instance of me at /api, and a page that calls it at /page."

	| delegate |
	delegate := ZnDefaultServerDelegate new.
	delegate
		map: 'api' to: (CwServerDelegate main: self new);
		map: 'page' to: [ :request | ZnResponse ok: (ZnEntity html: self page) ].
	^ (ZnServer on: aPort)
		  bindingAddress: NetNameResolver loopBackAddress;
		  delegate: delegate;
		  start;
		  yourself
]

{ #category : 'examples' }
CwExample class >> stream [
	"The numbers go to the server one after the other, and are never in memory all at once."

	<example>
	^ self withServer: [ :address |
		  CapnWeb connect: 'ws://' , address do: [ :api | api call: 'sum' with: (CwReadableStream chunks: (1 to: 1000)) ] ]
]

{ #category : 'private' }
CwExample class >> withServer: aBlock [
	"Run aBlock with the address of a server that lives as long as the block."

	| server |
	server := self startOn: 0.
	[ server isListening ] whileFalse: [ 1 milliSecond wait ].
	^ [ aBlock value: '127.0.0.1:' , server serverSocket localPort asString , '/api' ] ensure: [ server stop ]
]

{ #category : 'exposed' }
CwExample >> countTo: anInteger with: aStub [
	"Call a function of the client, and wait each time until it is done."

	<capnwebCall: 'countTo'>
	1 to: (anInteger min: 100) do: [ :each | (aStub value: each) wait ].
	^ 'done'
]

{ #category : 'exposed' }
CwExample >> getUser: anInteger [

	<capnwebCall: 'getUser'>
	^ users detect: [ :each | (each at: 'id') = anInteger ] ifNone: [ CwError rangeError: 'There is no such user.' ]
]

{ #category : 'initialization' }
CwExample >> initialize [

	super initialize.
	users := {
		         (self
			          user: 1
			          named: 'Ada'
			          in: 'London'
			          friends: #( 2 3 )).
		         (self
			          user: 2
			          named: 'Alan'
			          in: 'Manchester'
			          friends: #( 1 )).
		         (self
			          user: 3
			          named: 'Grace'
			          in: 'New York'
			          friends: #( 1 2 )) }
]

{ #category : 'exposed' }
CwExample >> makeCounter [
	"Answer an object that stays here. The client gets a stub."

	<capnwebCall: 'makeCounter'>
	^ CwExampleCounter new
]

{ #category : 'exposed' }
CwExample >> sum: aCwReadableStream [
	"Add the numbers as they arrive."

	<capnwebCall: 'sum'>
	| sum |
	sum := 0.
	aCwReadableStream do: [ :each | sum := sum + each ].
	^ sum
]

{ #category : 'initialization' }
CwExample >> user: anInteger named: aName in: aCity friends: aCollection [
	"A dictionary goes to the other side as a plain object."

	^ {
		  ('id' -> anInteger).
		  ('profile' -> {
			   ('name' -> aName).
			   ('city' -> aCity) } asDictionary).
		  ('friends' -> aCollection) } asDictionary
]
