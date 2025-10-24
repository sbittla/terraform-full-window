# Random password for DocumentDB
resource "random_password" "docdb_password" {
  length  = 32
  special = true
}

# Store password in AWS Secrets Manager
resource "aws_secretsmanager_secret" "docdb_password" {
  name_prefix             = "${var.project_name}-docdb-password-"
  description             = "DocumentDB master password"
  recovery_window_in_days = 7

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "docdb_password" {
  secret_id = aws_secretsmanager_secret.docdb_password.id
  secret_string = jsonencode({
    username = var.docdb_master_username
    password = random_password.docdb_password.result
    engine   = "docdb"
    host     = module.documentdb.cluster_endpoint
    port     = 27017
  })
}

# DocumentDB Module
module "documentdb" {
  source  = "cloudposse/documentdb-cluster/aws"
  version = "~> 0.23"

  name      = "${var.project_name}-docdb"
  namespace = var.environment

  cluster_size             = var.docdb_instance_count
  master_username          = var.docdb_master_username
  master_password          = random_password.docdb_password.result
  instance_class           = var.docdb_instance_class
  db_port                  = 27017
  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.database_subnets
  allowed_security_groups  = [module.eks.node_security_group_id]
  
  # Engine configuration
  engine         = "docdb"
  engine_version = "5.0.0"

  # Backup configuration
  retention_period                = 7
  preferred_backup_window         = "02:00-03:00"
  preferred_maintenance_window    = "sun:03:00-sun:04:00"
  skip_final_snapshot             = false
  final_snapshot_identifier       = "${var.project_name}-docdb-final-${random_string.suffix.result}"
  
  # Storage encryption
  storage_encrypted = true
  kms_key_id        = aws_kms_key.docdb.arn

  # TLS
  enabled_cloudwatch_logs_exports = ["audit", "profiler"]
  apply_immediately               = false

  # Cluster parameters
  cluster_parameters = [
    {
      name  = "tls"
      value = "enabled"
    },
    {
      name  = "ttl_monitor"
      value = "enabled"
    }
  ]

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-docdb"
      Environment = var.environment
    }
  )
}

# KMS key for DocumentDB encryption
resource "aws_kms_key" "docdb" {
  description             = "KMS key for DocumentDB encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name = "${var.project_name}-docdb-kms"
  }
}

resource "aws_kms_alias" "docdb" {
  name          = "alias/${var.project_name}-docdb"
  target_key_id = aws_kms_key.docdb.key_id
}

# Create Kubernetes secret for DocumentDB credentials
resource "kubernetes_secret" "docdb_credentials" {
  metadata {
    name      = "docdb-credentials"
    namespace = var.microservices_namespace
  }

  data = {
    host     = module.documentdb.cluster_endpoint
    port     = "27017"
    username = var.docdb_master_username
    password = random_password.docdb_password.result
    url      = "mongodb://${var.docdb_master_username}:${urlencode(random_password.docdb_password.result)}@${module.documentdb.cluster_endpoint}:27017/?tls=true&replicaSet=rs0&readPreference=secondaryPreferred"
  }

  type = "Opaque"

  depends_on = [
    module.eks,
    kubernetes_namespace.microservices
  ]
}

# Download the DocumentDB CA certificate
resource "null_resource" "download_docdb_cert" {
  provisioner "local-exec" {
    command = <<-EOT
      curl -o /tmp/global-bundle.pem https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem
    EOT
  }
}

# Create ConfigMap with DocumentDB CA certificate
resource "kubernetes_config_map" "docdb_ca_cert" {
  metadata {
    name      = "docdb-ca-cert"
    namespace = var.microservices_namespace
  }

  data = {
    "global-bundle.pem" = file("/tmp/global-bundle.pem")
  }

  depends_on = [
    null_resource.download_docdb_cert,
    kubernetes_namespace.microservices
  ]
}
