"
I am the socket of a WebSocket. Zinc opens a connection with a plain socket, and `CwWebSocketTransport` makes it one of mine:

	CwSocket takeOver: stream socket

I have no slots of my own, because a socket could not become one of mine then.

One process reads from me, and another one writes at the same time. A plain socket is not made for that, and long messages in both directions can stop half way for good. I differ from it in how I send:

- A plain socket asks the system whether there is room, and sends only after it said yes. On macOS the system can go on to say no when all bytes have left long ago. I send without asking. If nothing went out, I try again after a signal, or after a few milliseconds.
- On Linux the virtual machine waits for one thing at a time. A send that finds no room makes it forget that somebody waits for data, and then the reader sleeps although the data is there. So before each new try I look for data, which makes the virtual machine wait for it again, and wake the reader if there is some.
"
Class {
	#name : 'CwSocket',
	#superclass : 'Socket',
	#category : 'CapnWeb-WebSocket',
	#package : 'CapnWeb',
	#tag : 'WebSocket'
}

{ #category : 'instance creation' }
CwSocket class >> takeOver: aSocket [
	"The streams that hold aSocket go on with it."

	self adoptInstance: aSocket
]

{ #category : 'initialization' }
CwSocket >> prepareFor: anInteger [
	"Zinc is made for one request and one answer, and a session is not like that.
	The system holds a small message back until the other side has confirmed the one before, which takes 40 milliseconds on Linux. `TCP_NODELAY` sends it at once.
	The server of Zinc gives a socket buffers of 4 KB, which makes a long message slow. I take anInteger bytes for each direction. The virtual machine reads a number of more than four digits wrongly, and takes as much as the system allows. So it gets the four bytes of the number."

	| size |
	size := (anInteger asByteArrayOfSize: 4) reversed asString.
	self
		setOption: 'TCP_NODELAY' value: 1;
		setOption: 'SO_SNDBUF' value: size;
		setOption: 'SO_RCVBUF' value: size
]

{ #category : 'sending' }
CwSocket >> sendSomeData: aStringOrByteArray startIndex: startIndex count: count for: aTimeoutInSeconds [
	"Answer how many bytes went out. It is at least one."

	| end sent |
	end := Time millisecondClockValue + (aTimeoutInSeconds * 1000).
	[
		self isConnected ifFalse: [ ConnectionClosed signal: 'Cannot send data' ].
		sent := self
			        primSocket: socketHandle
			        sendData: aStringOrByteArray
			        startIndex: startIndex
			        count: count.
		sent = 0 ] whileTrue: [
			Time millisecondClockValue > end ifTrue: [ ConnectionTimedOut signal: 'Cannot send data' ].
			writeSemaphore waitTimeoutMilliseconds: 5.
			self wakeReader ].
	^ sent
]

{ #category : 'waiting' }
CwSocket >> waitForSendDoneFor: aTimeoutInSeconds [
	"Who sends waits as long as it must."

	^ true
]

{ #category : 'waiting' }
CwSocket >> wakeReader [
	"A send that found no room took the place of the reader in the virtual machine. If there is no data, the question alone puts the reader back."

	self dataAvailable ifTrue: [ readSemaphore ifNotNil: [ :semaphoreOfReader | semaphoreOfReader signal ] ]
]
