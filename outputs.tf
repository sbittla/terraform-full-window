output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "EKS cluster security group ID"
  value       = module.eks.cluster_security_group_id
}

output "configure_kubectl" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.db_instance_endpoint
  sensitive   = true
}

output "rds_database_name" {
  description = "RDS database name"
  value       = module.rds.db_instance_name
}

output "docdb_endpoint" {
  description = "DocumentDB cluster endpoint"
  value       = module.documentdb.cluster_endpoint
  sensitive   = true
}

output "docdb_reader_endpoint" {
  description = "DocumentDB reader endpoint"
  value       = module.documentdb.cluster_reader_endpoint
  sensitive   = true
}

output "msk_bootstrap_brokers" {
  description = "MSK bootstrap brokers"
  value       = module.msk.bootstrap_brokers_sasl_scram
  sensitive   = true
}

output "msk_zookeeper_connect_string" {
  description = "MSK Zookeeper connection string"
  value       = module.msk.zookeeper_connect_string
  sensitive   = true
}

output "s3_bucket_name" {
  description = "S3 bucket name for object storage"
  value       = aws_s3_bucket.app_storage.id
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.main[0].id : null
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.main[0].domain_name : null
}

output "route53_zone_id" {
  description = "Route53 hosted zone ID"
  value       = aws_route53_zone.main.zone_id
}

output "route53_name_servers" {
  description = "Route53 name servers"
  value       = aws_route53_zone.main.name_servers
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = module.alb.lb_dns_name
}

output "waf_web_acl_id" {
  description = "WAF Web ACL ID"
  value       = var.enable_waf ? aws_wafv2_web_acl.main[0].id : null
}

output "application_url" {
  description = "Main application URL"
  value       = "https://app.${var.domain_name}"
}

output "grafana_url" {
  description = "Grafana dashboard URL (after deployment)"
  value       = "Access via: kubectl port-forward -n monitoring svc/grafana 3000:80"
}

output "prometheus_url" {
  description = "Prometheus URL (after deployment)"
  value       = "Access via: kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
}

output "kibana_url" {
  description = "Kibana URL (after deployment)"
  value       = "Access via: kubectl port-forward -n logging svc/kibana 5601:5601"
}

output "jaeger_url" {
  description = "Jaeger UI URL (after deployment)"
  value       = "Access via: kubectl port-forward -n observability svc/jaeger-query 16686:16686"
}

output "vault_url" {
  description = "HashiCorp Vault URL (after deployment)"
  value       = var.enable_vault ? "Access via: kubectl port-forward -n vault svc/vault 8200:8200" : null
}

output "next_steps" {
  description = "Next steps after Terraform apply"
  value       = <<-EOT
    
    ============================================
    🎉 Terraform Deployment Complete!
    ============================================
    
    Next Steps:
    
    1. Configure kubectl:
       ${local.configure_kubectl_command}
    
    2. Verify cluster:
       kubectl get nodes
       kubectl get pods --all-namespaces
    
    3. Access Grafana (admin/admin):
       kubectl port-forward -n monitoring svc/grafana 3000:80
       Open: http://localhost:3000
    
    4. Access Prometheus:
       kubectl port-forward -n monitoring svc/prometheus-server 9090:80
       Open: http://localhost:9090
    
    5. Access Kibana:
       kubectl port-forward -n logging svc/kibana 5601:5601
       Open: http://localhost:5601
    
    6. Access Jaeger:
       kubectl port-forward -n observability svc/jaeger-query 16686:16686
       Open: http://localhost:16686
    
    7. Test microservices:
       cd scripts && ./test-services.sh
    
    8. View service endpoints:
       kubectl get svc --all-namespaces
    
    9. Update Route53 DNS:
       Update your domain registrar with these name servers:
       ${join("\n       ", aws_route53_zone.main.name_servers)}
    
    10. Access application (after DNS propagation):
        https://app.${var.domain_name}
    
    ============================================
    📊 Database Connection Details
    ============================================
    
    PostgreSQL:
      Endpoint: ${module.rds.db_instance_endpoint}
      Database: ${module.rds.db_instance_name}
      Username: ${var.rds_master_username}
      Password: Stored in AWS Secrets Manager
    
    DocumentDB:
      Endpoint: ${module.documentdb.cluster_endpoint}
      Username: ${var.docdb_master_username}
      Password: Stored in AWS Secrets Manager
    
    Kafka (MSK):
      Bootstrap Servers: ${module.msk.bootstrap_brokers_sasl_scram}
    
    ============================================
    For detailed documentation, see README.md
    ============================================
  EOT
}

locals {
  configure_kubectl_command = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "secrets_manager_arns" {
  description = "AWS Secrets Manager ARNs"
  value = {
    rds_password    = aws_secretsmanager_secret.rds_password.arn
    docdb_password  = aws_secretsmanager_secret.docdb_password.arn
    kafka_password  = aws_secretsmanager_secret.kafka_password.arn
  }
}

output "iam_roles" {
  description = "IAM roles for service accounts"
  value = {
    cluster_autoscaler = module.iam_assumable_role_cluster_autoscaler.iam_role_arn
    alb_controller     = module.iam_assumable_role_alb_controller.iam_role_arn
    external_dns       = module.iam_assumable_role_external_dns.iam_role_arn
  }
}
