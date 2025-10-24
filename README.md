# AWS Microservices Platform - Terraform Project

## Overview

This Terraform project deploys a complete, production-ready microservices platform on AWS with the following components:

### Infrastructure Components
- **Route53**: DNS management and health checking
- **CloudFront CDN**: Global content delivery with dynamic traffic routing
- **AWS WAF**: Web Application Firewall for security
- **AWS Shield**: DDoS protection
- **VPC**: Multi-AZ networking with public/private subnets
- **EKS**: Kubernetes cluster for container orchestration
- **RDS PostgreSQL**: Relational database (Multi-AZ)
- **DocumentDB**: MongoDB-compatible database
- **MSK (Kafka)**: Managed streaming for Apache Kafka
- **S3**: Object storage for assets and backups
- **Application Load Balancer**: Layer 7 load balancing

### Kubernetes Components
- **Istio Service Mesh**: Control plane with Envoy sidecar proxies
- **NGINX Ingress Controller**: External traffic routing
- **API Gateway**: Kong for API management
- **CNI**: Calico for network policy enforcement

### Microservices (gRPC-based)
- Payment Service
- User Service
- Credit Service
- Merchant Service
- API Gateway Service

### Observability Stack
- **Prometheus**: Metrics collection
- **Grafana**: Visualization and dashboards
- **EFK Stack**: Elasticsearch, Fluentd, Kibana for logging
- **Jaeger**: Distributed tracing
- **Kubecost**: Cost monitoring and optimization

### Security & Policy
- **HashiCorp Vault**: Secrets management
- **OPA (Open Policy Agent)**: Policy as code
- **Kyverno**: Kubernetes-native policy engine
- **AWS Secrets Manager**: Integration with Vault

## Prerequisites

- AWS Account with appropriate permissions
- AWS CLI configured
- Terraform >= 1.5.0
- kubectl >= 1.28
- helm >= 3.12
- Domain name for Route53 (update in variables.tf)

## Architecture

```
Internet
   │
   ├─► Route53 (DNS)
   │
   ├─► CloudFront CDN (Global Edge Locations)
   │       │
   │       └─► AWS WAF + Shield (DDoS Protection)
   │
   └─► Application Load Balancer
           │
           ├─► NGINX Ingress Controller
           │       │
           │       └─► Istio Gateway
           │               │
           │               ├─► User Service (gRPC)
           │               ├─► Payment Service (gRPC)
           │               ├─► Credit Service (gRPC)
           │               └─► Merchant Service (gRPC)
           │
           └─► EKS Cluster
                   │
                   ├─► Istio Control Plane (Istiod)
                   ├─► Observability Stack
                   │   ├─► Prometheus
                   │   ├─► Grafana
                   │   ├─► Elasticsearch
                   │   ├─► Fluentd
                   │   ├─► Kibana
                   │   └─► Jaeger
                   │
                   └─► Data Layer
                       ├─► RDS PostgreSQL
                       ├─► DocumentDB (MongoDB)
                       ├─► MSK (Kafka)
                       └─► S3
```

## Quick Start

### 1. Clone and Configure

```bash
cd terraform-aws-microservices-platform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your configuration:
```hcl
aws_region = "us-east-1"
environment = "production"
domain_name = "yourdomain.com"
project_name = "microservices-platform"
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Plan and Apply

```bash
terraform plan
terraform apply
```

This will take approximately 30-45 minutes to complete.

### 4. Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name microservices-eks-cluster
```

### 5. Verify Deployment

```bash
# Check cluster nodes
kubectl get nodes

# Check all pods
kubectl get pods --all-namespaces

# Check Istio installation
kubectl get pods -n istio-system

# Check microservices
kubectl get pods -n microservices
```

### 6. Access Services

```bash
# Get LoadBalancer URL
kubectl get svc -n ingress-nginx

# Get Grafana URL
kubectl get svc -n monitoring grafana

# Get Jaeger URL
kubectl get svc -n observability jaeger-query
```

## Traffic Control Features

### CDN Configuration
- Dynamic content routing based on cache behavior
- Origin failover for high availability
- Custom cache policies for different content types
- Geo-restriction capabilities
- Real-time logs to S3

### Load Balancing
- Cross-zone load balancing
- Connection draining
- Health checks with custom intervals
- SSL/TLS termination
- Sticky sessions support

### API Gateway (Kong)
- Rate limiting per consumer
- Request/response transformation
- Authentication (JWT, OAuth2)
- Circuit breaking
- Traffic mirroring

### Istio Traffic Management
- Intelligent routing (canary, blue-green)
- Traffic splitting by percentage
- Fault injection for testing
- Request timeouts and retries
- Circuit breaking
- Load balancing algorithms (round-robin, least-request, random)

## Microservices Details

### Payment Service
- Processes payment transactions
- Integrates with external payment gateways
- Stores transaction records in PostgreSQL
- Publishes events to Kafka

### User Service
- User authentication and authorization
- User profile management
- Stores user data in PostgreSQL
- Caches session data

### Credit Service
- Credit score calculation
- Credit limit management
- Stores credit information in PostgreSQL
- Real-time credit checks

### Merchant Service
- Merchant onboarding
- Merchant profile management
- Stores merchant data in MongoDB (DocumentDB)
- Product catalog management

## Observability

### Metrics (Prometheus + Grafana)
- Access Grafana: `http://<grafana-lb>:3000` (admin/admin)
- Pre-configured dashboards for:
  - Kubernetes cluster metrics
  - Istio service mesh metrics
  - Application metrics
  - Business KPIs

