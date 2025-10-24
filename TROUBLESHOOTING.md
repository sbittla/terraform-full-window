# Troubleshooting Guide

## Common Issues and Solutions

### 1. Terraform Issues

#### Issue: `Error acquiring the state lock`
**Cause**: Another Terraform process is running or was interrupted
**Solution**:
```bash
# List the lock
terraform force-unlock <LOCK_ID>

# If using S3 backend, check DynamoDB for locks
aws dynamodb scan --table-name terraform-state-lock
```

#### Issue: `InvalidParameterException: The following supplied instance types do not exist`
**Cause**: Instance type not available in the selected region/AZ
**Solution**:
```bash
# Check available instance types
aws ec2 describe-instance-types --region us-east-1

# Update terraform.tfvars with available types
eks_node_instance_types = ["t3.large", "t3a.large"]
```

#### Issue: `Error creating DB Subnet Group: DBSubnetGroupAlreadyExists`
**Cause**: Previous deployment wasn't fully cleaned up
**Solution**:
```bash
# List existing subnet groups
aws rds describe-db-subnet-groups

# Delete manually
aws rds delete-db-subnet-group --db-subnet-group-name <name>
```

### 2. EKS Cluster Issues

#### Issue: Nodes not joining the cluster
**Cause**: IAM roles, security groups, or networking issues
**Solution**:
```bash
# Check node status
kubectl get nodes

# Describe the node
kubectl describe node <node-name>

# Check CloudWatch logs
aws logs tail /aws/eks/<cluster-name>/cluster --follow
```

#### Issue: `error: You must be logged in to the server (Unauthorized)`
**Cause**: kubectl not configured or credentials expired
**Solution**:
```bash
# Update kubeconfig
aws eks update-kubeconfig --region <region> --name <cluster-name>

# Verify AWS credentials
aws sts get-caller-identity
```

#### Issue: Pods stuck in `Pending` state
**Cause**: Insufficient resources, taints, or node affinity issues
**Solution**:
```bash
# Describe the pod
kubectl describe pod <pod-name> -n <namespace>

# Check node resources
kubectl top nodes

# Check cluster autoscaler logs
kubectl logs -n kube-system deployment/cluster-autoscaler
```

### 3. Networking Issues

#### Issue: Pods can't communicate with each other
**Cause**: Network policies, CNI issues, or security groups
**Solution**:
```bash
# Check network policies
kubectl get networkpolicy --all-namespaces

# Test connectivity from pod
kubectl exec -it <pod-name> -n <namespace> -- curl http://service-name:8080

# Check Calico status
kubectl get pods -n kube-system | grep calico
```

#### Issue: Can't reach external services
**Cause**: Security groups, NAT gateway, or route tables
**Solution**:
```bash
# Test DNS resolution
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup google.com

# Check NAT gateway
aws ec2 describe-nat-gateways

# Verify route tables
aws ec2 describe-route-tables
```

#### Issue: LoadBalancer services stuck in `Pending`
**Cause**: AWS Load Balancer Controller issues or IAM permissions
**Solution**:
```bash
# Check Load Balancer Controller
kubectl logs -n kube-system deployment/aws-load-balancer-controller

# Verify IAM role
aws iam get-role --role-name <project>-alb-controller

# Check service annotations
kubectl describe svc <service-name> -n <namespace>
```

### 4. Database Connectivity Issues

#### Issue: Can't connect to RDS from pods
**Cause**: Security groups, DNS, or credentials
**Solution**:
```bash
# Test connection from pod
kubectl run -it --rm psql-test --image=postgres:15 --restart=Never -- \
  psql -h <rds-endpoint> -U <username> -d <database>

# Check security groups
aws ec2 describe-security-groups --filters Name=tag:Name,Values=*rds*

# Verify credentials
kubectl get secret rds-credentials -n microservices -o yaml
```

#### Issue: DocumentDB SSL/TLS connection failures
**Cause**: Missing CA certificate or incorrect connection string
**Solution**:
```bash
# Verify CA certificate ConfigMap
kubectl get configmap docdb-ca-cert -n microservices -o yaml

# Test connection with TLS
kubectl run -it --rm docdb-test --image=mongo:5 --restart=Never -- \
  mongo --ssl --host <docdb-endpoint>:27017 \
  --sslCAFile /tmp/global-bundle.pem
```

