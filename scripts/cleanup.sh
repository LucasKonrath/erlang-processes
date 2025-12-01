#!/bin/bash

# Cleanup script - stops and removes ejabberd containers and volumes

echo "Stopping ejabberd POC..."
docker-compose down -v

echo "✓ ejabberd stopped and cleaned up"
echo ""
echo "To restart, run: ./scripts/setup.sh"
