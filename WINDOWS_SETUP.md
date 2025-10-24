# Windows Setup and Compatibility Guide

## Overview

This guide helps you run the AWS Microservices Platform Terraform project on Windows.

---

## 📋 Windows-Specific Files

The project now includes Windows batch scripts in `scripts/windows/`:

| Windows Script | Linux Equivalent | Description |
|---------------|------------------|-------------|
| `deploy.bat` | `deploy.sh` | Deploy infrastructure |
| `test-services.bat` | `test-services.sh` | Test microservices |
| `get-endpoints.bat` | `get-endpoints.sh` | List service endpoints |
| `destroy.bat` | `destroy.sh` | Clean up resources |

---

## 🛠️ Prerequisites for Windows

### Required Software

1. **Terraform** >= 1.5.0
   - Download: https://www.terraform.io/downloads
   - Install using Chocolatey: `choco install terraform`
   - Or use: https://developer.hashicorp.com/terraform/install

2. **AWS CLI** >= 2.x
   - Download: https://aws.amazon.com/cli/
   - MSI Installer: https://awscli.amazonaws.com/AWSCLIV2.msi
   - Verify: `aws --version`

3. **kubectl** >= 1.28
   - Download: https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/
   - Using Chocolatey: `choco install kubernetes-cli`
   - Direct download: https://dl.k8s.io/release/v1.28.0/bin/windows/amd64/kubectl.exe
   - Verify: `kubectl version --client`

4. **Helm** >= 3.12
   - Download: https://helm.sh/docs/intro/install/
   - Using Chocolatey: `choco install kubernetes-helm`
   - Direct download: https://get.helm.sh/helm-v3.12.0-windows-amd64.zip
   - Verify: `helm version`

5. **curl** (for testing)
   - Built-in on Windows 10/11
   - Or install: `choco install curl`
   - Verify: `curl --version`

6. **Git for Windows** (optional, for version control)
   - Download: https://git-scm.com/download/win
   - Verify: `git --version`

### Installation Using Chocolatey (Recommended)

```powershell
# Open PowerShell as Administrator

# Install Chocolatey if not already installed
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install all required tools
choco install terraform -y
choco install awscli -y
choco install kubernetes-cli -y
choco install kubernetes-helm -y
choco install curl -y
choco install git -y

# Verify installations
terraform version
aws --version
kubectl version --client
helm version
curl --version
```

---

## ⚙️ Windows-Specific Configuration

### 1. AWS Credentials Setup

**Option A: Using AWS CLI (Recommended)**
```cmd
aws configure
```

Enter:
- AWS Access Key ID
- AWS Secret Access Key
- Default region (e.g., us-east-1)
- Default output format (json)

**Option B: Environment Variables**
```cmd
setx AWS_ACCESS_KEY_ID "your-access-key"
setx AWS_SECRET_ACCESS_KEY "your-secret-key"
setx AWS_DEFAULT_REGION "us-east-1"
```

**Option C: Using AWS CLI Profile**
```cmd
REM Create a named profile
aws configure --profile microservices

REM Use the profile
set AWS_PROFILE=microservices
```

### 2. Path Configuration

Ensure all tools are in your PATH:

```cmd
REM Check PATH
echo %PATH%

REM If needed, add to PATH (PowerShell as Admin)
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\path\to\terraform", "Machine")
```

### 3. Line Endings Configuration

If you clone the repository using Git:

```cmd
REM Configure Git to handle line endings
git config --global core.autocrlf true
```

---

## 🚀 Quick Start on Windows

### Step 1: Extract the Archive

```cmd
REM Using built-in Windows extraction
tar -xzf terraform-aws-microservices-platform.tar.gz

REM Or right-click and "Extract All" in Windows Explorer

cd terraform-aws-microservices-platform
```

### Step 2: Configure Variables

```cmd
REM Copy example configuration
copy terraform.tfvars.example terraform.tfvars

REM Edit with your preferred editor
notepad terraform.tfvars
REM Or use: code terraform.tfvars (VS Code)
REM Or use: vim terraform.tfvars (if you have vim)
```

Update these values:
```hcl
domain_name = "yourdomain.com"
aws_region = "us-east-1"
project_name = "microservices-platform"
```

