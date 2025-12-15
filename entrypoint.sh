#!/bin/sh
set -e

# Start Docker daemon in background
dockerd-entrypoint.sh &

# Wait for Docker daemon to become ready
echo "Waiting for Docker daemon..."
while ! docker info >/dev/null 2>&1; do
    sleep 1
done
echo "Docker is up!"

# Run your script
./initiate.sh

# Keep container alive (optional)
tail -f /dev/null
