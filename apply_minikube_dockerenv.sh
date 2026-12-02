#!/usr/bin/env bash
set -e

echo "==> Pointing shell at Minikube's Docker daemon"
eval $(minikube -p minikube docker-env)

echo "==> Building images inside Minikube (Disabling BuildKit for WSL compatibility)"
# DOCKER_BUILDKIT=0 forces the classic builder, fixing the 404 moby/buildkit error
DOCKER_BUILDKIT=0 docker build -t backend:latest ./backend
DOCKER_BUILDKIT=0 docker build -t transactions:latest ./transactions
DOCKER_BUILDKIT=0 docker build -t studentportfolio:latest ./studentportfolio

echo "==> Verifying images inside the node"
docker images | grep -E "backend|transactions|studentportfolio"

echo "==> Applying manifests"
kubectl apply -f k8s/

echo "==> Restarting deployments to pick up local images"
kubectl rollout restart deployment/backend
kubectl rollout restart deployment/transactions
kubectl rollout restart deployment/studentportfolio
kubectl rollout restart deployment/nginx

echo "==> Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=mongo --timeout=90s
kubectl wait --for=condition=ready pod -l app=backend --timeout=90s
kubectl wait --for=condition=ready pod -l app=transactions --timeout=90s
kubectl wait --for=condition=ready pod -l app=studentportfolio --timeout=90s
kubectl wait --for=condition=ready pod -l app=nginx --timeout=90s

echo "==> All pods are ready!"
kubectl get pods