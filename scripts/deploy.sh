#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}AWS Microservices Platform Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

command -v terraform >/dev/null 2>&1 || { echo -e "${RED}terraform is required but not installed${NC}"; exit 1; }
command -v aws >/dev/null 2>&1 || { echo -e "${RED}aws cli is required but not installed${NC}"; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo -e "${RED}kubectl is required but not installed${NC}"; exit 1; }
command -v helm >/dev/null 2>&1 || { echo -e "${RED}helm is required but not installed${NC}"; exit 1; }

echo -e "${GREEN}✓ All prerequisites met${NC}"
echo ""

# Check if terraform.tfvars exists
if [ ! -f terraform.tfvars ]; then
    echo -e "${RED}terraform.tfvars not found!${NC}"
    echo "Please copy terraform.tfvars.example to terraform.tfvars and configure it:"
    echo "  cp terraform.tfvars.example terraform.tfvars"
    exit 1
fi

# Initialize Terraform
echo -e "${YELLOW}Initializing Terraform...${NC}"
terraform init

# Validate configuration
echo -e "${YELLOW}Validating Terraform configuration...${NC}"
terraform validate

# Plan
echo ""
echo -e "${YELLOW}Creating Terraform plan...${NC}"
terraform plan -out=tfplan

# Ask for confirmation
echo ""
read -p "Do you want to apply this plan? (yes/no): " confirmation
if [ "$confirmation" != "yes" ]; then
    echo -e "${RED}Deployment cancelled${NC}"
    exit 0
fi

# Apply
echo ""
echo -e "${GREEN}Applying Terraform configuration...${NC}"
echo -e "${YELLOW}This will take approximately 30-45 minutes${NC}"
terraform apply tfplan

# Get cluster name
CLUSTER_NAME=$(terraform output -raw eks_cluster_name)
AWS_REGION=$(terraform output -raw aws_region || echo "us-east-1")

# Configure kubectl
echo ""
echo -e "${GREEN}Configuring kubectl...${NC}"
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

# Wait for nodes to be ready
echo -e "${YELLOW}Waiting for nodes to be ready...${NC}"
kubectl wait --for=condition=Ready nodes --all --timeout=300s

# Display cluster info
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cluster Information:${NC}"
kubectl get nodes
echo ""

echo -e "${YELLOW}Checking pod status...${NC}"
kubectl get pods --all-namespaces

echo ""
echo -e "${GREEN}Next steps:${NC}"
echo "1. Access Grafana:"
echo "   kubectl port-forward -n monitoring svc/grafana 3000:80"
echo "   Open http://localhost:3000 (admin/admin)"
echo ""
echo "2. Access Prometheus:"
echo "   kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
echo "   Open http://localhost:9090"
echo ""
echo "3. Access Jaeger:"
echo "   kubectl port-forward -n observability svc/jaeger-query 16686:16686"
echo "   Open http://localhost:16686"
echo ""
echo "4. Access Kibana:"
echo "   kubectl port-forward -n logging svc/kibana 5601:5601"
echo "   Open http://localhost:5601"
echo ""
echo "5. Test the microservices:"
echo "   ./scripts/test-services.sh"
echo ""
echo -e "${GREEN}For more information, see README.md${NC}"
