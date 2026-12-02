#!/usr/bin/env bash

# Stop script on error
set -e

echo "=========================================="
echo " Starting Pixel River Bank Deployment"
echo "=========================================="

# 1. Validate prerequisites (Idempotent check)
echo "--> Checking prerequisites..."
if ! command -v docker &> /dev/null; then
    echo "ERROR: Docker is not installed. Exiting."
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "--> jq is missing. Installing jq..."
    sudo apt-get update -y && sudo apt-get install -y jq
else
    echo "--> jq is already installed."
fi

# 2. Cd into directory and validate compose file
# (Assuming script is run from the directory it lives in)
if [ ! -f "docker-compose.yaml" ] && [ ! -f "docker-compose.yml" ]; then
    echo "ERROR: docker-compose file not found in current directory!"
    exit 1
fi

# 3. Build and deploy
echo "--> Building and deploying containers..."
# --build forces a rebuild, -d runs in background
docker compose -f docker-compose.yml up -d --build

# 4. Health checks
echo "--> Performing health checks (waiting 10 seconds for boot)..."
sleep 10
if curl -s -o /dev/null -w "%{http_code}" http://localhost:5000 | grep -q "200\|302"; then
    echo "✔ Backend is up."
else
    echo "X Backend failed to respond."
fi

if curl -s -o /dev/null -w "%{http_code}" http://localhost:3000 | grep -q "200"; then
    echo "✔ Transactions is up."
else
    echo "X Transactions failed to respond."
fi

echo "--> Listing built images:"
docker images | grep -E "backend|transactions|studentportfolio|nginx"

# 5. Show docker ps and collect Nginx ID
echo "--> Running containers:"
docker ps

NGINX_ID=$(docker ps --filter "name=nginx" --format "{{.ID}}")
echo "--> Captured Nginx Container ID: $NGINX_ID"

# 6. Inspect Nginx and save to file
echo "--> Inspecting nginx:alpine image..."
docker inspect nginx:alpine > nginx-logs.txt

# 7. Extract values using jq
echo "=========================================="
echo " Extracting Data from nginx-logs.txt"
echo "=========================================="
echo "RepoTags: $(jq -r '.[0].RepoTags' nginx-logs.txt)"
echo "Created: $(jq -r '.[0].Created' nginx-logs.txt)"
echo "Os: $(jq -r '.[0].Os' nginx-logs.txt)"
echo "ExposedPorts: $(jq -c '.[0].Config.ExposedPorts' nginx-logs.txt)"
echo "Config Highlights:"
jq -r '.[0].Config | {Hostname, Image, Env}' nginx-logs.txt

echo "=========================================="
echo " Deployment Complete! Access at http://localhost"
echo "=========================================="