#### Issue: Kafka connection timeouts
**Cause**: Security groups, SASL configuration, or broker unreachable
**Solution**:
```bash
# Check Kafka brokers
aws kafka list-clusters

# Test connection
kubectl run -it --rm kafka-test --image=confluentinc/cp-kafka:latest --restart=Never -- \
  kafka-broker-api-versions --bootstrap-server <broker-endpoint>

# Check credentials
kubectl get secret kafka-credentials -n microservices -o yaml
```

### 5. Istio Service Mesh Issues

#### Issue: Envoy sidecar not injecting
**Cause**: Namespace not labeled or webhook issues
**Solution**:
```bash
# Check namespace labels
kubectl get namespace microservices --show-labels

# Add injection label
kubectl label namespace microservices istio-injection=enabled

# Restart deployments
kubectl rollout restart deployment -n microservices
```

#### Issue: Service-to-service communication failing
**Cause**: mTLS issues, destination rules, or authorization policies
**Solution**:
```bash
# Check Istio configuration
istioctl analyze

# View proxy configuration
istioctl proxy-config cluster <pod-name> -n microservices

# Check mTLS status
istioctl authn tls-check <pod-name>.<namespace>
```

#### Issue: Virtual Service routing not working
**Cause**: Incorrect host matching or gateway configuration
**Solution**:
```bash
# Describe virtual service
kubectl describe virtualservice -n microservices

# Check gateway
kubectl describe gateway -n microservices

# View Istio logs
kubectl logs -n istio-system deployment/istiod
```

### 6. Observability Stack Issues

#### Issue: Prometheus not scraping metrics
**Cause**: ServiceMonitor configuration or network policies
**Solution**:
```bash
# Check ServiceMonitors
kubectl get servicemonitor --all-namespaces

# View Prometheus targets
kubectl port-forward -n monitoring svc/prometheus-server 9090:80
# Open http://localhost:9090/targets

# Check Prometheus logs
kubectl logs -n monitoring deployment/prometheus-server
```

#### Issue: Grafana dashboards showing no data
**Cause**: Data source misconfiguration or Prometheus issues
**Solution**:
```bash
# Access Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80

# Test Prometheus data source in Grafana
# Settings → Data Sources → Prometheus → Test

# Verify Prometheus is collecting data
kubectl port-forward -n monitoring svc/prometheus-server 9090:80
# Run query: up
```

#### Issue: Logs not appearing in Kibana
**Cause**: Fluentd not collecting logs or Elasticsearch issues
**Solution**:
```bash
# Check Fluentd DaemonSet
kubectl get pods -n logging -l app=fluentd

# View Fluentd logs
kubectl logs -n logging daemonset/fluentd

# Check Elasticsearch health
kubectl exec -it -n logging elasticsearch-master-0 -- curl localhost:9200/_cluster/health

# Verify indices
kubectl exec -it -n logging elasticsearch-master-0 -- curl localhost:9200/_cat/indices
```

#### Issue: Jaeger not showing traces
**Cause**: Services not sending traces or Jaeger collector issues
**Solution**:
```bash
# Check Jaeger pods
kubectl get pods -n observability

# View collector logs
kubectl logs -n observability deployment/jaeger-collector

# Verify Jaeger agent is running
kubectl get daemonset -n observability jaeger-agent

# Test trace injection
kubectl exec -it <pod-name> -n microservices -- env | grep JAEGER
```

### 7. Security Issues

#### Issue: Vault pods failing to start
**Cause**: KMS permissions, storage, or configuration issues
**Solution**:
```bash
# Check Vault pod status
kubectl describe pod -n vault vault-0

# View Vault logs
kubectl logs -n vault vault-0

# Check KMS key
aws kms describe-key --key-id <key-id>

# Verify IAM permissions
aws iam get-role-policy --role-name <vault-role> --policy-name <policy>
```

#### Issue: OPA policies blocking legitimate requests
**Cause**: Overly restrictive policies
**Solution**:
```bash
# Check constraint violations
kubectl get constraints

# View constraint details
kubectl describe k8srequireresourcelimits must-have-limits

# Temporarily set to audit mode
kubectl patch constraint must-have-limits -p '{"spec":{"enforcementAction":"dryrun"}}'

# View audit results
kubectl get events --all-namespaces | grep gatekeeper
```

#### Issue: Kyverno policies failing
**Cause**: Policy syntax errors or resource conflicts
**Solution**:
```bash
# Check policy reports
kubectl get policyreport --all-namespaces

# View policy violations
kubectl describe clusterpolicy <policy-name>

# Check Kyverno logs
kubectl logs -n kyverno deployment/kyverno
```

### 8. Performance Issues