### Logging (EFK Stack)
- Access Kibana: `http://<kibana-lb>:5601`
- Centralized logs from all services
- Custom parsing for structured logs
- Log retention policies

### Tracing (Jaeger)
- Access Jaeger UI: `http://<jaeger-lb>:16686`
- End-to-end request tracing
- Service dependency visualization
- Performance bottleneck identification

### Cost Monitoring (Kubecost)
- Access Kubecost: `http://<kubecost-lb>:9090`
- Real-time cost allocation
- Resource optimization recommendations
- Budget alerts

## Security

### Secrets Management
- HashiCorp Vault deployed in HA mode
- Auto-unseal using AWS KMS
- Integration with Kubernetes secrets
- Dynamic database credentials

### Policy Enforcement
- OPA policies for:
  - Container image verification
  - Resource limits enforcement
  - Network policies
- Kyverno policies for:
  - Pod security standards
  - Label requirements
  - Mutation policies

### Network Security
- Calico network policies
- Istio mutual TLS (mTLS) between services
- AWS Security Groups
- WAF rules for common attacks

## Database Configuration

### PostgreSQL (RDS)
- Multi-AZ deployment for HA
- Automated backups (7-day retention)
- Encryption at rest and in transit
- Connection pooling via PgBouncer

### MongoDB (DocumentDB)
- 3-node replica set
- Automated backups
- Point-in-time recovery
- TLS encryption

### Kafka (MSK)
- 3-broker cluster across AZs
- Apache Kafka 3.5.x
- SASL/SCRAM authentication
- Encryption in transit

## Scaling

### Horizontal Pod Autoscaling
All microservices configured with HPA based on:
- CPU utilization (target: 70%)
- Memory utilization (target: 80%)
- Custom metrics (requests per second)

### Cluster Autoscaling
- EKS node groups with auto-scaling
- Scale from 3 to 20 nodes
- Multiple instance types for cost optimization

## Monitoring Endpoints

After deployment, access these URLs:

```bash
# Get all service endpoints
./scripts/get-endpoints.sh
```

Expected outputs:
- Grafana: `http://grafana.yourdomain.com`
- Kibana: `http://kibana.yourdomain.com`
- Jaeger: `http://jaeger.yourdomain.com`
- Prometheus: `http://prometheus.yourdomain.com`
- Application: `https://app.yourdomain.com`

## Testing the Application

### 1. Create a User
```bash
./scripts/test-services.sh create-user
```

### 2. Process Payment
```bash
./scripts/test-services.sh process-payment
```

### 3. Check Credit
```bash
./scripts/test-services.sh check-credit
```

### 4. Generate Traffic
```bash
./scripts/load-test.sh
```

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all data. Make sure to backup any important data before destroying.

## Cost Estimation

Monthly cost estimate (us-east-1):
- EKS Cluster: ~$75
- EC2 Instances (3 x t3.large): ~$220
- RDS PostgreSQL (db.r5.large): ~$280
- DocumentDB (3 x r5.large): ~$420
- MSK (3 x kafka.m5.large): ~$360
- ALB: ~$25
- CloudFront: ~$50 (varies with traffic)
- Route53: ~$1
- S3: ~$10 (varies with usage)
- Data Transfer: ~$50 (varies with traffic)

**Total Estimated Monthly Cost: ~$1,500**

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod <pod-name> -n <namespace>
kubectl logs <pod-name> -n <namespace>
```

### Istio issues
```bash
istioctl analyze
istioctl proxy-status
```

### Database connectivity
```bash
kubectl run -it --rm debug --image=postgres:15 --restart=Never -- psql -h <rds-endpoint> -U admin
```

## Support

For issues and questions:
1. Check the logs: `kubectl logs -n <namespace> <pod-name>`
2. Review Terraform output: `terraform show`
3. Check AWS CloudWatch logs

## License

MIT License

## Contributing

Pull requests are welcome. For major changes, please open an issue first.
