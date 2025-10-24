#!/bin/bash
set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Testing Microservices${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Get Ingress endpoint
INGRESS_HOST=$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

if [ -z "$INGRESS_HOST" ]; then
    echo -e "${YELLOW}Warning: Ingress LoadBalancer not ready yet${NC}"
    echo "Waiting for LoadBalancer..."
    kubectl wait --for=condition=available --timeout=300s deployment/ingress-nginx-controller -n ingress-nginx || true
    INGRESS_HOST=$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
fi

echo "Ingress Host: $INGRESS_HOST"
echo ""

# Test health endpoint
echo -e "${YELLOW}Testing health endpoint...${NC}"
curl -s "http://$INGRESS_HOST/health" || echo "Health check endpoint not responding yet"
echo ""

# Test User Service
echo -e "${YELLOW}Testing User Service...${NC}"
echo "Creating a user:"
curl -X POST "http://$INGRESS_HOST/api/users" \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "email": "test@example.com",
    "firstName": "Test",
    "lastName": "User"
  }' || echo "User service not responding yet"
echo ""
echo ""

echo "Getting user list:"
curl -s "http://$INGRESS_HOST/api/users" || echo "User service not responding yet"
echo ""
echo ""

# Test Payment Service
echo -e "${YELLOW}Testing Payment Service...${NC}"
echo "Processing a payment:"
curl -X POST "http://$INGRESS_HOST/api/payments" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "user123",
    "amount": 100.50,
    "currency": "USD",
    "method": "credit_card"
  }' || echo "Payment service not responding yet"
echo ""
echo ""

# Test Credit Service
echo -e "${YELLOW}Testing Credit Service...${NC}"
echo "Checking credit score:"
curl -s "http://$INGRESS_HOST/api/credits/check?userId=user123" || echo "Credit service not responding yet"
echo ""
echo ""

# Test Merchant Service
echo -e "${YELLOW}Testing Merchant Service...${NC}"
echo "Getting merchant info:"
curl -s "http://$INGRESS_HOST/api/merchants/merchant123" || echo "Merchant service not responding yet"
echo ""
echo ""

# Check pod status
echo -e "${YELLOW}Checking microservices pod status:${NC}"
kubectl get pods -n microservices
echo ""

# Check service endpoints
echo -e "${YELLOW}Service endpoints:${NC}"
kubectl get svc -n microservices
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Load Testing${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

echo "Running basic load test (100 requests)..."
echo "Target: http://$INGRESS_HOST/api/users"

for i in {1..100}; do
  curl -s -o /dev/null -w "%{http_code}" "http://$INGRESS_HOST/api/users" &
  if [ $((i % 10)) -eq 0 ]; then
    echo "Sent $i requests..."
    wait
  fi
done
wait

echo ""
echo -e "${GREEN}Load test complete!${NC}"
echo ""

echo -e "${YELLOW}View metrics in:${NC}"
echo "- Grafana: kubectl port-forward -n monitoring svc/grafana 3000:80"
echo "- Prometheus: kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
echo "- Jaeger: kubectl port-forward -n observability svc/jaeger-query 16686:16686"