### Step 3: Deploy Infrastructure

```cmd
REM Navigate to scripts\windows
cd scripts\windows

REM Run deployment
deploy.bat

REM Or from project root
scripts\windows\deploy.bat
```

### Step 4: Test Services

```cmd
REM Test all microservices
scripts\windows\test-services.bat

REM Get all endpoints
scripts\windows\get-endpoints.bat
```

---

## 📝 Windows-Specific Commands

### Terraform Commands
```cmd
REM Initialize
terraform init

REM Plan
terraform plan

REM Apply
terraform apply

REM Destroy
terraform destroy

REM Show outputs
terraform output

REM Get specific output
terraform output -raw eks_cluster_name
```

### kubectl Commands
```cmd
REM Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name microservices-eks-cluster

REM Get nodes
kubectl get nodes

REM Get all pods
kubectl get pods --all-namespaces

REM Get pods in specific namespace
kubectl get pods -n microservices

REM View logs
kubectl logs -n microservices <pod-name>

REM Follow logs
kubectl logs -f -n microservices <pod-name>

REM Port forwarding (keep terminal open)
kubectl port-forward -n monitoring svc/grafana 3000:80
```

### Testing with curl
```cmd
REM Get ingress endpoint
kubectl get svc -n ingress-nginx ingress-nginx-controller

REM Test endpoint
curl http://<ingress-endpoint>/health

REM POST request
curl -X POST http://<ingress-endpoint>/api/users ^
  -H "Content-Type: application/json" ^
  -d "{\"username\":\"test\",\"email\":\"test@example.com\"}"
```

---

## 🔧 Troubleshooting Windows Issues

### Issue 1: Command Not Found

**Problem**: `'terraform' is not recognized as an internal or external command`

**Solution**:
```cmd
REM Verify installation
where terraform

REM If not found, reinstall or add to PATH
REM For PowerShell (as Administrator):
$env:Path += ";C:\path\to\terraform"
[Environment]::SetEnvironmentVariable("Path", $env:Path, "Machine")
```

### Issue 2: AWS Credentials Not Found

**Problem**: `Unable to locate credentials`

**Solution**:
```cmd
REM Verify AWS CLI configuration
aws configure list

REM Reconfigure if needed
aws configure

REM Test credentials
aws sts get-caller-identity
```

### Issue 3: kubectl Cannot Connect

**Problem**: `The connection to the server localhost:8080 was refused`

**Solution**:
```cmd
REM Update kubeconfig
aws eks update-kubeconfig --region us-east-1 --name microservices-eks-cluster

REM Verify config
kubectl config view

REM Check current context
kubectl config current-context
```

### Issue 4: Port Already in Use

**Problem**: Port forwarding fails with "bind: address already in use"

**Solution**:
```cmd
REM Find process using port
netstat -ano | findstr :3000

REM Kill process (replace PID with actual process ID)
taskkill /PID <PID> /F

REM Or use different port
kubectl port-forward -n monitoring svc/grafana 3001:80
```

### Issue 5: Terraform Backend Error

**Problem**: Error acquiring state lock

**Solution**:
```cmd
REM Force unlock (use with caution)
terraform force-unlock <LOCK_ID>

REM Or disable locking temporarily
terraform apply -lock=false
```

### Issue 6: Line Ending Issues

**Problem**: Scripts have wrong line endings (^M characters)

**Solution**:
```cmd
REM Convert line endings (if you have dos2unix)
dos2unix scripts\windows\*.bat

REM Or configure Git
git config --global core.autocrlf true

REM Or use PowerShell to convert
(Get-Content file.bat) | Set-Content file.bat
```

### Issue 7: Permission Denied

**Problem**: Access denied errors

**Solution**:
```cmd
REM Run Command Prompt as Administrator
REM Right-click Command Prompt → Run as administrator

REM Or run PowerShell as Administrator
REM Right-click PowerShell → Run as administrator
```

---

## 💡 Windows Best Practices

### Use PowerShell for Better Experience

PowerShell provides better scripting capabilities:

