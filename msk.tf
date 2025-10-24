# Random password for Kafka
resource "random_password" "kafka_password" {
  length  = 32
  special = true
}

# Store password in AWS Secrets Manager for SASL/SCRAM
resource "aws_secretsmanager_secret" "kafka_password" {
  name_prefix             = "${var.project_name}-kafka-password-"
  description             = "Kafka SASL/SCRAM credentials"
  recovery_window_in_days = 7

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "kafka_password" {
  secret_id = aws_secretsmanager_secret.kafka_password.id
  secret_string = jsonencode({
    username = "kafka-admin"
    password = random_password.kafka_password.result
  })
}

# KMS key for MSK encryption
resource "aws_kms_key" "msk" {
  description             = "KMS key for MSK encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name = "${var.project_name}-msk-kms"
  }
}

resource "aws_kms_alias" "msk" {
  name          = "alias/${var.project_name}-msk"
  target_key_id = aws_kms_key.msk.key_id
}

# Security Group for MSK
resource "aws_security_group" "msk" {
  name_prefix = "${var.project_name}-msk-"
  description = "Security group for MSK cluster"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "Kafka from EKS nodes"
    from_port       = 9096
    to_port         = 9096
    protocol        = "tcp"
    security_groups = [module.eks.node_security_group_id]
  }

  ingress {
    description = "Kafka inter-broker"
    from_port   = 9092
    to_port     = 9092
    protocol    = "tcp"
    self        = true
  }

  ingress {
    description = "Zookeeper"
    from_port   = 2181
    to_port     = 2181
    protocol    = "tcp"
    self        = true
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-msk-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# CloudWatch Log Group for MSK
resource "aws_cloudwatch_log_group" "msk" {
  name              = "/aws/msk/${var.project_name}"
  retention_in_days = 7

  tags = var.tags
}

# MSK Configuration
resource "aws_msk_configuration" "main" {
  name              = "${var.project_name}-msk-config"
  kafka_versions    = [var.msk_kafka_version]
  server_properties = <<PROPERTIES
auto.create.topics.enable=true
default.replication.factor=3
min.insync.replicas=2
num.io.threads=8
num.network.threads=5
num.replica.fetchers=2
replica.lag.time.max.ms=30000
socket.receive.buffer.bytes=102400
socket.request.max.bytes=104857600
socket.send.buffer.bytes=102400
unclean.leader.election.enable=false
zookeeper.session.timeout.ms=18000
log.retention.hours=168
log.segment.bytes=1073741824
compression.type=snappy
PROPERTIES

  description = "MSK configuration for ${var.project_name}"
}

# MSK Cluster Module
module "msk" {
  source  = "terraform-aws-modules/msk-kafka-cluster/aws"
  version = "~> 2.0"

  name                   = "${var.project_name}-msk"
  kafka_version          = var.msk_kafka_version
  number_of_broker_nodes = var.msk_broker_count

  broker_node_client_subnets  = module.vpc.database_subnets
  broker_node_instance_type   = var.msk_instance_type
  broker_node_security_groups = [aws_security_group.msk.id]

  broker_node_storage_info = {
    ebs_storage_info = {
      volume_size = var.msk_ebs_volume_size
    }
  }

  encryption_in_transit_client_broker = "TLS"
  encryption_in_transit_in_cluster    = true
  encryption_at_rest_kms_key_arn      = aws_kms_key.msk.arn

  # SASL/SCRAM authentication
  client_authentication = {
    sasl = {
      scram = true
    }
  }

  configuration_name     = aws_msk_configuration.main.name
  configuration_revision = aws_msk_configuration.main.latest_revision

  # CloudWatch logging
  cloudwatch_logs_enabled = true
  cloudwatch_log_group    = aws_cloudwatch_log_group.msk.name

  # S3 logging (optional)
  s3_logs_enabled = false

  # Open monitoring with Prometheus
  prometheus_jmx_exporter  = true
  prometheus_node_exporter = true

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-msk"
      Environment = var.environment
    }
  )
}

# Associate SASL/SCRAM secret with MSK
resource "aws_msk_scram_secret_association" "main" {
  cluster_arn     = module.msk.arn
  secret_arn_list = [aws_secretsmanager_secret.kafka_password.arn]

  depends_on = [
    aws_secretsmanager_secret_version.kafka_password
  ]
}

# Create Kubernetes secret for Kafka credentials
resource "kubernetes_secret" "kafka_credentials" {
  metadata {
    name      = "kafka-credentials"
    namespace = var.microservices_namespace
  }

  data = {
    bootstrap_servers = module.msk.bootstrap_brokers_sasl_scram
    username          = "kafka-admin"
    password          = random_password.kafka_password.result
    security_protocol = "SASL_SSL"
    sasl_mechanism    = "SCRAM-SHA-512"
  }

  type = "Opaque"

  depends_on = [
    module.eks,
    kubernetes_namespace.microservices
  ]
}

# IAM policy for MSK access (if needed for additional services)
resource "aws_iam_policy" "msk_access" {
  name        = "${var.project_name}-msk-access"
  description = "Policy for accessing MSK cluster"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kafka:DescribeCluster",
          "kafka:GetBootstrapBrokers",
          "kafka:ListClusters"
        ]
        Resource = module.msk.arn
      }
    ]
  })

  tags = var.tags
}
