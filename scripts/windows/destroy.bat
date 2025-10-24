@echo off
REM AWS Microservices Platform Cleanup Script for Windows
REM ======================================================

setlocal enabledelayedexpansion

echo.
echo ========================================
echo AWS Microservices Platform Cleanup
echo ========================================
echo.

echo WARNING: This will destroy all resources created by Terraform!
echo This action cannot be undone!
echo.

set /p confirmation="Are you absolutely sure you want to destroy everything? (type 'yes' to confirm): "

if not "%confirmation%"=="yes" (
    echo Cleanup cancelled
    exit /b 0
)

echo.
echo Starting cleanup process...
echo.

REM Delete LoadBalancer services first to clean up AWS Load Balancers
echo Deleting LoadBalancer services...
kubectl delete svc --all -n ingress-nginx --grace-period=0 --force 2>nul
kubectl delete svc --all -n monitoring --grace-period=0 --force 2>nul
kubectl delete svc --all -n observability --grace-period=0 --force 2>nul
kubectl delete svc --all -n logging --grace-period=0 --force 2>nul
kubectl delete svc --all -n kubecost --grace-period=0 --force 2>nul
kubectl delete svc --all -n vault --grace-period=0 --force 2>nul

echo.
echo Waiting for load balancers to be cleaned up (30 seconds)...
timeout /t 30 /nobreak >nul

REM Delete PersistentVolumeClaims
echo.
echo Deleting PersistentVolumeClaims...
kubectl delete pvc --all --all-namespaces --grace-period=0 --force 2>nul

echo.
echo Waiting for volumes to be cleaned up (20 seconds)...
timeout /t 20 /nobreak >nul

REM Run Terraform destroy
echo.
echo Running terraform destroy...
terraform destroy -auto-approve

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo WARNING: Terraform destroy encountered errors
    echo Please check the output above and manually clean up any remaining resources
    echo.
)

echo.
echo ========================================
echo Cleanup Complete
echo ========================================
echo.

echo Please also check the AWS Console to ensure:
echo 1. All EBS volumes are deleted
echo 2. All Elastic Load Balancers are deleted
echo 3. All security groups are deleted (except default)
echo 4. CloudWatch log groups are deleted (if desired)
echo 5. S3 buckets are emptied and deleted (if desired)
echo.

endlocal
