# AWS Microservices Platform Deployment Script for Windows (PowerShell)
# ========================================================================

param(
    [switch]$SkipConfirmation
)

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "AWS Microservices Platform Deployment" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Check prerequisites
Write-Host "Checking prerequisites..." -ForegroundColor Yellow

$prerequisites = @{
    "terraform" = "https://www.terraform.io/downloads"
    "aws" = "https://aws.amazon.com/cli/"
    "kubectl" = "https://kubernetes.io/docs/tasks/tools/"
    "helm" = "https://helm.sh/docs/intro/install/"
}

$allPrerequisitesMet = $true

foreach ($tool in $prerequisites.Keys) {
    if (Get-Command $tool -ErrorAction SilentlyContinue) {
        Write-Host "[OK] $tool is installed" -ForegroundColor Green
    } else {
        Write-Host "[ERROR] $tool is not installed" -ForegroundColor Red
        Write-Host "   Please install from: $($prerequisites[$tool])" -ForegroundColor Yellow
        $allPrerequisitesMet = $false
    }
}

if (-not $allPrerequisitesMet) {
    Write-Host ""
    Write-Host "Please install missing prerequisites and try again" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Check if terraform.tfvars exists
if (-not (Test-Path "terraform.tfvars")) {
    Write-Host "ERROR: terraform.tfvars not found!" -ForegroundColor Red
    Write-Host "Please copy terraform.tfvars.example to terraform.tfvars and configure it:" -ForegroundColor Yellow
    Write-Host "  copy terraform.tfvars.example terraform.tfvars" -ForegroundColor Yellow
    exit 1
}

# Initialize Terraform
Write-Host "Initializing Terraform..." -ForegroundColor Yellow
terraform init
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Terraform initialization failed" -ForegroundColor Red
    exit 1
}

# Validate configuration
Write-Host ""
Write-Host "Validating Terraform configuration..." -ForegroundColor Yellow
terraform validate
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Terraform validation failed" -ForegroundColor Red
    exit 1
}

# Plan
Write-Host ""
Write-Host "Creating Terraform plan..." -ForegroundColor Yellow
terraform plan -out=tfplan
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Terraform plan failed" -ForegroundColor Red
    exit 1
}

# Ask for confirmation
if (-not $SkipConfirmation) {
    Write-Host ""
    $confirmation = Read-Host "Do you want to apply this plan? (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Host "Deployment cancelled" -ForegroundColor Yellow
        exit 0
    }
}

# Apply
Write-Host ""
Write-Host "Applying Terraform configuration..." -ForegroundColor Green
Write-Host "This will take approximately 30-45 minutes" -ForegroundColor Yellow
terraform apply tfplan
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Terraform apply failed" -ForegroundColor Red
    exit 1
}

# Get cluster name and region
Write-Host ""
Write-Host "Extracting cluster information..." -ForegroundColor Yellow
$clusterName = terraform output -raw eks_cluster_name 2>$null
$awsRegion = terraform output -raw aws_region 2>$null

if ([string]::IsNullOrEmpty($awsRegion)) {
    $awsRegion = "us-east-1"
}

# Configure kubectl
Write-Host ""
Write-Host "Configuring kubectl..." -ForegroundColor Yellow
aws eks update-kubeconfig --region $awsRegion --name $clusterName
if ($LASTEXITCODE -ne 0) {
    Write-Host "WARNING: Failed to configure kubectl" -ForegroundColor Yellow
}

# Wait for nodes to be ready
Write-Host ""
Write-Host "Waiting for nodes to be ready..." -ForegroundColor Yellow
kubectl wait --for=condition=Ready nodes --all --timeout=300s
if ($LASTEXITCODE -ne 0) {
    Write-Host "WARNING: Some nodes may not be ready yet" -ForegroundColor Yellow
}

# Display cluster info
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

Write-Host "Cluster Information:" -ForegroundColor Cyan
kubectl get nodes

Write-Host ""
Write-Host "Checking pod status..." -ForegroundColor Yellow
kubectl get pods --all-namespaces

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Access Grafana:" -ForegroundColor Yellow
Write-Host "   kubectl port-forward -n monitoring svc/grafana 3000:80"
Write-Host "   Open http://localhost:3000 (admin/admin)"
Write-Host ""
Write-Host "2. Access Prometheus:" -ForegroundColor Yellow
Write-Host "   kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
Write-Host "   Open http://localhost:9090"
Write-Host ""
Write-Host "3. Access Jaeger:" -ForegroundColor Yellow
Write-Host "   kubectl port-forward -n observability svc/jaeger-query 16686:16686"
Write-Host "   Open http://localhost:16686"
Write-Host ""
Write-Host "4. Access Kibana:" -ForegroundColor Yellow
Write-Host "   kubectl port-forward -n logging svc/kibana 5601:5601"
Write-Host "   Open http://localhost:5601"
Write-Host ""
Write-Host "5. Test the microservices:" -ForegroundColor Yellow
Write-Host "   .\scripts\windows\test-services.bat"
Write-Host "   Or: .\scripts\windows\test-services.ps1"
Write-Host ""
Write-Host "For more information, see README.md" -ForegroundColor Cyan
Write-Host ""
