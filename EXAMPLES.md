# Example Usage Scenarios

This document provides practical examples of using the ejabberd POC for various message passing scenarios.

## Scenario 1: Simple One-Way Message

**Use Case**: Alice needs to send a notification to Bob

### Python Implementation

```bash
# Send message
python python/xmpp_client.py -j alice@localhost -p alice123 \
  -t bob@localhost -m "Meeting at 3pm today"
```

### Erlang Implementation

```erlang
%% In Erlang shell
1> xmpp_client:start("alice@localhost", "alice123").
2> xmpp_client:send_message("bob@localhost", "Meeting at 3pm today").
```

## Scenario 2: Request-Response Pattern

**Use Case**: Alice asks Bob a question and waits for a response

### Python Implementation

Terminal 1 (Alice - waits for response):
```bash
python python/xmpp_client.py -j alice@localhost -p alice123 --interactive
# Type: /send bob@localhost What's the server status?
```

Terminal 2 (Bob - responds):
```bash
python python/xmpp_client.py -j bob@localhost -p bob123 --interactive
# Type: /send alice@localhost Server is running normally
```

## Scenario 3: Broadcast to Multiple Recipients

**Use Case**: Alice needs to notify multiple team members

### Python Implementation

```python
#!/usr/bin/env python3
import asyncio
from python.xmpp_client import XMPPClient

async def broadcast():
    recipients = ['bob@localhost', 'charlie@localhost']
    message = "Team meeting in 10 minutes!"
    
    alice = XMPPClient('alice@localhost', 'alice123')
    alice.connect(('localhost', 5222))
    await asyncio.sleep(2)
    
    for recipient in recipients:
        alice.send_message(mto=recipient, mbody=message, mtype='chat')
        print(f"Sent to {recipient}")
        await asyncio.sleep(0.5)
    
    await asyncio.sleep(2)
    alice.disconnect()

asyncio.run(broadcast())
```

### Erlang Implementation

```erlang
%% Broadcast module
-module(broadcast).
-export([send_to_all/2]).

send_to_all(Recipients, Message) ->
    xmpp_client:start(),
    lists:foreach(fun(Recipient) ->
        xmpp_client:send_message(Recipient, Message),
        timer:sleep(100)
    end, Recipients).

%% Usage:
%% broadcast:send_to_all(["bob@localhost", "charlie@localhost"], "Hello everyone!").
```

## Scenario 4: Presence Monitoring

**Use Case**: Monitor when team members come online/offline

### Python Implementation

```python
#!/usr/bin/env python3
from slixmpp import ClientXMPP

class PresenceMonitor(ClientXMPP):
    def __init__(self, jid, password):
        super().__init__(jid, password)
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("presence_available", self.presence_available)
        self.add_event_handler("presence_unavailable", self.presence_unavailable)
        
        self.ssl_version = None
        self.use_tls = False

    async def start(self, event):
        self.send_presence()
        await self.get_roster()
        
        # Subscribe to presence updates
        self.send_presence_subscription(pto='bob@localhost')
        self.send_presence_subscription(pto='charlie@localhost')

    def presence_available(self, presence):
        print(f"✓ {presence['from'].bare} is now ONLINE")

    def presence_unavailable(self, presence):
        print(f"✗ {presence['from'].bare} is now OFFLINE")

# Usage
import asyncio
monitor = PresenceMonitor('alice@localhost', 'alice123')
monitor.connect(('localhost', 5222))
asyncio.run(monitor.disconnected)
```

## Scenario 5: Message Queue Pattern

**Use Case**: Bob processes incoming messages as a work queue

### Python Implementation

```python
#!/usr/bin/env python3
import asyncio
from python.xmpp_client import ClientXMPP

class WorkerBot(ClientXMPP):
    def __init__(self, jid, password):
        super().__init__(jid, password)
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("message", self.process_message)
        
        self.ssl_version = None
        self.use_tls = False
        self.task_queue = []

    async def start(self, event):
        self.send_presence()
        await self.get_roster()
        print("Worker bot ready for tasks...")

    def process_message(self, msg):
        if msg['type'] in ('chat', 'normal'):
            task = msg['body']
            sender = msg['from'].bare
            
            print(f"Received task from {sender}: {task}")
            
            # Process task (simulate work)
            result = self.execute_task(task)
            
            # Send result back
            self.send_message(mto=sender, 
                            mbody=f"Task completed: {result}",
                            mtype='chat')

    def execute_task(self, task):
        # Simulate task processing
        import time
        time.sleep(1)
        return f"Processed '{task}'"

# Usage
bot = WorkerBot('bob@localhost', 'bob123')
bot.connect(('localhost', 5222))
asyncio.run(bot.disconnected)
```

