# Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                   INTERNET                                   │
└─────────────────────────────────────────────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                              Route53 (DNS)                                   │
│                        (Health Checks, Failover)                            │
└─────────────────────────────────────────────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                       CloudFront CDN (Global)                                │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │  - Dynamic Content Routing                                          │   │
│  │  - Static Asset Caching (S3 Origin)                                 │   │
│  │  - API Endpoint Routing (ALB Origin)                                │   │
│  │  - Custom Cache Behaviors                                           │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
                    │                             │
                    │                             │
        ┌───────────▼─────────────┐   ┌──────────▼─────────────┐
        │   AWS WAF               │   │  AWS Shield            │
        │   - Rate Limiting       │   │  - DDoS Protection     │
        │   - SQL Injection       │   │  - Layer 3/4/7         │
        │   - XSS Protection      │   │                        │
        └─────────────────────────┘   └────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                    Application Load Balancer (ALB)                           │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │  - SSL/TLS Termination                                              │   │
│  │  - Path-based Routing                                               │   │
│  │  - Health Checks                                                    │   │
│  │  - Sticky Sessions                                                  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
                                       │
┌──────────────────────────────────────┼──────────────────────────────────────┐
│                                      │           VPC                         │
│                                      ▼                                        │
│          ┌───────────────────────────────────────────────────┐              │
│          │         NGINX Ingress Controller                  │              │
│          │  - Rate Limiting  - Compression  - SSL            │              │
│          └───────────────────────────────────────────────────┘              │
│                                      │                                        │
│                                      ▼                                        │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │                         EKS Cluster                                    │  │
│  │                                                                        │  │
│  │   ┌────────────────────────────────────────────────────────────┐     │  │
│  │   │              Istio Service Mesh                             │     │  │
│  │   │  ┌──────────────────────────────────────────────────────┐ │     │  │
│  │   │  │  Istiod (Control Plane)                              │ │     │  │
│  │   │  │  - Traffic Management                                │ │     │  │
│  │   │  │  - Security (mTLS)                                   │ │     │  │
│  │   │  │  - Observability                                     │ │     │  │
│  │   │  └──────────────────────────────────────────────────────┘ │     │  │
│  │   │                                                            │     │  │
│  │   │  ┌──────────────────────────────────────────────────────┐ │     │  │
│  │   │  │          Istio Ingress Gateway                       │ │     │  │
│  │   │  └──────────────────────────────────────────────────────┘ │     │  │
│  │   │                          │                                 │     │  │
│  │   │              ┌───────────┴───────────┐                    │     │  │
│  │   │              │   Virtual Services    │                    │     │  │
│  │   │              │   Destination Rules   │                    │     │  │
│  │   │              └───────────────────────┘                    │     │  │
│  │   └────────────────────────────────────────────────────────────┘     │  │
│  │                                                                        │  │
│  │   ┌────────────────────────────────────────────────────────────┐     │  │
│  │   │              Microservices (Namespace)                      │     │  │
│  │   │                                                             │     │  │
│  │   │  ┌─────────────────┐  ┌─────────────────┐                 │     │  │
│  │   │  │  User Service   │  │ Payment Service │                 │     │  │
│  │   │  │  ┌───────────┐  │  │  ┌───────────┐  │                 │     │  │
│  │   │  │  │   App     │  │  │  │   App     │  │                 │     │  │
│  │   │  │  └───────────┘  │  │  └───────────┘  │                 │     │  │
│  │   │  │  ┌───────────┐  │  │  ┌───────────┐  │                 │     │  │
│  │   │  │  │  Envoy    │  │  │  │  Envoy    │  │                 │     │  │
│  │   │  │  │  Sidecar  │  │  │  │  Sidecar  │  │                 │     │  │
│  │   │  │  └───────────┘  │  │  └───────────┘  │                 │     │  │
│  │   │  └─────────────────┘  └─────────────────┘                 │     │  │
│  │   │         │ gRPC              │ gRPC + Kafka                 │     │  │
│  │   │         ▼                   ▼                              │     │  │
│  │   │  ┌─────────────────┐  ┌─────────────────┐                 │     │  │
│  │   │  │ Credit Service  │  │ Merchant Service│                 │     │  │
│  │   │  │  ┌───────────┐  │  │  ┌───────────┐  │                 │     │  │
│  │   │  │  │   App     │  │  │  │   App     │  │                 │     │  │
│  │   │  │  └───────────┘  │  │  └───────────┘  │                 │     │  │
│  │   │  │  ┌───────────┐  │  │  ┌───────────┐  │                 │     │  │
│  │   │  │  │  Envoy    │  │  │  │  Envoy    │  │                 │     │  │
│  │   │  │  │  Sidecar  │  │  │  │  Sidecar  │  │                 │     │  │
│  │   │  │  └───────────┘  │  │  └───────────┘  │                 │     │  │
│  │   │  └─────────────────┘  └─────────────────┘                 │     │  │
│  │   │         │                   │                              │     │  │
│  │   │         │                   │                              │     │  │
│  │   │         └──────┬────────────┘                              │     │  │
│  │   └────────────────┼────────────────────────────────────────────     │  │
│  │                    │                                                  │  │
│  │   ┌────────────────┼───────────────────────────────────────────┐    │  │
│  │   │  Observability │Stack                                      │    │  │
│  │   │                │                                           │    │  │
│  │   │  ┌─────────────▼──────┐  ┌──────────────┐                │    │  │
│  │   │  │   Prometheus       │  │   Grafana    │                │    │  │
│  │   │  │   (Metrics)        │  │ (Dashboards) │                │    │  │
│  │   │  └────────────────────┘  └──────────────┘                │    │  │
│  │   │                                                           │    │  │
│  │   │  ┌────────────────────┐  ┌──────────────┐                │    │  │
│  │   │  │  Jaeger            │  │  Kibana      │                │    │  │
│  │   │  │  (Tracing)         │  │  (Logs)      │                │    │  │
│  │   │  └────────────────────┘  └──────────────┘                │    │  │
│  │   │                                                           │    │  │
│  │   │  ┌────────────────────┐  ┌──────────────┐                │    │  │
│  │   │  │  Elasticsearch     │  │  Fluentd     │                │    │  │
│  │   │  │  (Log Storage)     │  │  (Collector) │                │    │  │
│  │   │  └────────────────────┘  └──────────────┘                │    │  │
│  │   └───────────────────────────────────────────────────────────┘    │  │
│  │                                                                     │  │
│  │   ┌────────────────────────────────────────────────────────────┐   │  │
│  │   │  Security & Policy                                         │   │  │
│  │   │                                                            │   │  │
│  │   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐    │   │  │
│  │   │  │  Vault       │  │  OPA         │  │  Kyverno     │    │   │  │
│  │   │  │  (Secrets)   │  │  (Policy)    │  │  (Policy)    │    │   │  │
│  │   │  └──────────────┘  └──────────────┘  └──────────────┘    │   │  │
│  │   └────────────────────────────────────────────────────────────┘   │  │
│  │                                                                     │  │
│  │   ┌────────────────────────────────────────────────────────────┐   │  │
│  │   │  Cost Management                                           │   │  │
│  │   │  ┌──────────────────────────────────────────────────────┐ │   │  │
│  │   │  │  Kubecost (Resource Optimization)                    │ │   │  │
│  │   │  └──────────────────────────────────────────────────────┘ │   │  │
│  │   └────────────────────────────────────────────────────────────┘   │  │
│  │                                                                     │  │
│  │   ┌────────────────────────────────────────────────────────────┐   │  │
│  │   │  CNI (Calico)                                              │   │  │
│  │   │  - Network Policies                                        │   │  │
│  │   │  - Network Segmentation                                    │   │  │
│  │   └────────────────────────────────────────────────────────────┘   │  │
│  └────────────────────────────────────────────────────────────────────┘  │
│                                                                           │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                         Data Layer                                 │  │
│  │                                                                    │  │
│  │  ┌─────────────┐  ┌──────────────┐  ┌────────────┐  ┌─────────┐ │  │
│  │  │ RDS         │  │ DocumentDB   │  │ MSK        │  │   S3    │ │  │
│  │  │ PostgreSQL  │  │ (MongoDB)    │  │ (Kafka)    │  │ Bucket  │ │  │
│  │  │             │  │              │  │            │  │         │ │  │
│  │  │ Multi-AZ    │  │ 3-Node       │  │ 3-Broker   │  │ Versioned│  │
│  │  │ Encrypted   │  │ Replica Set  │  │ Cluster    │  │ Encrypted│  │
│  │  └─────────────┘  └──────────────┘  └────────────┘  └─────────┘ │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└───────────────────────────────────────────────────────────────────────────┘

