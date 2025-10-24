@echo off
REM Test Microservices Script for Windows
REM ======================================

setlocal enabledelayedexpansion

echo.
echo ========================================
echo Testing Microservices
echo ========================================
echo.

REM Get Ingress endpoint
echo Getting Ingress endpoint...
for /f "delims=" %%i in ('kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set INGRESS_HOST=%%i

if "%INGRESS_HOST%"=="" (
    echo WARNING: Ingress LoadBalancer not ready yet
    echo Waiting for LoadBalancer...
    timeout /t 30 /nobreak >nul
    for /f "delims=" %%i in ('kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath^="{.status.loadBalancer.ingress[0].hostname}" 2^>nul') do set INGRESS_HOST=%%i
)

if "%INGRESS_HOST%"=="" (
    echo ERROR: Could not get Ingress endpoint
    echo Please check if the ingress controller is running:
    echo   kubectl get pods -n ingress-nginx
    exit /b 1
)

echo Ingress Host: %INGRESS_HOST%
echo.

REM Test health endpoint
echo Testing health endpoint...
curl -s "http://%INGRESS_HOST%/health" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Health check endpoint not responding yet
)
echo.
echo.

REM Test User Service
echo ========================================
echo Testing User Service...
echo ========================================
echo Creating a user:
curl -X POST "http://%INGRESS_HOST%/api/users" ^
  -H "Content-Type: application/json" ^
  -d "{\"username\":\"testuser\",\"email\":\"test@example.com\",\"firstName\":\"Test\",\"lastName\":\"User\"}" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo User service not responding yet
)
echo.
echo.

echo Getting user list:
curl -s "http://%INGRESS_HOST%/api/users" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo User service not responding yet
)
echo.
echo.

REM Test Payment Service
echo ========================================
echo Testing Payment Service...
echo ========================================
echo Processing a payment:
curl -X POST "http://%INGRESS_HOST%/api/payments" ^
  -H "Content-Type: application/json" ^
  -d "{\"userId\":\"user123\",\"amount\":100.50,\"currency\":\"USD\",\"method\":\"credit_card\"}" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Payment service not responding yet
)
echo.
echo.

REM Test Credit Service
echo ========================================
echo Testing Credit Service...
echo ========================================
echo Checking credit score:
curl -s "http://%INGRESS_HOST%/api/credits/check?userId=user123" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Credit service not responding yet
)
echo.
echo.

REM Test Merchant Service
echo ========================================
echo Testing Merchant Service...
echo ========================================
echo Getting merchant info:
curl -s "http://%INGRESS_HOST%/api/merchants/merchant123" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Merchant service not responding yet
)
echo.
echo.

REM Check pod status
echo ========================================
echo Checking microservices pod status:
echo ========================================
kubectl get pods -n microservices
echo.

REM Check service endpoints
echo ========================================
echo Service endpoints:
echo ========================================
kubectl get svc -n microservices
echo.

echo ========================================
echo Load Testing
echo ========================================
echo.

echo Running basic load test (100 requests)...
echo Target: http://%INGRESS_HOST%/api/users

for /l %%i in (1,1,100) do (
    start /b curl -s -o nul -w "%%{http_code}" "http://%INGRESS_HOST%/api/users" 2>nul
    if %%i==10 echo Sent 10 requests...
    if %%i==20 echo Sent 20 requests...
    if %%i==30 echo Sent 30 requests...
    if %%i==40 echo Sent 40 requests...
    if %%i==50 echo Sent 50 requests...
    if %%i==60 echo Sent 60 requests...
    if %%i==70 echo Sent 70 requests...
    if %%i==80 echo Sent 80 requests...
    if %%i==90 echo Sent 90 requests...
    if %%i==100 echo Sent 100 requests...
)

timeout /t 5 /nobreak >nul

echo.
echo Load test complete!
echo.

echo ========================================
echo View metrics in:
echo ========================================
echo - Grafana: kubectl port-forward -n monitoring svc/grafana 3000:80
echo - Prometheus: kubectl port-forward -n monitoring svc/prometheus-server 9090:80
echo - Jaeger: kubectl port-forward -n observability svc/jaeger-query 16686:16686
echo.

endlocal
