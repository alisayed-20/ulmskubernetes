#!/bin/bash
# =====================================================
# ULMS - Kubernetes Deployment Script
# =====================================================
set -e

echo "======================================================"
echo "  ULMS - Kubernetes Full Deployment"
echo "======================================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC}  $1"; }
log_success() { echo -e "${GREEN}[OK]${NC}    $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# 1. Namespaces
log_info "Creating namespaces..."
kubectl apply -f namespaces/namespaces.yaml
log_success "Namespaces created"

# 2. Install NGINX Ingress Controller
log_info "Installing NGINX Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.9.5/deploy/static/provider/cloud/deploy.yaml
log_success "NGINX Ingress Controller installed"

# 3. Data layer (order matters!)
log_info "Deploying PostgreSQL..."
kubectl apply -f data/postgres/
kubectl rollout status statefulset/postgres -n data --timeout=120s
log_success "PostgreSQL ready"

log_info "Deploying Redis..."
kubectl apply -f data/redis/
kubectl rollout status statefulset/redis -n data --timeout=120s
log_success "Redis ready"

log_info "Deploying Kafka..."
kubectl apply -f data/kafka/
kubectl rollout status statefulset/kafka -n data --timeout=180s
log_success "Kafka ready"

log_info "Deploying Qdrant..."
kubectl apply -f data/qdrant/
kubectl rollout status statefulset/qdrant -n data --timeout=120s
log_success "Qdrant ready"

log_info "Deploying MinIO..."
kubectl apply -f data/minio/
kubectl rollout status statefulset/minio -n data --timeout=180s
log_success "MinIO ready"

# 4. App layer
log_info "Deploying App services..."
for SVC in api-gateway auth-service users-service admins-service \
           courses-service lectures-service enrollments-service \
           exams-service payments-service chats-service audits-service frontend; do
  kubectl apply -f app/${SVC}/
  log_success "  ${SVC} applied"
done

# 5. AI layer
log_info "Deploying AI services..."
for SVC in ocr-service rag-service plagiarism-service proctoring-service; do
  kubectl apply -f ai/${SVC}/
  log_success "  ${SVC} applied"
done

# 6. Ingress
log_info "Applying Ingress rules..."
kubectl apply -f ingress/ingress.yaml
log_success "Ingress rules applied"

# 7. Monitoring
log_info "Deploying monitoring stack..."
kubectl apply -f monitoring/
log_success "Monitoring deployed"

# 8. Wait for all deployments
log_info "Waiting for app deployments to be ready..."
for SVC in api-gateway auth-service users-service admins-service \
           courses-service lectures-service enrollments-service \
           exams-service payments-service chats-service audits-service frontend; do
  kubectl rollout status deployment/${SVC} -n app --timeout=120s
  log_success "  ${SVC} ready"
done

log_info "Waiting for AI deployments to be ready..."
for SVC in ocr-service rag-service plagiarism-service proctoring-service; do
  kubectl rollout status deployment/${SVC} -n ai --timeout=180s
  log_success "  ${SVC} ready"
done

echo ""
echo "======================================================"
log_success "ULMS Kubernetes Deployment COMPLETE!"
echo "======================================================"
echo ""
echo "Run: kubectl get pods --all-namespaces"
echo "Run: kubectl get ingress -n app"
echo ""
log_success "Secrets are pre-configured with generated values"
