@echo off
REM Get Service Endpoints Script for Windows
REM =========================================

setlocal enabledelayedexpansion

echo.
echo ========================================
echo Service Endpoints
echo ========================================
echo.

REM Get all LoadBalancer services
echo LoadBalancer Services:
echo.

REM Ingress NGINX
for /f "delims=" %%i in ('kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set INGRESS_LB=%%i
if not "%INGRESS_LB%"=="" (
    echo NGINX Ingress: http://%INGRESS_LB%
    echo   - User Service: http://%INGRESS_LB%/api/users
    echo   - Payment Service: http://%INGRESS_LB%/api/payments
    echo   - Credit Service: http://%INGRESS_LB%/api/credits
    echo   - Merchant Service: http://%INGRESS_LB%/api/merchants
) else (
    echo NGINX Ingress: Not ready yet
)
echo.

REM Grafana
for /f "delims=" %%i in ('kubectl get svc -n monitoring grafana -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set GRAFANA_LB=%%i
if not "%GRAFANA_LB%"=="" (
    echo Grafana: http://%GRAFANA_LB%
    echo   - Username: admin
    echo   - Password: admin
) else (
    echo Grafana: kubectl port-forward -n monitoring svc/grafana 3000:80
    echo   - Open: http://localhost:3000
)
echo.

REM Prometheus
echo Prometheus: kubectl port-forward -n monitoring svc/prometheus-server 9090:80
echo   - Open: http://localhost:9090
echo.

REM Jaeger
for /f "delims=" %%i in ('kubectl get svc -n observability jaeger-query -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set JAEGER_LB=%%i
if not "%JAEGER_LB%"=="" (
    echo Jaeger: http://%JAEGER_LB%:16686
) else (
    echo Jaeger: kubectl port-forward -n observability svc/jaeger-query 16686:16686
    echo   - Open: http://localhost:16686
)
echo.

REM Kibana
for /f "delims=" %%i in ('kubectl get svc -n logging kibana -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set KIBANA_LB=%%i
if not "%KIBANA_LB%"=="" (
    echo Kibana: http://%KIBANA_LB%:5601
) else (
    echo Kibana: kubectl port-forward -n logging svc/kibana 5601:5601
    echo   - Open: http://localhost:5601
)
echo.

REM Kubecost
for /f "delims=" %%i in ('kubectl get svc -n kubecost kubecost-cost-analyzer -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set KUBECOST_LB=%%i
if not "%KUBECOST_LB%"=="" (
    echo Kubecost: http://%KUBECOST_LB%:9090
) else (
    echo Kubecost: kubectl port-forward -n kubecost svc/kubecost-cost-analyzer 9090:9090
    echo   - Open: http://localhost:9090
)
echo.

REM Vault
for /f "delims=" %%i in ('kubectl get svc -n vault vault -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set VAULT_LB=%%i
if not "%VAULT_LB%"=="" (
    echo HashiCorp Vault: https://%VAULT_LB%:8200
) else (
    echo HashiCorp Vault: kubectl port-forward -n vault svc/vault 8200:8200
    echo   - Open: https://localhost:8200
)
echo.

REM Kiali (Istio)
echo Kiali (Istio Dashboard): kubectl port-forward -n istio-system svc/kiali 20001:20001
echo   - Open: http://localhost:20001
echo.

echo ========================================
echo Database Endpoints
echo ========================================
echo.

REM Get RDS endpoint
for /f "delims=" %%i in ('terraform output -raw rds_endpoint 2^>nul') do set RDS_ENDPOINT=%%i
if "%RDS_ENDPOINT%"=="" set RDS_ENDPOINT=Run: terraform output rds_endpoint
echo PostgreSQL (RDS): %RDS_ENDPOINT%
echo.

REM Get DocumentDB endpoint
for /f "delims=" %%i in ('terraform output -raw docdb_endpoint 2^>nul') do set DOCDB_ENDPOINT=%%i
if "%DOCDB_ENDPOINT%"=="" set DOCDB_ENDPOINT=Run: terraform output docdb_endpoint
echo DocumentDB (MongoDB): %DOCDB_ENDPOINT%
echo.

REM Get MSK endpoint
for /f "delims=" %%i in ('terraform output -raw msk_bootstrap_brokers 2^>nul') do set MSK_BROKERS=%%i
if "%MSK_BROKERS%"=="" set MSK_BROKERS=Run: terraform output msk_bootstrap_brokers
echo Kafka (MSK): %MSK_BROKERS%
echo.

echo ========================================
echo Quick Commands
echo ========================================
echo.
echo View all pods:
echo   kubectl get pods --all-namespaces
echo.
echo View microservices:
echo   kubectl get pods -n microservices
echo.
echo View logs:
echo   kubectl logs -n microservices ^<pod-name^> -f
echo.
echo View Istio mesh:
echo   kubectl get pods -n istio-system
echo.
echo View metrics:
echo   kubectl top nodes
echo   kubectl top pods -n microservices
echo.

endlocal
