# HashiCorp Vault
resource "helm_release" "vault" {
  count = var.enable_vault ? 1 : 0

  name       = "vault"
  repository = "https://helm.releases.hashicorp.com"
  chart      = "vault"
  namespace  = "vault"
  version    = "0.27.0"

  values = [
    <<-EOT
    global:
      enabled: true
      tlsDisable: false
    
    server:
      enabled: true
      
      ha:
        enabled: true
        replicas: 3
        
        raft:
          enabled: true
          setNodeId: true
          
          config: |
            ui = true
            
            listener "tcp" {
              tls_disable = 0
              address = "[::]:8200"
              cluster_address = "[::]:8201"
              tls_cert_file = "/vault/userconfig/vault-tls/tls.crt"
              tls_key_file = "/vault/userconfig/vault-tls/tls.key"
            }
            
            storage "raft" {
              path = "/vault/data"
              
              retry_join {
                leader_api_addr = "https://vault-0.vault-internal:8200"
              }
              
              retry_join {
                leader_api_addr = "https://vault-1.vault-internal:8200"
              }
              
              retry_join {
                leader_api_addr = "https://vault-2.vault-internal:8200"
              }
            }
            
            seal "awskms" {
              region     = "${var.aws_region}"
              kms_key_id = "${aws_kms_key.vault.id}"
            }
            
            service_registration "kubernetes" {}
      
      resources:
        requests:
          cpu: 250m
          memory: 256Mi
        limits:
          cpu: 1000m
          memory: 1Gi
      
      dataStorage:
        enabled: true
        size: 10Gi
        storageClass: ebs-gp3
      
      auditStorage:
        enabled: true
        size: 10Gi
        storageClass: ebs-gp3
      
      service:
        enabled: true
        type: LoadBalancer
        annotations:
          service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
          external-dns.alpha.kubernetes.io/hostname: "vault.${var.domain_name}"
      
      ingress:
        enabled: false
      
      # Vault UI
      ui:
        enabled: true
        serviceType: LoadBalancer
    
    injector:
      enabled: true
      replicas: 2
      
      resources:
        requests:
          cpu: 250m
          memory: 256Mi
        limits:
          cpu: 500m
          memory: 512Mi
      
      # Webhook for sidecar injection
      webhook:
        failurePolicy: Ignore
    
    serverTelemetry:
      serviceMonitor:
        enabled: true
        selectors:
          release: prometheus
    EOT
  ]

  depends_on = [
    kubernetes_namespace.vault,
    aws_kms_key.vault
  ]
}

# KMS key for Vault auto-unseal
resource "aws_kms_key" "vault" {
  count = var.enable_vault ? 1 : 0

  description             = "KMS key for Vault auto-unseal"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name = "${var.project_name}-vault-kms"
  }
}

resource "aws_kms_alias" "vault" {
  count = var.enable_vault ? 1 : 0

  name          = "alias/${var.project_name}-vault"
  target_key_id = aws_kms_key.vault[0].key_id
}

# IAM policy for Vault KMS access
resource "aws_iam_policy" "vault_kms" {
  count = var.enable_vault ? 1 : 0

  name        = "${var.project_name}-vault-kms-unseal"
  description = "Allow Vault to use KMS for auto-unseal"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.vault[0].arn
      }
    ]
  })
}

# IAM role for Vault service account
module "iam_assumable_role_vault" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  count = var.enable_vault ? 1 : 0

  role_name = "${var.project_name}-vault"

  role_policy_arns = {
    kms = aws_iam_policy.vault_kms[0].arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["vault:vault"]
    }
  }

  tags = var.tags
}

# Vault ServiceAccount annotation
resource "kubernetes_service_account" "vault" {
  count = var.enable_vault ? 1 : 0

  metadata {
    name      = "vault"
    namespace = "vault"
    annotations = {
      "eks.amazonaws.com/role-arn" = module.iam_assumable_role_vault[0].iam_role_arn
    }
  }

  depends_on = [
    kubernetes_namespace.vault
  ]
}

# Vault initialization script
resource "kubernetes_config_map" "vault_init" {
  count = var.enable_vault ? 1 : 0

  metadata {
    name      = "vault-init-script"
    namespace = "vault"
  }

  data = {
    "init.sh" = <<-EOF
      #!/bin/sh
      set -e
      
      # Wait for Vault to be ready
      until vault status > /dev/null 2>&1; do
        echo "Waiting for Vault to be ready..."
        sleep 5
      done
      
      # Check if Vault is already initialized
      if vault status | grep -q "Initialized.*true"; then
        echo "Vault is already initialized"
        exit 0
      fi
      
      # Initialize Vault
      vault operator init -format=json > /tmp/vault-init.json
      
      # Store init keys in Kubernetes secret
      kubectl create secret generic vault-init-keys \
        --from-file=/tmp/vault-init.json \
        --namespace=vault
      
      # Enable audit logging
      vault audit enable file file_path=/vault/audit/audit.log
      
      # Enable Kubernetes auth
      vault auth enable kubernetes
      
      vault write auth/kubernetes/config \
        token_reviewer_jwt="@/var/run/secrets/kubernetes.io/serviceaccount/token" \
        kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443" \
        kubernetes_ca_cert=@/var/run/secrets/kubernetes.io/serviceaccount/ca.crt
      
      # Create policies
      vault policy write microservices-read - <<POLICY
      path "secret/data/microservices/*" {
        capabilities = ["read", "list"]
      }
      POLICY
      
      # Create role for microservices
      vault write auth/kubernetes/role/microservices \
        bound_service_account_names=default \
        bound_service_account_namespaces=microservices \
        policies=microservices-read \
        ttl=1h
      
      echo "Vault initialization complete"
    EOF
  }

  depends_on = [
    kubernetes_namespace.vault
  ]
}
