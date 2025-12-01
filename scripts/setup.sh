#!/bin/bash

# Setup script for ejabberd POC
# This script sets up the environment and creates test users

set -e

echo "========================================="
echo "  ejabberd Message Passing POC Setup"
echo "========================================="
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Error: Docker is not installed"
    echo "Please install Docker from https://www.docker.com/get-started"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Error: Docker Compose is not installed"
    echo "Please install Docker Compose"
    exit 1
fi

echo "✓ Docker is installed"
echo ""

# Start ejabberd
echo "Starting ejabberd server..."
docker-compose up -d

echo "Waiting for ejabberd to start (30 seconds)..."
sleep 30

# Check if ejabberd is running
if ! docker ps | grep -q ejabberd_poc; then
    echo "❌ Error: ejabberd failed to start"
    echo "Check logs with: docker-compose logs"
    exit 1
fi

echo "✓ ejabberd is running"
echo ""

# Register users
echo "Registering test users..."

# Register alice
docker-compose exec -T ejabberd ejabberdctl register alice localhost alice123 2>/dev/null || echo "Note: alice may already exist"

# Register bob
docker-compose exec -T ejabberd ejabberdctl register bob localhost bob123 2>/dev/null || echo "Note: bob may already exist"

# Register charlie (extra user for testing)
docker-compose exec -T ejabberd ejabberdctl register charlie localhost charlie123 2>/dev/null || echo "Note: charlie may already exist"

echo ""
echo "✓ Users registered"
echo ""

# List registered users
echo "Registered users:"
docker-compose exec -T ejabberd ejabberdctl registered_users localhost

echo ""
echo "========================================="
echo "  Setup Complete!"
echo "========================================="
echo ""
echo "Test users created:"
echo "  - alice@localhost (password: alice123)"
echo "  - bob@localhost (password: bob123)"
echo "  - charlie@localhost (password: charlie123)"
echo ""
echo "Server endpoints:"
echo "  - XMPP Client: localhost:5222"
echo "  - Admin UI: http://localhost:5280/admin/"
echo ""
echo "Next steps:"
echo "  1. For Erlang client:"
echo "     cd erlang && rebar3 compile && erl -pa _build/default/lib/*/ebin"
echo ""
echo "  2. For Python client:"
echo "     cd python && pip install -r requirements.txt"
echo "     python xmpp_client.py --help"
echo ""
echo "  3. To stop ejabberd:"
echo "     docker-compose down"
echo ""
