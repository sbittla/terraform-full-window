# Random password for RDS
resource "random_password" "rds_password" {
  length  = 32
  special = true
}

# Store password in AWS Secrets Manager
resource "aws_secretsmanager_secret" "rds_password" {
  name_prefix             = "${var.project_name}-rds-password-"
  description             = "RDS PostgreSQL master password"
  recovery_window_in_days = 7

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "rds_password" {
  secret_id = aws_secretsmanager_secret.rds_password.id
  secret_string = jsonencode({
    username = var.rds_master_username
    password = random_password.rds_password.result
    engine   = "postgres"
    host     = module.rds.db_instance_endpoint
    port     = 5432
    dbname   = module.rds.db_instance_name
  })
}

# RDS PostgreSQL Module
module "rds" {
  source  = "terraform-aws-modules/rds/aws"
  version = "~> 6.0"

  identifier = "${var.project_name}-postgres"

  engine               = "postgres"
  engine_version       = "15.4"
  family               = "postgres15"
  major_engine_version = "15"
  instance_class       = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  storage_encrypted     = true
  storage_type          = "gp3"

  db_name  = "microservicesdb"
  username = var.rds_master_username
  password = random_password.rds_password.result
  port     = 5432

  # Multi-AZ for high availability
  multi_az = true

  # Network configuration
  db_subnet_group_name   = module.vpc.database_subnet_group_name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  # Backup configuration
  backup_retention_period = var.rds_backup_retention_period
  backup_window           = "03:00-04:00"
  maintenance_window      = "sun:04:00-sun:05:00"
  skip_final_snapshot     = false
  final_snapshot_identifier = "${var.project_name}-postgres-final-${random_string.suffix.result}"
  
  # Copy tags to snapshots
  copy_tags_to_snapshot = true

  # Enhanced monitoring
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  create_cloudwatch_log_group     = true
  monitoring_interval             = 60
  monitoring_role_name            = "${var.project_name}-rds-monitoring"
  create_monitoring_role          = true

  # Performance Insights
  performance_insights_enabled    = true
  performance_insights_retention_period = 7

  # Parameter group
  parameters = [
    {
      name  = "shared_preload_libraries"
      value = "pg_stat_statements"
    },
    {
      name  = "log_statement"
      value = "all"
    },
    {
      name  = "log_min_duration_statement"
      value = "1000"
    }
  ]

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-postgres"
      Environment = var.environment
    }
  )
}

# Security Group for RDS
resource "aws_security_group" "rds" {
  name_prefix = "${var.project_name}-rds-"
  description = "Security group for RDS PostgreSQL"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "PostgreSQL from EKS nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [module.eks.node_security_group_id]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-rds-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Create Kubernetes secret for RDS credentials
resource "kubernetes_secret" "rds_credentials" {
  metadata {
    name      = "rds-credentials"
    namespace = var.microservices_namespace
  }

  data = {
    host     = split(":", module.rds.db_instance_endpoint)[0]
    port     = "5432"
    database = module.rds.db_instance_name
    username = var.rds_master_username
    password = random_password.rds_password.result
    url      = "postgresql://${var.rds_master_username}:${urlencode(random_password.rds_password.result)}@${module.rds.db_instance_endpoint}/${module.rds.db_instance_name}"
  }

  type = "Opaque"

  depends_on = [
    module.eks,
    kubernetes_namespace.microservices
  ]
}
