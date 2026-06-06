# ULMS - Kubernetes Infrastructure

## Project Structure

```
k8s/
├── namespaces/          # Kubernetes namespaces
├── ingress/             # NGINX Ingress rules
├── app/                 # Application microservices
│   ├── frontend/
│   ├── api-gateway/
│   ├── auth-service/
│   ├── users-service/
│   ├── admins-service/
│   ├── courses-service/
│   ├── lectures-service/
│   ├── enrollments-service/
│   ├── exams-service/
│   ├── payments-service/
│   ├── chats-service/
│   └── audits-service/
├── ai/                  # AI microservices
│   ├── ocr-service/
│   ├── rag-service/
│   ├── plagiarism-service/
│   └── proctoring-service/
├── data/                # Stateful data services
│   ├── postgres/
│   ├── redis/
│   ├── kafka/
│   ├── qdrant/
│   └── minio/
├── monitoring/          # Observability stack
│   ├── prometheus.yaml
│   ├── grafana.yaml
│   ├── loki.yaml
│   └── tempo.yaml
├── kustomization.yaml   # Kustomize root
└── deploy.sh            # Full deployment script
```

## Each Service Contains
- `deployment.yaml`    — Pods, resources, health probes, anti-affinity
- `service.yaml`       — ClusterIP service
- `hpa.yaml`           — HorizontalPodAutoscaler (CPU + Memory)
- `configmap.yaml`     — Environment configuration
- `secret.yaml`        — Sensitive credentials (update before deploy!)
- `networkpolicy.yaml` — Network isolation rules

## Namespaces
| Namespace    | Purpose                          |
|--------------|----------------------------------|
| `app`        | All application microservices    |
| `ai`         | AI/ML microservices              |
| `data`       | Databases & message brokers      |
| `monitoring` | Prometheus, Grafana, Loki, Tempo |
| `ingress-ns` | NGINX Ingress Controller         |

## Auto Scaling (HPA)
| Service            | Min | Max |
|--------------------|-----|-----|
| frontend           | 2   | 10  |
| api-gateway        | 2   | 15  |
| auth-service       | 2   | 20  |
| users-service      | 2   | 20  |
| courses-service    | 2   | 20  |
| lectures-service   | 2   | 20  |
| exams-service      | 2   | 20  |
| payments-service   | 2   | 15  |
| chats-service      | 2   | 20  |
| ocr-service        | 1   | 10  |
| rag-service        | 1   | 10  |
| plagiarism-service | 1   | 8   |
| proctoring-service | 1   | 8   |

CPU target: **70%** | Memory target: **80%**

## Service Discovery (Internal DNS)
```
auth-service.app.svc.cluster.local
users-service.app.svc.cluster.local
courses-service.app.svc.cluster.local
payments-service.app.svc.cluster.local
postgres.data.svc.cluster.local:5432
redis.data.svc.cluster.local:6379
kafka.data.svc.cluster.local:9092
qdrant.data.svc.cluster.local:6333
minio.data.svc.cluster.local:9000
```

## Kafka Topics
```
course.created / course.updated
student.enrolled / student.unenrolled
exam.created / exam.submitted / exam.graded
payment.completed / payment.failed
lecture.uploaded / lecture.processed
chat.message
audit.event
ocr.request / ocr.result
plagiarism.check / plagiarism.result
proctoring.alert
notification.send
```

## Deployment Steps

### Prerequisites
```bash
kubectl version
helm version
```

### Step 1: Update Secrets
Search for all `CHANGE_ME_*` values in secret files and replace with real credentials:
```bash
grep -r "CHANGE_ME" k8s/
```

### Step 2: Update Frontend Image
In `app/frontend/deployment.yaml`, replace:
```yaml
image: frontend-app:latest
```
with your actual image.

### Step 3: Update All Service Images
In each `deployment.yaml`, replace:
```yaml
image: myrepo/<service-name>:latest
```
with your actual Docker registry images.

### Step 4: Deploy
```bash
chmod +x deploy.sh
./deploy.sh
```

### Step 5: Verify
```bash
kubectl get pods --all-namespaces
kubectl get hpa --all-namespaces
kubectl get ingress -n app
```

## Monitoring Access
- Grafana: `kubectl port-forward svc/grafana -n monitoring 3000:3000`
- Prometheus: `kubectl port-forward svc/prometheus -n monitoring 9090:9090`

## Production (AWS EKS)
- Use **EKS** for managed Kubernetes
- Use **RDS PostgreSQL** instead of StatefulSet postgres
- Use **ElastiCache Redis** instead of StatefulSet redis
- Use **MSK Kafka** instead of StatefulSet kafka
- Use **S3** instead of MinIO
- Use **ALB** Ingress Controller instead of NGINX
- Use **ACM** for TLS certificates
- Use **Route53** for DNS
- Use **WAF** for web application firewall