#### Issue: High latency in microservices
**Cause**: Database queries, network, or resource constraints
**Solution**:
```bash
# Check HPA status
kubectl get hpa -n microservices

# View resource usage
kubectl top pods -n microservices

# Check Istio metrics for latency
# Access Grafana → Istio Service Dashboard

# View slow queries (RDS)
aws rds describe-db-log-files --db-instance-identifier <instance-id>
```

#### Issue: Pods being OOMKilled
**Cause**: Memory limits too low or memory leaks
**Solution**:
```bash
# Check pod events
kubectl describe pod <pod-name> -n <namespace>

# View memory usage
kubectl top pod <pod-name> -n <namespace>

# Increase memory limits
kubectl edit deployment <deployment-name> -n <namespace>
# Update: resources.limits.memory

# Check for memory leaks in application logs
kubectl logs <pod-name> -n <namespace> --previous
```

### 9. Cost Issues

#### Issue: Unexpectedly high AWS costs
**Cause**: Over-provisioned resources or data transfer
**Solution**:
```bash
# Access Kubecost
kubectl port-forward -n kubecost svc/kubecost-cost-analyzer 9090:9090
# Open http://localhost:9090

# Check for idle resources
# Review recommendations in Kubecost

# Analyze data transfer
aws ce get-cost-and-usage --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY --metrics UnblendedCost \
  --group-by Type=DIMENSION,Key=SERVICE
```

### 10. Deployment Issues

#### Issue: Rolling update stuck
**Cause**: Failed health checks or insufficient resources
**Solution**:
```bash
# Check rollout status
kubectl rollout status deployment/<deployment> -n <namespace>

# View rollout history
kubectl rollout history deployment/<deployment> -n <namespace>

# Rollback if needed
kubectl rollout undo deployment/<deployment> -n <namespace>

# Check pod events
kubectl describe pod <pod-name> -n <namespace>
```

## Diagnostic Commands

### Cluster Health
```bash
# Overall cluster status
kubectl cluster-info
kubectl get nodes
kubectl get componentstatus

# Resource usage
kubectl top nodes
kubectl top pods --all-namespaces

# Check for events
kubectl get events --all-namespaces --sort-by='.lastTimestamp'
```

### Network Diagnostics
```bash
# Test DNS
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup kubernetes.default

# Test service connectivity
kubectl run -it --rm debug --image=nicolaka/netshoot --restart=Never -- bash
# Then inside pod: curl http://service-name.namespace.svc.cluster.local
```

### Application Logs
```bash
# View logs
kubectl logs <pod-name> -n <namespace>

# Follow logs
kubectl logs -f <pod-name> -n <namespace>

# View previous container logs
kubectl logs <pod-name> -n <namespace> --previous

# View logs from all containers in pod
kubectl logs <pod-name> -n <namespace> --all-containers=true
```

### Database Diagnostics
```bash
# RDS Performance Insights
aws rds describe-db-instances --db-instance-identifier <instance-id>

# DocumentDB metrics
aws docdb describe-db-clusters --db-cluster-identifier <cluster-id>

# MSK cluster info
aws kafka describe-cluster --cluster-arn <cluster-arn>
```

## Emergency Procedures

### Cluster is Down
1. Check AWS Service Health Dashboard
2. Verify VPC and subnet configuration
3. Check EKS control plane logs in CloudWatch
4. Verify nodes are running: `aws ec2 describe-instances`
5. Check IAM roles and OIDC provider

### Database is Down
1. Check RDS/DocumentDB events in AWS Console
2. Verify security groups allow connections
3. Check if maintenance window is active
4. Review CloudWatch metrics for issues
5. Consider failing over to replica (if Multi-AZ)

### Complete Service Outage
1. Check CloudFront distribution status
2. Verify Route53 health checks
3. Check ALB target health
4. Verify all pods are running: `kubectl get pods --all-namespaces`
5. Check Istio gateway: `kubectl get pods -n istio-system`

## Getting Help

### Useful Commands for Support
```bash
# Generate cluster report
kubectl cluster-info dump > cluster-dump.txt

# Export all resources
kubectl get all --all-namespaces -o yaml > all-resources.yaml

# Get Terraform output
terraform output > tf-output.txt

# Export logs
kubectl logs -n <namespace> <pod-name> > app.log
```

### Log Collection
```bash
# Collect logs from all microservices
for pod in $(kubectl get pods -n microservices -o name); do
  kubectl logs -n microservices $pod > ${pod}.log
done

# Collect Istio logs
kubectl logs -n istio-system deployment/istiod > istiod.log

# Collect observability logs
kubectl logs -n monitoring deployment/prometheus-server > prometheus.log
```
