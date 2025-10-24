#!/bin/bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Service Endpoints${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Get all LoadBalancer services
echo -e "${BLUE}LoadBalancer Services:${NC}"
echo ""

# Ingress NGINX
INGRESS_LB=$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$INGRESS_LB" ]; then
    echo -e "${YELLOW}NGINX Ingress:${NC} http://$INGRESS_LB"
    echo "  - User Service: http://$INGRESS_LB/api/users"
    echo "  - Payment Service: http://$INGRESS_LB/api/payments"
    echo "  - Credit Service: http://$INGRESS_LB/api/credits"
    echo "  - Merchant Service: http://$INGRESS_LB/api/merchants"
else
    echo -e "${YELLOW}NGINX Ingress:${NC} Not ready yet"
fi
echo ""

# Grafana
GRAFANA_LB=$(kubectl get svc -n monitoring grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$GRAFANA_LB" ]; then
    echo -e "${YELLOW}Grafana:${NC} http://$GRAFANA_LB"
    echo "  - Username: admin"
    echo "  - Password: admin"
else
    echo -e "${YELLOW}Grafana:${NC} kubectl port-forward -n monitoring svc/grafana 3000:80"
fi
echo ""

# Prometheus
echo -e "${YELLOW}Prometheus:${NC} kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
echo "  - Open: http://localhost:9090"
echo ""

# Jaeger
JAEGER_LB=$(kubectl get svc -n observability jaeger-query -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$JAEGER_LB" ]; then
    echo -e "${YELLOW}Jaeger:${NC} http://$JAEGER_LB:16686"
else
    echo -e "${YELLOW}Jaeger:${NC} kubectl port-forward -n observability svc/jaeger-query 16686:16686"
    echo "  - Open: http://localhost:16686"
fi
echo ""

# Kibana
KIBANA_LB=$(kubectl get svc -n logging kibana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$KIBANA_LB" ]; then
    echo -e "${YELLOW}Kibana:${NC} http://$KIBANA_LB:5601"
else
    echo -e "${YELLOW}Kibana:${NC} kubectl port-forward -n logging svc/kibana 5601:5601"
    echo "  - Open: http://localhost:5601"
fi
echo ""

# Kubecost
KUBECOST_LB=$(kubectl get svc -n kubecost kubecost-cost-analyzer -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$KUBECOST_LB" ]; then
    echo -e "${YELLOW}Kubecost:${NC} http://$KUBECOST_LB:9090"
else
    echo -e "${YELLOW}Kubecost:${NC} kubectl port-forward -n kubecost svc/kubecost-cost-analyzer 9090:9090"
    echo "  - Open: http://localhost:9090"
fi
echo ""

# Vault
VAULT_LB=$(kubectl get svc -n vault vault -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ ! -z "$VAULT_LB" ]; then
    echo -e "${YELLOW}HashiCorp Vault:${NC} https://$VAULT_LB:8200"
else
    echo -e "${YELLOW}HashiCorp Vault:${NC} kubectl port-forward -n vault svc/vault 8200:8200"
    echo "  - Open: https://localhost:8200"
fi
echo ""

# Kiali (Istio)
echo -e "${YELLOW}Kiali (Istio Dashboard):${NC} kubectl port-forward -n istio-system svc/kiali 20001:20001"
echo "  - Open: http://localhost:20001"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Database Endpoints${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Get RDS endpoint
RDS_ENDPOINT=$(terraform output -raw rds_endpoint 2>/dev/null || echo "Run terraform output rds_endpoint")
echo -e "${YELLOW}PostgreSQL (RDS):${NC} $RDS_ENDPOINT"
echo ""

# Get DocumentDB endpoint
DOCDB_ENDPOINT=$(terraform output -raw docdb_endpoint 2>/dev/null || echo "Run terraform output docdb_endpoint")
echo -e "${YELLOW}DocumentDB (MongoDB):${NC} $DOCDB_ENDPOINT"
echo ""

# Get MSK endpoint
MSK_BROKERS=$(terraform output -raw msk_bootstrap_brokers 2>/dev/null || echo "Run terraform output msk_bootstrap_brokers")
echo -e "${YELLOW}Kafka (MSK):${NC} $MSK_BROKERS"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Quick Commands${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

echo "View all pods:"
echo "  kubectl get pods --all-namespaces"
echo ""

echo "View microservices:"
echo "  kubectl get pods -n microservices"
echo ""

echo "View logs:"
echo "  kubectl logs -n microservices <pod-name> -f"
echo ""

echo "View Istio mesh:"
echo "  kubectl get pods -n istio-system"
echo ""

echo "View metrics:"
echo "  kubectl top nodes"
echo "  kubectl top pods -n microservices"
echo ""
