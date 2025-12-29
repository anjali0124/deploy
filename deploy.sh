#!/bin/bash

############################################
# DevOps Deployment Script
# Author: DevOps Team
# Usage: ./deploy.sh
############################################

set -e   # Exit immediately if a command fails
set -o pipefail

############################################
# VARIABLES (EDIT THESE)
############################################

APP_NAME="ecommerce"
ENVIRONMENT="production"
DOCKER_IMAGE="bot28b/ecommerce"
DOCKER_TAG="latest"
CONTAINER_NAME="ecommerce_app"
PORT=8080

# Server (if deploying remotely)
DEPLOY_USER="ubuntu"
DEPLOY_HOST="your-server-ip"
DEPLOY_PATH="/opt/ecommerce"

############################################
# COLORS
############################################

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

############################################
# FUNCTIONS
############################################

log() {
  echo -e "${GREEN}[INFO] $1${NC}"
}

error() {
  echo -e "${RED}[ERROR] $1${NC}"
  exit 1
}

############################################
# CHECK PREREQUISITES
############################################

log "Checking prerequisites..."

command -v docker >/dev/null 2>&1 || error "Docker is not installed"
command -v git >/dev/null 2>&1 || error "Git is not installed"

############################################
# PULL LATEST CODE
############################################

log "Pulling latest code from Git..."
git pull origin main

############################################
# BUILD APPLICATION
############################################

if [ -f "pom.xml" ]; then
  log "Maven project detected. Building..."
  mvn clean package -DskipTests
elif [ -f "package.json" ]; then
  log "Node.js project detected. Building..."
  npm install
  npm run build
else
  log "No build step required."
fi

############################################
# DOCKER BUILD
############################################

log "Building Docker image..."
docker build -t ${DOCKER_IMAGE}:${DOCKER_TAG} .

############################################
# DOCKER PUSH (OPTIONAL)
############################################

log "Pushing Docker image to registry..."
docker push ${DOCKER_IMAGE}:${DOCKER_TAG}

############################################
# STOP OLD CONTAINER
############################################

log "Stopping existing container if running..."
if docker ps -a | grep -q ${CONTAINER_NAME}; then
  docker stop ${CONTAINER_NAME}
  docker rm ${CONTAINER_NAME}
fi

############################################
# RUN NEW CONTAINER
############################################

log "Starting new container..."
docker run -d \
  --name ${CONTAINER_NAME} \
  -p ${PORT}:${PORT} \
  --restart always \
  ${DOCKER_IMAGE}:${DOCKER_TAG}

############################################
# HEALTH CHECK
############################################

sleep 5
if docker ps | grep -q ${CONTAINER_NAME}; then
  log "Deployment successful 🚀"
else
  error "Deployment failed"
fi