```powershell
# Navigate to project
cd C:\path\to\terraform-aws-microservices-platform

# Run Terraform
terraform init
terraform apply

# Better output formatting
kubectl get pods --all-namespaces | Format-Table
```

### Use Windows Terminal

Windows Terminal provides better terminal experience:
- Download from Microsoft Store
- Supports multiple tabs
- Better rendering
- Customizable

### Set Up Aliases

Create PowerShell profile with aliases:

```powershell
# Create/edit profile
notepad $PROFILE

# Add aliases
Set-Alias k kubectl
Set-Alias tf terraform

function Get-Pods { kubectl get pods --all-namespaces }
Set-Alias pods Get-Pods
```

---

## 🔄 Alternative Methods

### Using Windows Subsystem for Linux (WSL2)

If you prefer Linux commands:

```powershell
# Install WSL2
wsl --install

# Or install specific distribution
wsl --install -d Ubuntu

# Switch to WSL
wsl

# Now you can use Linux scripts
cd /mnt/c/path/to/terraform-aws-microservices-platform
./scripts/deploy.sh
```

### Using Git Bash

Git Bash provides Linux-like terminal:

```bash
# Use Linux scripts in Git Bash
./scripts/deploy.sh
./scripts/test-services.sh
```

---

## 📁 File Structure for Windows

```
terraform-aws-microservices-platform\
├── scripts\
│   ├── windows\              # Windows batch scripts
│   │   ├── deploy.bat
│   │   ├── test-services.bat
│   │   ├── get-endpoints.bat
│   │   └── destroy.bat
│   │
│   └── (original Linux scripts)
│       ├── deploy.sh
│       ├── test-services.sh
│       ├── get-endpoints.sh
│       └── destroy.sh
│
├── *.tf                      # Terraform files (work on both)
├── terraform.tfvars.example  # Configuration template
└── README.md                 # Documentation
```

---

## ⚡ Performance Tips for Windows

1. **Use SSD**: Store project on SSD for faster Terraform operations
2. **Disable Antivirus Scanning**: Exclude project directory from real-time scanning
3. **Use Native Windows Tools**: Avoid mixing WSL and native Windows tools
4. **Close Unnecessary Apps**: Free up system resources during deployment
5. **Use Latest Windows**: Windows 10/11 have better performance

---

## 🎯 Recommended Windows Setup

### Minimal Setup
```
- Windows 10/11 (64-bit)
- 8 GB RAM
- 20 GB free disk space
- Administrator access
```

### Recommended Setup
```
- Windows 11 (64-bit)
- 16 GB RAM
- 50 GB free disk space (SSD)
- Administrator access
- Windows Terminal
- VS Code (for editing)
```

---

## 📚 Additional Resources for Windows Users

### Documentation
- [Terraform on Windows](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli#windows)
- [AWS CLI on Windows](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2-windows.html)
- [kubectl on Windows](https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/)
- [Helm on Windows](https://helm.sh/docs/intro/install/#windows)

### Tools
- [Windows Terminal](https://aka.ms/terminal)
- [VS Code](https://code.visualstudio.com/)
- [Git for Windows](https://git-scm.com/download/win)
- [Chocolatey Package Manager](https://chocolatey.org/)

---

## 🆘 Getting Help

If you encounter issues on Windows:

1. Check Windows Event Viewer for system errors
2. Review command output carefully
3. Ensure all prerequisites are installed correctly
4. Verify AWS credentials
5. Check Windows Firewall settings
6. Try running as Administrator
7. Consider using WSL2 if native Windows has issues

---

## ✅ Verification Checklist

Before deploying, verify:

- [ ] All prerequisites installed and in PATH
- [ ] AWS credentials configured
- [ ] terraform.tfvars created and configured
- [ ] Running with appropriate permissions
- [ ] Sufficient disk space available
- [ ] Internet connection stable
- [ ] Windows Firewall allows outbound connections

---

## 🎉 You're Ready!

With Windows batch scripts and this guide, you can now:
- ✅ Deploy infrastructure from Windows
- ✅ Test microservices from Windows
- ✅ Access all monitoring tools
- ✅ Manage the complete lifecycle

Use the batch scripts in `scripts\windows\` directory for all operations!
