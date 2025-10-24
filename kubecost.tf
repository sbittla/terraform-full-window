# Kubecost
resource "helm_release" "kubecost" {
  count = var.enable_kubecost ? 1 : 0

  name       = "kubecost"
  repository = "oci://public.ecr.aws/kubecost"
  chart      = "cost-analyzer"
  namespace  = "kubecost"
  version    = "1.108.1"
  create_namespace = true

  values = [
    <<-EOT
    global:
      prometheus:
        enabled: false
        fqdn: http://prometheus-server.monitoring.svc.cluster.local
      
      grafana:
        enabled: false
        domainName: grafana.monitoring.svc.cluster.local
    
    kubecostProductConfigs:
      clusterName: "${var.project_name}-eks-cluster"
      currencyCode: "USD"
      awsServiceKeyName: "AWS_ACCESS_KEY_ID"
      awsServiceKeyPassword: "AWS_SECRET_ACCESS_KEY"
      awsSpotDataRegion: "${var.aws_region}"
      awsSpotDataBucket: ""
      athenaProjectID: "${data.aws_caller_identity.current.account_id}"
      athenaDatabase: "athenacurcfn_cost_and_usage_report"
      athenaTable: "cost_and_usage_report"
      athenaRegion: "${var.aws_region}"
      productKey:
        enabled: false
    
    kubecostModel:
      warmCache: true
      warmSavingsCache: true
      etl: true
      etlBucketConfigSecret: ""
      
      resources:
        requests:
          cpu: 200m
          memory: 256Mi
        limits:
          cpu: 1000m
          memory: 1Gi
    
    kubecostFrontend:
      resources:
        requests:
          cpu: 10m
          memory: 55Mi
        limits:
          cpu: 100m
          memory: 128Mi
    
    ingress:
      enabled: false
    
    service:
      type: LoadBalancer
      port: 9090
      targetPort: 9090
      annotations:
        service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
        external-dns.alpha.kubernetes.io/hostname: "kubecost.${var.domain_name}"
    
    serviceMonitor:
      enabled: true
      additionalLabels:
        release: prometheus
    
    networkCosts:
      enabled: true
      podMonitor:
        enabled: true
    
    reporting:
      productAnalytics: false
    
    # Savings recommendations
    savedReports:
      enabled: true
    
    # Cost alerts
    notifications:
      alertConfigs:
        enabled: true
        frontendUrl: "http://kubecost.${var.domain_name}"
    
    # ETL for large clusters
    federatedETL:
      federator:
        enabled: false
    
    # Persistence for cost data
    persistentVolume:
      enabled: true
      size: 32Gi
      storageClass: ebs-gp3
    EOT
  ]

  depends_on = [
    module.eks,
    helm_release.prometheus
  ]
}

# IAM policy for Kubecost to access AWS Cost and Usage Report
resource "aws_iam_policy" "kubecost" {
  count = var.enable_kubecost ? 1 : 0

  name        = "${var.project_name}-kubecost"
  description = "Policy for Kubecost to access AWS billing data"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ce:GetCostAndUsage",
          "ce:GetCostForecast",
          "ce:GetReservationUtilization",
          "ce:GetSavingsPlansUtilization",
          "ec2:DescribeInstances",
          "ec2:DescribeVolumes",
          "ec2:DescribeSnapshots",
          "ec2:DescribeRegions",
          "ec2:DescribeReservedInstances",
          "eks:DescribeCluster",
          "eks:ListClusters",
          "eks:DescribeNodegroup",
          "eks:ListNodegroups",
          "cloudwatch:GetMetricData",
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject"
        ]
        Resource = [
          "arn:aws:s3:::${var.project_name}-cur-bucket*",
          "arn:aws:s3:::${var.project_name}-cur-bucket*/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "athena:GetQueryExecution",
          "athena:GetQueryResults",
          "athena:StartQueryExecution"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "glue:GetDatabase",
          "glue:GetTable",
          "glue:GetPartitions"
        ]
        Resource = "*"
      }
    ]
  })

  tags = var.tags
}

# IAM role for Kubecost service account
module "iam_assumable_role_kubecost" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  count = var.enable_kubecost ? 1 : 0

  role_name = "${var.project_name}-kubecost"

  role_policy_arns = {
    kubecost = aws_iam_policy.kubecost[0].arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kubecost:kubecost-cost-analyzer"]
    }
  }

  tags = var.tags
}

# Kubecost ServiceAccount
resource "kubernetes_service_account" "kubecost" {
  count = var.enable_kubecost ? 1 : 0

  metadata {
    name      = "kubecost-cost-analyzer"
    namespace = "kubecost"
    annotations = {
      "eks.amazonaws.com/role-arn" = module.iam_assumable_role_kubecost[0].iam_role_arn
    }
  }

  depends_on = [
    helm_release.kubecost
  ]
}

# Kubecost optimization recommendations ConfigMap
resource "kubernetes_config_map" "kubecost_recommendations" {
  count = var.enable_kubecost ? 1 : 0

  metadata {
    name      = "kubecost-recommendations"
    namespace = "kubecost"
  }

  data = {
    "recommendations.yaml" = <<-EOF
      recommendations:
        # Underutilized nodes
        nodeUnderutilization:
          enabled: true
          cpuThreshold: 30
          memoryThreshold: 30
          
        # Right-sizing recommendations
        containerRightSizing:
          enabled: true
          cpuTargetUtilization: 70
          memoryTargetUtilization: 80
          
        # Abandoned resources
        abandonedWorkloads:
          enabled: true
          minimumAge: 7d
          
        # Savings opportunities
        spotInstances:
          enabled: true
          minimumSavings: 100
          
        reservedInstances:
          enabled: true
          minimumSavings: 500
    EOF
  }

  depends_on = [
    helm_release.kubecost
  ]
}
