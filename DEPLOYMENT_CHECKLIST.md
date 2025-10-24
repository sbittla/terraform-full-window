# Deployment Checklist

Use this checklist to ensure a successful deployment.

## Pre-Deployment

### AWS Account Setup
- [ ] AWS account created and active
- [ ] AWS CLI installed and configured
- [ ] AWS credentials have administrator access or equivalent
- [ ] Service quotas verified (EKS, RDS, VPC, etc.)
- [ ] Region selected (default: us-east-1)

### Domain Setup
- [ ] Domain name registered or available
- [ ] Access to domain registrar to update nameservers
- [ ] Decided on domain structure (app.domain.com, etc.)

### Tool Installation
- [ ] Terraform >= 1.5.0 installed (`terraform version`)
- [ ] kubectl >= 1.28 installed (`kubectl version --client`)
- [ ] helm >= 3.12 installed (`helm version`)
- [ ] AWS CLI >= 2.x installed (`aws --version`)
- [ ] Git installed (optional, for version control)

### Configuration
- [ ] Cloned/downloaded the project
- [ ] Copied `terraform.tfvars.example` to `terraform.tfvars`
- [ ] Updated `domain_name` in terraform.tfvars
- [ ] Updated `aws_region` if not using us-east-1
- [ ] Updated `project_name` for resource naming
- [ ] Reviewed and adjusted instance types if needed
- [ ] Reviewed and adjusted replica counts if needed
- [ ] Set feature flags (enable_vault, enable_istio, etc.)

### Cost Review
- [ ] Reviewed estimated monthly costs (~$1,500)
- [ ] Budget approved
- [ ] AWS budget alerts configured (recommended)

## Deployment Phase

### Initialize
- [ ] Run `terraform init`
- [ ] Verify initialization successful
- [ ] Backend configured (if using remote state)

### Plan
- [ ] Run `terraform plan`
- [ ] Review all resources to be created (~250+)
- [ ] Verify no errors in plan
- [ ] Save plan output for review

### Apply
- [ ] Run `terraform apply` or `./scripts/deploy.sh`
- [ ] Confirm "yes" when prompted
- [ ] Monitor deployment progress (30-45 minutes)
- [ ] No errors during apply
- [ ] Note any warnings

### Verify Infrastructure
- [ ] VPC created with 3 AZs
- [ ] EKS cluster running
- [ ] RDS PostgreSQL instance available
- [ ] DocumentDB cluster running
- [ ] MSK Kafka cluster active
- [ ] S3 buckets created
- [ ] ALB provisioned
- [ ] CloudFront distribution deployed

## Post-Deployment

### Kubernetes Access
- [ ] Run `aws eks update-kubeconfig --region <region> --name <cluster-name>`
- [ ] Run `kubectl get nodes` - all nodes Ready
- [ ] Run `kubectl get pods --all-namespaces` - all pods Running

### Service Verification
- [ ] All microservices pods running (`kubectl get pods -n microservices`)
- [ ] Istio pods running (`kubectl get pods -n istio-system`)
- [ ] NGINX Ingress running (`kubectl get pods -n ingress-nginx`)
- [ ] Prometheus running (`kubectl get pods -n monitoring`)
- [ ] Elasticsearch running (`kubectl get pods -n logging`)
- [ ] Jaeger running (`kubectl get pods -n observability`)

### Load Balancer Status
- [ ] ALB has targets (`aws elbv2 describe-target-health`)
- [ ] NGINX Ingress LoadBalancer has external IP
- [ ] All LoadBalancer services have external IPs

### Database Connectivity
- [ ] Can connect to RDS from test pod
- [ ] Can connect to DocumentDB from test pod
- [ ] Can connect to Kafka from test pod
- [ ] Database secrets created in Kubernetes

### DNS Configuration
- [ ] Retrieved Route53 nameservers (`terraform output route53_name_servers`)
- [ ] Updated domain registrar with nameservers
- [ ] DNS propagation in progress (may take up to 48h)
- [ ] Verified DNS resolution (`nslookup yourdomain.com`)

### SSL/TLS Certificates
- [ ] ACM certificates issued
- [ ] CloudFront certificate validated
- [ ] ALB certificate validated

### Testing
- [ ] Run `./scripts/get-endpoints.sh` - all endpoints listed
- [ ] Run `./scripts/test-services.sh` - services responding
- [ ] Access Grafana dashboard (credentials: admin/admin)
- [ ] Access Prometheus and verify metrics
- [ ] Access Kibana and verify logs
- [ ] Access Jaeger and verify traces

## Observability Setup

### Grafana
- [ ] Accessed Grafana UI
- [ ] Changed default password
- [ ] Verified data sources (Prometheus, Jaeger, Loki)
- [ ] Dashboards loading correctly
- [ ] Imported additional dashboards if needed

### Prometheus
- [ ] Accessed Prometheus UI
- [ ] All targets showing as "UP"
- [ ] Queries returning data
- [ ] Alert rules configured

### Kibana
- [ ] Accessed Kibana UI
- [ ] Index patterns created
- [ ] Logs flowing from all services
- [ ] Created basic visualizations

### Jaeger
- [ ] Accessed Jaeger UI
- [ ] Services visible in dropdown
- [ ] Traces being captured
- [ ] End-to-end traces visible

## Security Configuration