## Scenario 6: Multi-Language Communication

**Use Case**: Erlang service communicating with Python service

### Erlang Service (Server)

```erlang
%% service_server.erl
-module(service_server).
-export([start/0, handle_requests/0]).

start() ->
    xmpp_client:start("bob@localhost", "bob123"),
    spawn(fun handle_requests/0).

handle_requests() ->
    case xmpp_client:listen(infinity) of
        {ok, From, "get_status"} ->
            Response = get_system_status(),
            xmpp_client:send_message(From, Response),
            handle_requests();
        {ok, From, "get_time"} ->
            Response = get_current_time(),
            xmpp_client:send_message(From, Response),
            handle_requests();
        {ok, From, Body} ->
            xmpp_client:send_message(From, "Unknown command: " ++ Body),
            handle_requests()
    end.

get_system_status() ->
    "System OK - All processes running".

get_current_time() ->
    {{Y,M,D},{H,Min,S}} = calendar:local_time(),
    io_lib:format("~4..0B-~2..0B-~2..0B ~2..0B:~2..0B:~2..0B", 
                  [Y,M,D,H,Min,S]).
```

### Python Client

```bash
# Query the Erlang service
python python/xmpp_client.py -j alice@localhost -p alice123 \
  -t bob@localhost -m "get_status"
```

## Scenario 7: Persistent Connection with Auto-Reconnect

**Use Case**: Long-running service that maintains connection

### Python Implementation

```python
#!/usr/bin/env python3
import asyncio
from python.xmpp_client import ClientXMPP

class PersistentClient(ClientXMPP):
    def __init__(self, jid, password):
        super().__init__(jid, password)
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("disconnected", self.reconnect)
        self.add_event_handler("message", self.message)
        
        self.ssl_version = None
        self.use_tls = False

    async def start(self, event):
        self.send_presence()
        await self.get_roster()
        print(f"Connected as {self.boundjid}")

    async def reconnect(self, event):
        print("Connection lost. Reconnecting in 5 seconds...")
        await asyncio.sleep(5)
        self.connect(('localhost', 5222))

    def message(self, msg):
        if msg['type'] in ('chat', 'normal'):
            print(f"[{msg['from'].bare}] {msg['body']}")

# Usage
client = PersistentClient('bob@localhost', 'bob123')
client.connect(('localhost', 5222))
asyncio.run(client.disconnected)
```

## Scenario 8: Message Filtering and Routing

**Use Case**: Bot that routes messages based on content

```python
#!/usr/bin/env python3
from python.xmpp_client import ClientXMPP

class RoutingBot(ClientXMPP):
    def __init__(self, jid, password):
        super().__init__(jid, password)
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("message", self.route_message)
        
        self.ssl_version = None
        self.use_tls = False
        
        # Routing rules
        self.routes = {
            'urgent': 'alice@localhost',
            'support': 'bob@localhost',
            'billing': 'charlie@localhost'
        }

    async def start(self, event):
        self.send_presence()
        await self.get_roster()

    def route_message(self, msg):
        if msg['type'] in ('chat', 'normal'):
            body = msg['body'].lower()
            sender = msg['from'].bare
            
            # Determine route based on keywords
            for keyword, recipient in self.routes.items():
                if keyword in body:
                    self.send_message(mto=recipient,
                                    mbody=f"Forwarded from {sender}: {msg['body']}",
                                    mtype='chat')
                    
                    # Acknowledge to sender
                    self.send_message(mto=sender,
                                    mbody=f"Message routed to {keyword} department",
                                    mtype='chat')
                    return
            
            # Default route
            self.send_message(mto=sender,
                            mbody="No matching department found",
                            mtype='chat')
```

## Performance Tips

1. **Connection Pooling**: Reuse connections instead of creating new ones for each message
2. **Batch Messages**: Send multiple messages in quick succession rather than reconnecting
3. **Async Operations**: Use async/await for better concurrency
4. **Error Handling**: Always handle disconnections and timeouts gracefully

## Security Considerations

For production use:
- Enable TLS/SSL encryption
- Use stronger authentication mechanisms (SCRAM instead of PLAIN)
- Implement rate limiting
- Validate and sanitize all message content
- Use proper access controls and ACLs

## Monitoring and Debugging

```bash
# View real-time logs
docker-compose logs -f ejabberd

# Monitor connections
docker-compose exec ejabberd ejabberdctl connected_users_info

# Check message statistics
docker-compose exec ejabberd ejabberdctl stats messages
```

---

For more examples and detailed API documentation, see the [README.md](README.md).
