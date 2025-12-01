# Quick Start Guide - ejabberd Message Passing POC

This guide will get you up and running in 5 minutes!

## Prerequisites

- Docker & Docker Compose installed
- Python 3.8+ (for Python examples)
- Erlang/OTP 23+ (for Erlang examples - optional)

## Step 1: Start the Server

```bash
# Run the setup script
./scripts/setup.sh
```

This will:
- Start ejabberd in Docker
- Create test users (alice, bob, charlie)
- Verify the setup

## Step 2: Try the Python Client

### Option A: Send a Single Message

Terminal 1 (Receiver - Bob):
```bash
cd python
pip install -r requirements.txt
python xmpp_client.py -j bob@localhost -p bob123 --listen
```

Terminal 2 (Sender - Alice):
```bash
cd python
python xmpp_client.py -j alice@localhost -p alice123 -t bob@localhost -m "Hello Bob!"
```

You should see Bob receive the message in Terminal 1!

### Option B: Interactive Chat

Terminal 1 (Alice):
```bash
cd python
python xmpp_client.py -j alice@localhost -p alice123 --interactive
```

Terminal 2 (Bob):
```bash
cd python
python xmpp_client.py -j bob@localhost -p bob123 --interactive
```

Then use commands like:
```
/send bob@localhost Hello from Alice!
/send alice@localhost Hi Alice, it's Bob!
```

## Step 3: Try the Python Demo

```bash
cd python
python demo.py
```

Select option 3 for a bidirectional chat demo that shows two clients exchanging messages automatically.

## Step 4: Try the Erlang Client (Optional)

If you have Erlang installed:

```bash
cd erlang
rebar3 compile
erl -pa _build/default/lib/*/ebin
```

In the Erlang shell:
```erlang
%% Start Alice's client
1> xmpp_client:start("alice@localhost", "alice123").

%% Send a message to Bob
2> xmpp_client:send_message("bob@localhost", "Hello from Erlang!").

%% Run the demo
3> demo:run().
```

## Architecture Overview

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   Alice      │         │   ejabberd   │         │     Bob      │
│  (Client)    │◄───────►│   (Server)   │◄───────►│  (Client)    │
│              │  XMPP   │              │  XMPP   │              │
│ Erlang/Python│         │   Erlang     │         │ Erlang/Python│
└──────────────┘         └──────────────┘         └──────────────┘
```

## What's Happening Under the Hood?

1. **Server (ejabberd)**:
   - Listens on port 5222 for XMPP client connections
   - Manages user authentication and sessions
   - Routes messages between connected clients
   - Stores offline messages when recipients are offline

2. **Clients**:
   - Connect to ejabberd using XMPP protocol
   - Authenticate using SASL PLAIN mechanism
   - Send presence information (online/offline status)
   - Send/receive messages in real-time

3. **Message Flow**:
   - Alice sends message to bob@localhost
   - ejabberd receives the message
   - ejabberd checks if Bob is online
   - If online: delivers immediately to Bob's client
   - If offline: stores for later delivery

## Testing Tips

### View ejabberd Logs
```bash
docker-compose logs -f ejabberd
```

### Check Registered Users
```bash
docker-compose exec ejabberd ejabberdctl registered_users localhost
```

### Register a New User
```bash
docker-compose exec ejabberd ejabberdctl register username localhost password
```

### Access Web Admin Interface
Open http://localhost:5280/admin/ in your browser
- Login with admin credentials if configured

## Troubleshooting

### Port Already in Use
```bash
# Check what's using port 5222
lsof -i :5222

# Stop ejabberd
docker-compose down
```

### Connection Refused
```bash
# Verify ejabberd is running
docker ps | grep ejabberd

# Restart if needed
docker-compose restart
```

### Messages Not Delivered
- Ensure both clients are connected
- Check that JIDs are correct (username@localhost)
- Verify users are registered: `docker-compose exec ejabberd ejabberdctl registered_users localhost`

## Cleanup

When you're done:
```bash
./scripts/cleanup.sh
```

Or manually:
```bash
docker-compose down -v
```

## Next Steps

1. **Explore Features**: Try presence subscriptions, roster management
2. **Scale**: Run multiple ejabberd nodes in a cluster
3. **Secure**: Add TLS/SSL encryption
4. **Extend**: Add custom modules or use advanced XMPP features (MUC, PubSub)
5. **Production**: Configure for production deployment with proper authentication

## Resources

- Full README: [README.md](README.md)
- ejabberd Docs: https://docs.ejabberd.im/
- XMPP Protocol: https://xmpp.org/

Enjoy exploring message passing with ejabberd! 🚀
