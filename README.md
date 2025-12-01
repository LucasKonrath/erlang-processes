# ejabberd Message Passing POC

This proof-of-concept demonstrates message passing using ejabberd, a popular XMPP (Extensible Messaging and Presence Protocol) server written in Erlang.

## What is ejabberd?

ejabberd is a robust, scalable, and extensible XMPP server that:
- Handles real-time message passing
- Supports clustering for distributed deployments
- Provides built-in support for presence, pubsub, and more
- Written in Erlang/OTP for high concurrency

## Project Structure

```
.
├── README.md                   # This file
├── docker-compose.yml          # Docker setup for ejabberd
├── ejabberd.yml                # ejabberd configuration
├── erlang/                     # Erlang client examples
│   ├── xmpp_client.erl        # Erlang XMPP client
│   └── rebar.config           # Erlang dependencies
├── python/                     # Python client examples
│   ├── xmpp_client.py         # Python XMPP client
│   └── requirements.txt       # Python dependencies
└── scripts/                    # Helper scripts
    └── setup.sh               # Setup script
```

## Prerequisites

- Docker and Docker Compose
- Erlang/OTP (23 or higher)
- Python 3.8+ (for Python examples)

## Quick Start

### 1. Start ejabberd server

```bash
docker-compose up -d
```

This will start an ejabberd server on localhost with:
- XMPP client connections on port 5222
- Admin interface on port 5280
- Pre-configured test users

### 2. Create test users

The docker setup automatically creates two test users:
- `alice@localhost` (password: `alice123`)
- `bob@localhost` (password: `bob123`)

### 3. Run the examples

#### Erlang Client

```bash
cd erlang
rebar3 compile
erl -pa _build/default/lib/*/ebin
```

Then in the Erlang shell:
```erlang
1> xmpp_client:start().
2> xmpp_client:send_message("bob@localhost", "Hello from Erlang!").
```

#### Python Client

```bash
cd python
pip install -r requirements.txt
python xmpp_client.py
```

## Features Demonstrated

1. **Message Passing**: Send and receive messages between clients
2. **Presence**: Track online/offline status
3. **Multiple Clients**: Connect multiple clients simultaneously
4. **Cross-Language**: Erlang and Python clients interacting

## Architecture

```
┌─────────────┐         ┌──────────────┐         ┌─────────────┐
│   Client A  │◄───────►│   ejabberd   │◄───────►│  Client B   │
│  (Erlang)   │  XMPP   │    Server    │  XMPP   │  (Python)   │
└─────────────┘         └──────────────┘         └─────────────┘
```

## How It Works

1. **Server Setup**: ejabberd runs as an XMPP server, managing connections and routing messages
2. **Client Connection**: Clients connect using XMPP protocol (TCP on port 5222)
3. **Authentication**: Clients authenticate using SASL (Simple Authentication and Security Layer)
4. **Message Routing**: Server routes messages between authenticated clients
5. **Presence**: Server tracks and broadcasts presence information

## Troubleshooting

### Can't connect to ejabberd
- Ensure Docker container is running: `docker-compose ps`
- Check logs: `docker-compose logs ejabberd`

### Authentication fails
- Verify user exists: `docker-compose exec ejabberd ejabberdctl registered_users localhost`
- Reset password: `docker-compose exec ejabberd ejabberdctl change_password alice localhost newpass`

## Resources

- [ejabberd Documentation](https://docs.ejabberd.im/)
- [XMPP Protocol](https://xmpp.org/)
- [escalus (Erlang XMPP client)](https://github.com/esl/escalus)
- [slixmpp (Python XMPP)](https://slixmpp.readthedocs.io/)

## License

MIT
