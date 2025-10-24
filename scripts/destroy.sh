#!/bin/bash
set -e

RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${RED}========================================${NC}"
echo -e "${RED}AWS Microservices Platform Cleanup${NC}"
echo -e "${RED}========================================${NC}"
echo ""

echo -e "${YELLOW}WARNING: This will destroy all resources created by Terraform!${NC}"
echo -e "${YELLOW}This action cannot be undone!${NC}"
echo ""

read -p "Are you absolutely sure you want to destroy everything? (type 'yes' to confirm): " confirmation

if [ "$confirmation" != "yes" ]; then
    echo "Cleanup cancelled"
    exit 0
fi

echo ""
echo -e "${YELLOW}Starting cleanup process...${NC}"
echo ""

# Delete LoadBalancer services first to clean up AWS Load Balancers
echo "Deleting LoadBalancer services..."
kubectl delete svc --all -n ingress-nginx --grace-period=0 --force || true
kubectl delete svc --all -n monitoring --grace-period=0 --force || true
kubectl delete svc --all -n observability --grace-period=0 --force || true
kubectl delete svc --all -n logging --grace-period=0 --force || true
kubectl delete svc --all -n kubecost --grace-period=0 --force || true
kubectl delete svc --all -n vault --grace-period=0 --force || true

echo ""
echo "Waiting for load balancers to be cleaned up (30 seconds)..."
sleep 30

# Delete PersistentVolumeClaims
echo ""
echo "Deleting PersistentVolumeClaims..."
kubectl delete pvc --all --all-namespaces --grace-period=0 --force || true

echo ""
echo "Waiting for volumes to be cleaned up (20 seconds)..."
sleep 20

# Run Terraform destroy
echo ""
echo -e "${YELLOW}Running terraform destroy...${NC}"
terraform destroy -auto-approve

echo ""
echo -e "${RED}========================================${NC}"
echo -e "${RED}Cleanup Complete${NC}"
echo -e "${RED}========================================${NC}"
echo ""

echo "Please also check the AWS Console to ensure:"
echo "1. All EBS volumes are deleted"
echo "2. All Elastic Load Balancers are deleted"
echo "3. All security groups are deleted (except default)"
echo "4. CloudWatch log groups are deleted (if desired)"
echo "5. S3 buckets are emptied and deleted (if desired)"
