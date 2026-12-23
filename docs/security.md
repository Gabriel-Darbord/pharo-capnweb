# Security

A peer is any program that can open a connection, so the library trusts nothing that it sends.

## What a peer can reach

**Only what a pragma exposes**, in the class of an object that you gave away. `CwInterface` collects these methods in tables before the first call. A name from the network is looked up there, as a string. It is never made into a selector, and there is no `perform:` with it.

So a peer cannot reach:

- a method without a pragma, also one that is inherited from `Object`, such as `class`, `perform:` or `instVarNamed:`;
- a variable of an object, a class, or a global;
- the compiler: no text that arrives is evaluated.

A method that overrides an exposed one without a pragma hides it.

The properties of a path are read only in dictionaries, in arrays by index, and in exposed objects by their exposed properties. All other names are `undefined`, and a call on them is an error.

**An object is a permission.** Who gets a stub can use it, and pass it on. So give away an object that can do only what this peer may do. Check once, where the object is made, such as in `CwServerDelegate mainFrom:`.

The numbers of a session mean nothing in another one. A peer cannot name an object of somebody else by guessing.

## Errors

A Pharo error that is not a `CwError` is "Internal error" for the peer. Its class, its message and its stack stay here. A `CwError` goes out with its message and properties, and without a stack. [Errors](objects.md#errors) says how to change this.

The message for a value that cannot be sent names its class, and nothing of its content.

## Limits

`CwLimits` says how much a peer may ask for:

```smalltalk
(CwServerDelegate main: Calculator new)
	options: (CwOptions new
		limits: (CwLimits new maxMessageSize: 1024 * 1024; callTimeout: 10 seconds; yourself);
		yourself)
```

| Limit | What it limits |
| --- | --- |
| `maxMessageSize` | the length of one message, in UTF-16 units |
| `maxDepth` | how deep the values of a message are nested |
| `maxBigIntDigits` | the characters of a bigint |
| `maxReferences` | the calls and objects that a peer holds here, its objects that this side holds, and the calls of this side that wait for a result: each of the three |
| `maxWaitingCalls` | the calls that came and are not finished |
| `maxSteps` | the work that one message causes in the library itself: each value that is read, and each copy in a `map` |
| `maxWaitingBytes` | the memory that a peer makes this side keep, and the memory for the values of one message |
| `callTimeout` | the time of one call, with the time in which it waits, also for its arguments |
| `batchTimeout` | the time of one HTTP request, with all its calls, and then once more for the calls whose result nobody asked for |
| `maxSilence` | the time after which a silent WebSocket is asked whether somebody is there, and the time to read the last messages |

The first three are those of the JavaScript library, with the same defaults and the same messages. The others are of this library. `CwLimits new` has the defaults.

A message that is damaged or goes beyond a limit ends its session, and only that one. The peer gets an `abort` message with the reason. This includes numbers that do not exist, and wrong counts in `release`, which the JavaScript library partly ignores.

`maxWaitingBytes` also counts what a method answered, until the peer gives the result back. So a result that is larger ends the session: answer a [stream](streams.md) instead of a large blob, or raise the limit. The memory is an estimate, from the length of the strings and the number of the values, the keys and the containers.

A short text can need much memory: an empty dictionary takes two characters in a message, and more than a hundred times as much in the image. So both limits count while the text is read, and stop at the first value that is too much. With the defaults, a message with more than about a million values is refused, and so is a much smaller number of dictionaries. A program that sends such a message on purpose can send it in parts, or raise the limits.

The text of a message is read outside of the part of the library in which the sessions wait for each other. If the text is long, this happens at a low priority. So the other sessions become slower while a long message comes in, but they do not stop.

When a session with a WebSocket is over, the peer has `maxSilence` to read what still waits for it. Then the connection is cut.

Only one limit is not for the peer alone. If this side makes more calls than `maxReferences` before their results are there, the next call fails, and the session goes on. A method that calls an object of the peer in a loop is an example.

`callTimeout` ends a call, but a method that catches every exception, or that calls a slow primitive, can take longer.

The limits are for one session. The number of sessions is limited by the server of Zinc, see [sessions](sessions.md#the-server).

## Keys with the same hash

The hash of a string in Pharo is no secret, and is easy to compute backwards. So a peer can send thousands of keys that all want the same place in a dictionary, and then each access compares its key with all the others. The same is true for numbers. So the library keeps the names in an object, and the numbers of the protocol, in tables with a hash of their own. It uses a number that is chosen at random when the image starts.

An object of the peer stays such a table (`CwRecord`) in your methods, also after `copy`, `collect:` and `select:`. A `Dictionary` or a `Set` that you fill yourself is one of Pharo. If a peer that you do not trust chooses its keys, limit how many you put into it, or use a `CwRecord`.

## Pages of other sites

A browser lets any page of the web send requests to any address that the browser can reach, also to `localhost`. So `CwServerDelegate` compares the `Origin` that the browser sends with the address of the request, and refuses other sites with status 403. `allowOrigin: 'https://example.org'` adds a site, and `allowAnyOrigin` turns the check off. A program that is no browser sends no `Origin`, and is not refused: this check protects the user of a browser. It is no login.

A cookie is sent by the browser with every request, also with one that the user did not want. The check of the `Origin` is what makes a login by cookie safe here.

The messages are not encrypted. Put a proxy with HTTPS in front of a server that others can reach, and use `wss:` addresses then.
