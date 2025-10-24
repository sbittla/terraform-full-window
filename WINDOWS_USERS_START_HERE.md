# 🪟 Windows Users - Start Here!

## ✅ **Windows Support Added!**

Your Terraform project now includes **full Windows compatibility** with batch scripts and PowerShell scripts for all operations.

---

## 📦 **What's New for Windows**

### Windows Scripts Added

Located in `scripts\windows\`:

| Script | Type | Description |
|--------|------|-------------|
| **deploy.bat** | Batch | Deploy infrastructure |
| **deploy.ps1** | PowerShell | Deploy (with colors) |
| **test-services.bat** | Batch | Test microservices |
| **get-endpoints.bat** | Batch | List all endpoints |
| **destroy.bat** | Batch | Cleanup resources |

### Documentation Added

| File | Description |
|------|-------------|
| **WINDOWS_SETUP.md** | Complete Windows setup guide |
| **WINDOWS_QUICK_REFERENCE.md** | Quick command reference |

---

## 🚀 **Quick Start for Windows**

### Step 1: Install Prerequisites

**Option A: Using Chocolatey (Recommended)**

Open PowerShell as Administrator:

```powershell
# Install Chocolatey
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install all tools
choco install terraform awscli kubernetes-cli kubernetes-helm curl -y
```

**Option B: Manual Installation**

Download and install each tool:
- [Terraform](https://www.terraform.io/downloads) >= 1.5.0
- [AWS CLI](https://aws.amazon.com/cli/) >= 2.x
- [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/) >= 1.28
- [Helm](https://helm.sh/docs/intro/install/) >= 3.12

### Step 2: Extract Project

```cmd
REM Extract archive
tar -xzf terraform-aws-microservices-platform.tar.gz

REM Navigate to project
cd terraform-aws-microservices-platform
```

### Step 3: Configure AWS

```cmd
REM Configure AWS credentials
aws configure

REM Enter:
REM - AWS Access Key ID
REM - AWS Secret Access Key
REM - Default region: us-east-1
REM - Default output format: json
```

### Step 4: Configure Project

```cmd
REM Copy example configuration
copy terraform.tfvars.example terraform.tfvars

REM Edit configuration
notepad terraform.tfvars
```

Update these values:
```hcl
domain_name = "yourdomain.com"
aws_region = "us-east-1"
project_name = "microservices-platform"
```

### Step 5: Deploy!

**Using Batch Script:**
```cmd
scripts\windows\deploy.bat
```

**Using PowerShell:**
```powershell
.\scripts\windows\deploy.ps1
```

**Using Terraform Directly:**
```cmd
terraform init
terraform plan
terraform apply
```

---

## 🎯 **Windows-Specific Commands**

### Deploy Infrastructure
```cmd
scripts\windows\deploy.bat
```

### Test Services
```cmd
scripts\windows\test-services.bat
```

### Get All Endpoints
```cmd
scripts\windows\get-endpoints.bat
```

### Destroy Resources
```cmd
scripts\windows\destroy.bat
```

### Access Monitoring Tools

```cmd
REM Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80
REM Open: http://localhost:3000 (admin/admin)

REM Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80
REM Open: http://localhost:9090

REM Jaeger
kubectl port-forward -n observability svc/jaeger-query 16686:16686
REM Open: http://localhost:16686

REM Kibana
kubectl port-forward -n logging svc/kibana 5601:5601
REM Open: http://localhost:5601
```

---

## 📚 **Windows Documentation**

### Quick Reference
See **WINDOWS_QUICK_REFERENCE.md** for:
- Common kubectl commands
- Terraform commands
- AWS CLI commands
- Troubleshooting commands
- Monitoring access
- Quick checks

### Complete Setup Guide
See **WINDOWS_SETUP.md** for:
- Detailed prerequisites
- Installation instructions
- Configuration steps
- Troubleshooting guide
- Best practices
- Alternative methods (WSL2, Git Bash)

---

## 🔧 **Compatibility Notes**

### Line Endings
- All batch files use Windows (CRLF) line endings
- Linux scripts (.sh) remain unchanged
- Use either set based on your preference

### Paths
- Windows scripts use backslash: `scripts\windows\deploy.bat`
- Can also use forward slash: `scripts/windows/deploy.bat`
- Tab completion works in Command Prompt and PowerShell

### Commands
All commands tested on:
- ✅ Windows 10 (Build 19041+)
- ✅ Windows 11
- ✅ Command Prompt
- ✅ PowerShell 5.1+
- ✅ PowerShell 7+
- ✅ Windows Terminal

---

## 💡 **Pro Tips for Windows**

### 1. Use Windows Terminal
Download from Microsoft Store for better experience:
- Multiple tabs
- Better rendering
- Customizable

### 2. Use PowerShell
PowerShell offers better features than Command Prompt:
```powershell
# Navigate to project
cd C:\path\to\terraform-aws-microservices-platform