Traffic Flow Legend:
─────────  HTTP/HTTPS Traffic
═════════  gRPC Communication
┄┄┄┄┄┄┄┄┄  Metrics Collection
╌╌╌╌╌╌╌╌╌  Log Streaming
```

## Component Interactions

### Request Flow
1. **Client Request** → Route53 → CloudFront CDN
2. **CloudFront** → AWS WAF (security check) → ALB
3. **ALB** → NGINX Ingress Controller
4. **NGINX** → Istio Ingress Gateway
5. **Istio Gateway** → Virtual Service routing
6. **Virtual Service** → Microservice Pods (with Envoy sidecar)
7. **Microservices** communicate via gRPC (through Envoy proxies)

### Data Flow
1. **User/Payment/Credit Services** → PostgreSQL (RDS)
2. **Merchant Service** → DocumentDB (MongoDB)
3. **Payment Service** → Kafka (MSK) for event streaming
4. **All Services** → S3 for object storage

### Observability Flow
1. **Metrics**: Envoy → Prometheus → Grafana
2. **Logs**: Pods → Fluentd → Elasticsearch → Kibana
3. **Traces**: Services → Jaeger Collector → Elasticsearch → Jaeger UI

### Security Flow
1. **Secrets**: Vault → Kubernetes Secrets → Pods
2. **Policies**: OPA/Kyverno → Admission Controller → Pod Creation
3. **Network**: Calico → Network Policies → Pod-to-Pod Communication

## High Availability Features

- **Multi-AZ Deployment**: All components span 3 availability zones
- **Auto-scaling**: HPA for pods, Cluster Autoscaler for nodes
- **Load Balancing**: ALB, NGINX Ingress, Istio (with circuit breaking)
- **Database HA**: RDS Multi-AZ, DocumentDB 3-node replica set
- **Istio Resilience**: Retries, timeouts, circuit breakers
- **CloudFront**: Global CDN with origin failover
