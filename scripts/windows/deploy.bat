@echo off
REM AWS Microservices Platform Deployment Script for Windows
REM =========================================================

setlocal enabledelayedexpansion

echo.
echo ========================================
echo AWS Microservices Platform Deployment
echo ========================================
echo.

REM Check prerequisites
echo Checking prerequisites...

where terraform >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: terraform is required but not installed
    echo Please install from: https://www.terraform.io/downloads
    exit /b 1
)

where aws >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: aws cli is required but not installed
    echo Please install from: https://aws.amazon.com/cli/
    exit /b 1
)

where kubectl >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: kubectl is required but not installed
    echo Please install from: https://kubernetes.io/docs/tasks/tools/
    exit /b 1
)

where helm >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: helm is required but not installed
    echo Please install from: https://helm.sh/docs/intro/install/
    exit /b 1
)

echo [OK] All prerequisites met
echo.

REM Check if terraform.tfvars exists
if not exist terraform.tfvars (
    echo ERROR: terraform.tfvars not found!
    echo Please copy terraform.tfvars.example to terraform.tfvars and configure it:
    echo   copy terraform.tfvars.example terraform.tfvars
    exit /b 1
)

REM Initialize Terraform
echo Initializing Terraform...
terraform init
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Terraform initialization failed
    exit /b 1
)

REM Validate configuration
echo.
echo Validating Terraform configuration...
terraform validate
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Terraform validation failed
    exit /b 1
)

REM Plan
echo.
echo Creating Terraform plan...
terraform plan -out=tfplan
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Terraform plan failed
    exit /b 1
)

REM Ask for confirmation
echo.
set /p confirmation="Do you want to apply this plan? (yes/no): "
if not "%confirmation%"=="yes" (
    echo Deployment cancelled
    exit /b 0
)

REM Apply
echo.
echo Applying Terraform configuration...
echo This will take approximately 30-45 minutes
terraform apply tfplan
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Terraform apply failed
    exit /b 1
)

REM Get cluster name and region
echo.
echo Extracting cluster information...
for /f "delims=" %%i in ('terraform output -raw eks_cluster_name 2^>nul') do set CLUSTER_NAME=%%i
for /f "delims=" %%i in ('terraform output -raw aws_region 2^>nul') do set AWS_REGION=%%i

if "%AWS_REGION%"=="" set AWS_REGION=us-east-1

REM Configure kubectl
echo.
echo Configuring kubectl...
aws eks update-kubeconfig --region %AWS_REGION% --name %CLUSTER_NAME%
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Failed to configure kubectl
)

REM Wait for nodes to be ready
echo.
echo Waiting for nodes to be ready...
kubectl wait --for=condition=Ready nodes --all --timeout=300s
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Some nodes may not be ready yet
)

REM Display cluster info
echo.
echo ========================================
echo Deployment Complete!
echo ========================================
echo.
echo Cluster Information:
kubectl get nodes

echo.
echo Checking pod status...
kubectl get pods --all-namespaces

echo.
echo ========================================
echo Next steps:
echo ========================================
echo.
echo 1. Access Grafana:
echo    kubectl port-forward -n monitoring svc/grafana 3000:80
echo    Open http://localhost:3000 (admin/admin)
echo.
echo 2. Access Prometheus:
echo    kubectl port-forward -n monitoring svc/prometheus-server 9090:80
echo    Open http://localhost:9090
echo.
echo 3. Access Jaeger:
echo    kubectl port-forward -n observability svc/jaeger-query 16686:16686
echo    Open http://localhost:16686
echo.
echo 4. Access Kibana:
echo    kubectl port-forward -n logging svc/kibana 5601:5601
echo    Open http://localhost:5601
echo.
echo 5. Test the microservices:
echo    scripts\windows\test-services.bat
echo.
echo For more information, see README.md
echo.

endlocal