### Vault
- [ ] Vault pods running
- [ ] Vault initialized (if enabled)
- [ ] Root token secured
- [ ] Unseal keys backed up
- [ ] Kubernetes auth configured
- [ ] Policies created for microservices

### Network Policies
- [ ] Calico installed and running
- [ ] Network policies applied
- [ ] Verified pod-to-pod communication
- [ ] Verified external access restrictions

### Secrets
- [ ] All database passwords in AWS Secrets Manager
- [ ] Kubernetes secrets created
- [ ] No plain-text passwords in config files
- [ ] Vault integration working (if enabled)

### Policies (OPA/Kyverno)
- [ ] OPA Gatekeeper running (if enabled)
- [ ] Constraints applied and working
- [ ] Kyverno running (if enabled)
- [ ] Cluster policies enforced
- [ ] Test policy violations blocked

## Application Configuration

### Microservices
- [ ] All microservices deployed
- [ ] Health checks passing
- [ ] Services registered in Istio
- [ ] Metrics being collected
- [ ] Logs being forwarded
- [ ] Traces being captured

### Service Mesh
- [ ] Istio control plane healthy
- [ ] Envoy sidecars injected in all pods
- [ ] mTLS enabled and working
- [ ] Virtual Services configured
- [ ] Destination Rules applied
- [ ] Circuit breakers configured

### Auto-scaling
- [ ] HPA configured for all services
- [ ] Cluster Autoscaler running
- [ ] Test scaling by generating load
- [ ] Verify scale-up and scale-down

## Monitoring & Alerts

### Alerts
- [ ] Alertmanager configured (if using)
- [ ] Alert rules created in Prometheus
- [ ] Test alerts firing correctly
- [ ] Notification channels configured

### Cost Monitoring
- [ ] Kubecost accessible
- [ ] AWS integration configured
- [ ] Cost allocation working
- [ ] Reviewed recommendations
- [ ] Set up cost alerts

## Documentation

### Internal Documentation
- [ ] Document custom configurations
- [ ] Document password locations
- [ ] Create runbook for common tasks
- [ ] Document backup procedures
- [ ] Document disaster recovery plan

### Access Documentation
- [ ] Document all endpoint URLs
- [ ] Document login credentials
- [ ] Share access information with team
- [ ] Document on-call procedures

## Production Readiness

### Backup Strategy
- [ ] RDS automated backups enabled
- [ ] DocumentDB backups enabled
- [ ] EBS snapshots configured
- [ ] Application data backup plan
- [ ] Tested restore procedure

### Monitoring
- [ ] 24/7 monitoring configured
- [ ] On-call rotation established
- [ ] Escalation procedures documented
- [ ] SLA/SLO defined
- [ ] Dashboards for key metrics

### Disaster Recovery
- [ ] DR plan documented
- [ ] Tested failover procedures
- [ ] Recovery time objective (RTO) defined
- [ ] Recovery point objective (RPO) defined
- [ ] Multi-region strategy (if needed)

### Security Hardening
- [ ] Changed all default passwords
- [ ] Enabled AWS GuardDuty (recommended)
- [ ] Enabled AWS Config (recommended)
- [ ] Reviewed IAM policies - least privilege
- [ ] Enabled MFA for AWS root account
- [ ] Reviewed security group rules
- [ ] Enabled AWS CloudTrail
- [ ] Configured AWS Systems Manager

### Compliance
- [ ] Reviewed compliance requirements
- [ ] Enabled logging as required
- [ ] Data retention policies configured
- [ ] Encryption verified everywhere
- [ ] Audit logs enabled

## Performance Optimization

### Resource Optimization
- [ ] Reviewed Kubecost recommendations
- [ ] Right-sized instances
- [ ] Optimized database parameters
- [ ] Configured connection pooling
- [ ] Enabled caching where appropriate

### Network Optimization
- [ ] VPC endpoints configured
- [ ] Cross-zone load balancing enabled
- [ ] Optimized security group rules
- [ ] CDN caching optimized

## Handoff

### Team Training
- [ ] Trained team on architecture
- [ ] Demonstrated key operations
- [ ] Reviewed troubleshooting guide
- [ ] Shared access credentials
- [ ] Conducted knowledge transfer

### Documentation Handoff
- [ ] README.md reviewed
- [ ] QUICKSTART.md shared
- [ ] ARCHITECTURE.md explained
- [ ] TROUBLESHOOTING.md available
- [ ] Runbooks created

### Support Plan
- [ ] Support channels established
- [ ] Escalation procedures defined
- [ ] SLA agreements in place
- [ ] Maintenance windows defined

## Ongoing Maintenance

### Daily Tasks
- [ ] Check Grafana dashboards
- [ ] Review error logs in Kibana
- [ ] Check for pod failures
- [ ] Monitor costs in Kubecost

### Weekly Tasks
- [ ] Review resource utilization
- [ ] Check for security alerts
- [ ] Validate backups
- [ ] Review and address alerts

### Monthly Tasks
- [ ] Update container images
- [ ] Review and optimize costs
- [ ] Audit IAM permissions
- [ ] Update documentation
- [ ] Review capacity planning
- [ ] Check for Terraform updates

## Sign-off

Deployment completed by: _______________
Date: _______________
Verified by: _______________
Date: _______________

Production approval: _______________
Date: _______________

## Notes

Additional notes or issues encountered during deployment:

_______________________________________________________________
_______________________________________________________________
_______________________________________________________________
_______________________________________________________________
_______________________________________________________________
