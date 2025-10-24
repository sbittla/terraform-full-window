# Windows Quick Reference Card

## 🚀 Quick Commands

### Deploy Infrastructure
```cmd
scripts\windows\deploy.bat
```

### Test Services
```cmd
scripts\windows\test-services.bat
```

### Get Endpoints
```cmd
scripts\windows\get-endpoints.bat
```

### Destroy Infrastructure
```cmd
scripts\windows\destroy.bat
```

---

## 📋 Common kubectl Commands

```cmd
REM Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name microservices-eks-cluster

REM View all resources
kubectl get all --all-namespaces

REM View nodes
kubectl get nodes

REM View pods in microservices namespace
kubectl get pods -n microservices

REM View logs
kubectl logs -n microservices <pod-name>

REM Follow logs
kubectl logs -f -n microservices <pod-name>

REM Describe pod (troubleshooting)
kubectl describe pod -n microservices <pod-name>

REM Execute command in pod
kubectl exec -it -n microservices <pod-name> -- /bin/bash

REM Port forward to Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80

REM Port forward to Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80

REM Port forward to Jaeger
kubectl port-forward -n observability svc/jaeger-query 16686:16686

REM Port forward to Kibana
kubectl port-forward -n logging svc/kibana 5601:5601
```

---

## 🔧 Terraform Commands

```cmd
REM Initialize
terraform init

REM Validate
terraform validate

REM Plan
terraform plan

REM Apply
terraform apply

REM Show outputs
terraform output

REM Get specific output
terraform output -raw eks_cluster_name

REM Destroy
terraform destroy

REM Format files
terraform fmt

REM Show current state
terraform show
```

---

## 🌐 AWS CLI Commands

```cmd
REM Configure AWS CLI
aws configure

REM Verify credentials
aws sts get-caller-identity

REM List EKS clusters
aws eks list-clusters

REM Get cluster info
aws eks describe-cluster --name microservices-eks-cluster

REM List RDS instances
aws rds describe-db-instances

REM List S3 buckets
aws s3 ls
```

---

## 📊 Monitoring Access

### Grafana
```cmd
kubectl port-forward -n monitoring svc/grafana 3000:80
REM Open: http://localhost:3000
REM Login: admin / admin
```

### Prometheus
```cmd
kubectl port-forward -n monitoring svc/prometheus-server 9090:80
REM Open: http://localhost:9090
```

### Jaeger
```cmd
kubectl port-forward -n observability svc/jaeger-query 16686:16686
REM Open: http://localhost:16686
```

### Kibana
```cmd
kubectl port-forward -n logging svc/kibana 5601:5601
REM Open: http://localhost:5601
```

### Kubecost
```cmd
kubectl port-forward -n kubecost svc/kubecost-cost-analyzer 9090:9090
REM Open: http://localhost:9090
```

### Kiali (Service Mesh)
```cmd
kubectl port-forward -n istio-system svc/kiali 20001:20001
REM Open: http://localhost:20001
```

---

## 🔍 Troubleshooting

### Check Pod Status
```cmd
kubectl get pods -n microservices
kubectl describe pod -n microservices <pod-name>
```

### View Events
```cmd
kubectl get events --all-namespaces --sort-by='.lastTimestamp'
```

### Check Node Resources
```cmd
kubectl top nodes
kubectl top pods -n microservices
```

### Restart Deployment
```cmd
kubectl rollout restart deployment -n microservices <deployment-name>
```

### Check Service Endpoints
```cmd
kubectl get svc --all-namespaces
kubectl get endpoints -n microservices
```

---

## 💾 Backup Commands

### Export Kubernetes Resources
```cmd
kubectl get all --all-namespaces -o yaml > backup.yaml
```

### Terraform State Backup
```cmd
terraform state pull > terraform.tfstate.backup
```

---

## 🗑️ Cleanup Commands

### Delete Specific Resources
```cmd
kubectl delete pod -n microservices <pod-name>
kubectl delete deployment -n microservices <deployment-name>
```

### Force Delete
```cmd
kubectl delete pod -n microservices <pod-name> --grace-period=0 --force
```

### Clean Up LoadBalancers Before Destroy
```cmd
kubectl delete svc --all -n ingress-nginx
kubectl delete svc --all -n monitoring
```

---

## 📝 File Locations

### Configuration
```
terraform.tfvars          - Main configuration
terraform.tfvars.example  - Example configuration
```

### Scripts
```
scripts\windows\deploy.bat         - Deployment
scripts\windows\test-services.bat  - Testing
scripts\windows\get-endpoints.bat  - Endpoints
scripts\windows\destroy.bat        - Cleanup
```

### Logs
```
terraform.log            - Terraform debug logs
kubectl logs             - Container logs
```

---

## 🔑 Important Files

### AWS Credentials
```
%USERPROFILE%\.aws\credentials
%USERPROFILE%\.aws\config
```

### Kubectl Config
```
%USERPROFILE%\.kube\config
```

### Terraform State
```
terraform.tfstate
terraform.tfstate.backup
.terraform\
```

---

## ⚡ Quick Checks

### Verify All Tools
```cmd
terraform version
aws --version
kubectl version --client
helm version
curl --version
```

### Check Cluster Health
```cmd
kubectl cluster-info
kubectl get componentstatuses
kubectl get nodes
```

### Check All Pods
```cmd
kubectl get pods --all-namespaces
```

### Check Services
```cmd
kubectl get svc --all-namespaces
```

---

## 🆘 Emergency Commands

### View Critical Errors
```cmd
kubectl get events --field-selector type=Warning --all-namespaces
```

### Force Restart All Pods
```cmd
kubectl delete pods --all -n microservices
```

### Emergency Cleanup
```cmd
scripts\windows\destroy.bat
```

---

## 📞 Get Help

### Kubectl Help
```cmd
kubectl --help
kubectl get --help
kubectl describe --help
```

### Terraform Help
```cmd
terraform --help
terraform apply --help
```

### AWS CLI Help
```cmd
aws help
aws eks help
```

---

## 💡 Productivity Tips

### Create Aliases (PowerShell)
```powershell
Set-Alias k kubectl
Set-Alias tf terraform
```

### Quick Navigation
```cmd
REM Save project path
set PROJECT_PATH=C:\path\to\terraform-aws-microservices-platform

REM Quick navigate
cd %PROJECT_PATH%
```

### Common Combinations
```cmd
REM Get pod names
kubectl get pods -n microservices -o name

REM Watch resources
kubectl get pods -n microservices -w

REM Delete all in namespace
kubectl delete all --all -n <namespace>
```

---

## ✅ Pre-Flight Checklist

Before deploying:
- [ ] AWS credentials configured
- [ ] terraform.tfvars created
- [ ] All tools installed
- [ ] Sufficient AWS limits
- [ ] Domain name ready
- [ ] Budget approved

---

Print this card and keep it handy! 📄
