# Quick Start Guide

## Prerequisites Checklist

Before starting, ensure you have:

- [ ] AWS Account with administrator access
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] Terraform >= 1.5.0 installed
- [ ] kubectl >= 1.28 installed
- [ ] helm >= 3.12 installed
- [ ] Domain name registered (or use Route53 to register one)
- [ ] At least 1 hour for deployment

## Step-by-Step Deployment

### 1. Clone or Download the Project

```bash
cd terraform-aws-microservices-platform
```

### 2. Configure Variables

```bash
cp terraform.tfvars.example terraform.tfvars
vi terraform.tfvars  # Or use your preferred editor
```

**Important:** Update these values in `terraform.tfvars`:
- `domain_name`: Your domain name (e.g., "mycompany.com")
- `aws_region`: Your preferred AWS region
- `project_name`: Your project identifier

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the Plan

```bash
terraform plan
```

Review the resources that will be created. You should see approximately 100+ resources.

### 5. Deploy Infrastructure

```bash
./scripts/deploy.sh
```

Or manually:

```bash
terraform apply
```

**Expected Time:** 30-45 minutes

### 6. Configure kubectl

After Terraform completes:

```bash
aws eks update-kubeconfig --region <your-region> --name microservices-eks-cluster
```

### 7. Verify Deployment

```bash
# Check nodes
kubectl get nodes

# Check all pods
kubectl get pods --all-namespaces

# Wait for all pods to be ready
kubectl wait --for=condition=Ready pods --all --all-namespaces --timeout=10m
```

### 8. Get Service Endpoints

```bash
./scripts/get-endpoints.sh
```

### 9. Test the Microservices

```bash
./scripts/test-services.sh
```

### 10. Access Dashboards

#### Grafana (Metrics Visualization)
```bash
kubectl port-forward -n monitoring svc/grafana 3000:80
```
Open: http://localhost:3000 (admin/admin)

#### Prometheus (Metrics Storage)
```bash
kubectl port-forward -n monitoring svc/prometheus-server 9090:80
```
Open: http://localhost:9090

#### Jaeger (Distributed Tracing)
```bash
kubectl port-forward -n observability svc/jaeger-query 16686:16686
```
Open: http://localhost:16686

#### Kibana (Log Analysis)
```bash
kubectl port-forward -n logging svc/kibana 5601:5601
```
Open: http://localhost:5601

#### Kiali (Service Mesh Dashboard)
```bash
kubectl port-forward -n istio-system svc/kiali 20001:20001
```
Open: http://localhost:20001

#### Kubecost (Cost Monitoring)
```bash
kubectl port-forward -n kubecost svc/kubecost-cost-analyzer 9090:9090
```
Open: http://localhost:9090

## DNS Configuration

After deployment, update your domain's nameservers to point to the Route53 hosted zone:

```bash
terraform output route53_name_servers
```

Update these nameservers at your domain registrar.

## Accessing Microservices

Once DNS propagates (may take up to 48 hours, usually much faster):

- User Service: `https://app.yourdomain.com/api/users`
- Payment Service: `https://app.yourdomain.com/api/payments`
- Credit Service: `https://app.yourdomain.com/api/credits`
- Merchant Service: `https://app.yourdomain.com/api/merchants`

## Common Issues and Solutions

### Issue: Pods stuck in Pending
**Solution:** Check node capacity
```bash
kubectl describe nodes
kubectl get pods -n microservices -o wide
```

### Issue: Load Balancer not getting an external IP
**Solution:** Wait a few minutes, then check
```bash
kubectl get svc --all-namespaces | grep LoadBalancer
```

### Issue: Certificate validation failing
**Solution:** Ensure DNS is properly configured
```bash
nslookup yourdomain.com
```

### Issue: Can't access services
**Solution:** Check security groups and WAF rules
```bash
aws ec2 describe-security-groups --filters Name=tag:Name,Values=*alb*
```

## Monitoring Your Deployment

### View Resource Usage
```bash
kubectl top nodes
kubectl top pods -n microservices
```

### View Logs
```bash
# View all logs
kubectl logs -n microservices -l app=user-service

# Follow logs
kubectl logs -n microservices -l app=payment-service -f

# View Istio sidecar logs
kubectl logs -n microservices <pod-name> -c istio-proxy
```

### Check Service Mesh
```bash
# View Istio configuration
istioctl analyze

# Check proxy status
istioctl proxy-status

# View certificates
istioctl proxy-config secret <pod-name> -n microservices
```

## Scaling

### Manual Scaling
```bash
kubectl scale deployment user-service -n microservices --replicas=5
```

### Auto-scaling
HPA is already configured. View current status:
```bash
kubectl get hpa -n microservices
```

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning:** This will delete all data. Backup any important data first!

## Cost Optimization Tips

1. Use Spot instances for non-critical workloads
2. Enable cluster autoscaler to scale down during off-hours
3. Review Kubecost recommendations regularly
4. Use appropriate instance types for your workload
5. Enable S3 lifecycle policies for logs
6. Use Reserved Instances for predictable workloads

## Next Steps

1. **Configure CI/CD:** Set up GitHub Actions or Jenkins to deploy microservices
2. **Add Monitoring Alerts:** Configure Alertmanager rules in Prometheus
3. **Implement Authentication:** Add OAuth2/OIDC for API authentication
4. **Add More Microservices:** Follow the same pattern as existing services
5. **Set Up Backup Strategy:** Configure Velero for Kubernetes backups
6. **Enable Service Mesh Features:** Implement advanced Istio features like traffic splitting

## Support

For issues:
1. Check logs: `kubectl logs -n <namespace> <pod-name>`
2. Review Terraform output: `terraform show`
3. Check AWS CloudWatch logs
4. Review the README.md for detailed documentation

## Security Best Practices

- [ ] Rotate database passwords regularly
- [ ] Enable AWS GuardDuty
- [ ] Review IAM policies and reduce permissions
- [ ] Enable AWS Config for compliance
- [ ] Implement network segmentation
- [ ] Enable pod security policies
- [ ] Regularly update container images
- [ ] Enable audit logging in Vault
- [ ] Review OPA/Kyverno policies

## Performance Tuning

1. **Database Optimization:**
   - Enable read replicas for RDS
   - Implement connection pooling
   - Use appropriate indexes

2. **Cache Strategy:**
   - Implement Redis for session caching
   - Use CDN for static assets
   - Enable HTTP caching headers

3. **Network Optimization:**
   - Use VPC endpoints to reduce data transfer costs
   - Enable cross-zone load balancing
   - Optimize security group rules

## Additional Resources

- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Istio Documentation](https://istio.io/latest/docs/)
- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
