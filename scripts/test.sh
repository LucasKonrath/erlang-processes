#!/bin/bash

# Quick test script to verify the POC is working

set -e

echo "========================================="
echo "  Testing ejabberd Message Passing"
echo "========================================="
echo ""

# Check if ejabberd is running
if ! docker ps | grep -q ejabberd_poc; then
    echo "❌ Error: ejabberd is not running"
    echo "Run ./scripts/setup.sh first"
    exit 1
fi

echo "✓ ejabberd is running"
echo ""

# Test with Python (if available)
if command -v python3 &> /dev/null; then
    echo "Testing with Python client..."
    echo ""
    
    cd python
    
    # Check if dependencies are installed
    if ! python3 -c "import slixmpp" 2>/dev/null; then
        echo "Installing Python dependencies..."
        pip install -r requirements.txt
    fi
    
    echo "Sending test message from Alice to Bob..."
    python3 xmpp_client.py -j alice@localhost -p alice123 -t bob@localhost -m "Test message from setup script" &
    
    sleep 3
    
    echo "✓ Python client test complete"
    echo ""
    
    cd ..
else
    echo "Python3 not found, skipping Python test"
fi

echo ""
echo "========================================="
echo "  Manual Test Instructions"
echo "========================================="
echo ""
echo "Terminal 1 - Start Bob (receiver):"
echo "  cd python"
echo "  python3 xmpp_client.py -j bob@localhost -p bob123 --listen"
echo ""
echo "Terminal 2 - Send from Alice:"
echo "  cd python"
echo "  python3 xmpp_client.py -j alice@localhost -p alice123 -t bob@localhost -m 'Hello!'"
echo ""
echo "Or use interactive mode:"
echo "  python3 xmpp_client.py -j alice@localhost -p alice123 --interactive"
echo ""