# Run scripts
.\scripts\windows\deploy.ps1

# Better formatting
kubectl get pods --all-namespaces | Format-Table
```

### 3. Create Aliases
Add to PowerShell profile (`notepad $PROFILE`):
```powershell
Set-Alias k kubectl
Set-Alias tf terraform

function Get-Pods { kubectl get pods --all-namespaces }
Set-Alias pods Get-Pods
```

### 4. Use WSL2 (Optional)
If you prefer Linux commands:
```powershell
# Install WSL2
wsl --install

# Use Linux scripts
wsl
cd /mnt/c/path/to/project
./scripts/deploy.sh
```

---

## 🐛 **Common Windows Issues**

### Issue: Command not found
```cmd
REM Check if tool is in PATH
where terraform
where aws
where kubectl

REM Add to PATH if needed (PowerShell as Admin)
$env:Path += ";C:\path\to\tool"
```

### Issue: AWS credentials not found
```cmd
REM Reconfigure AWS
aws configure

REM Verify
aws sts get-caller-identity
```

### Issue: kubectl can't connect
```cmd
REM Update kubeconfig
aws eks update-kubeconfig --region us-east-1 --name microservices-eks-cluster

REM Verify
kubectl config view
```

### Issue: Port already in use
```cmd
REM Find process using port
netstat -ano | findstr :3000

REM Kill process
taskkill /PID <PID> /F
```

See **WINDOWS_SETUP.md** for complete troubleshooting guide.

---

## ✅ **Verification**

Before deploying, verify all tools:

```cmd
terraform version
aws --version
kubectl version --client
helm version
curl --version
```

All commands should return version information.

---

## 📁 **Project Structure (Windows)**

```
terraform-aws-microservices-platform\
├── scripts\
│   ├── windows\                    ⭐ NEW: Windows scripts
│   │   ├── deploy.bat              ⭐ Batch deployment
│   │   ├── deploy.ps1              ⭐ PowerShell deployment
│   │   ├── test-services.bat       ⭐ Test services
│   │   ├── get-endpoints.bat       ⭐ List endpoints
│   │   └── destroy.bat             ⭐ Cleanup
│   │
│   └── (Linux scripts)
│       ├── deploy.sh
│       └── ...
│
├── WINDOWS_SETUP.md                ⭐ NEW: Windows setup guide
├── WINDOWS_QUICK_REFERENCE.md      ⭐ NEW: Quick reference
├── README.md
├── QUICKSTART.md
├── *.tf                            # Works on both platforms
└── terraform.tfvars.example
```

---

## 🎉 **You're All Set!**

Everything you need to run this project on Windows is included:

✅ Windows batch scripts  
✅ PowerShell scripts  
✅ Complete documentation  
✅ Troubleshooting guide  
✅ Quick reference card  
✅ All commands tested on Windows  

---

## 📞 **Getting Help**

1. **Check Documentation**
   - WINDOWS_SETUP.md - Complete setup guide
   - WINDOWS_QUICK_REFERENCE.md - Command reference
   - TROUBLESHOOTING.md - General issues

2. **Verify Prerequisites**
   ```cmd
   terraform version
   aws --version
   kubectl version --client
   helm version
   ```

3. **Check AWS Credentials**
   ```cmd
   aws configure list
   aws sts get-caller-identity
   ```

4. **Review Logs**
   - Terraform: Check console output
   - kubectl: `kubectl logs <pod-name>`
   - Windows Event Viewer for system issues

---

## 🚀 **Ready to Deploy?**

1. ✅ Extracted the project
2. ✅ Installed prerequisites
3. ✅ Configured AWS credentials
4. ✅ Updated terraform.tfvars
5. ✅ Read this guide

**Now run:**
```cmd
scripts\windows\deploy.bat
```

**Deployment takes 30-45 minutes. Grab a coffee! ☕**

---

**Welcome to cloud-native development on Windows!** 🪟☁️
