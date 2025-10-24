# User Service Deployment
resource "kubectl_manifest" "user_service_deployment" {
  yaml_body = file("${path.module}/microservices/user-service.yaml")

  depends_on = [
    kubernetes_namespace.microservices,
    kubernetes_secret.rds_credentials
  ]
}

# Payment Service Deployment
resource "kubectl_manifest" "payment_service_deployment" {
  yaml_body = file("${path.module}/microservices/payment-service.yaml")

  depends_on = [
    kubernetes_namespace.microservices,
    kubernetes_secret.rds_credentials,
    kubernetes_secret.kafka_credentials
  ]
}

# Credit Service Deployment
resource "kubectl_manifest" "credit_service_deployment" {
  yaml_body = file("${path.module}/microservices/credit-service.yaml")

  depends_on = [
    kubernetes_namespace.microservices,
    kubernetes_secret.rds_credentials
  ]
}

# Merchant Service Deployment
resource "kubectl_manifest" "merchant_service_deployment" {
  yaml_body = file("${path.module}/microservices/merchant-service.yaml")

  depends_on = [
    kubernetes_namespace.microservices,
    kubernetes_secret.docdb_credentials
  ]
}

# Common HorizontalPodAutoscaler for all services
resource "kubectl_manifest" "microservices_hpa" {
  for_each = toset(["user-service", "payment-service", "credit-service", "merchant-service"])

  yaml_body = <<-YAML
    apiVersion: autoscaling/v2
    kind: HorizontalPodAutoscaler
    metadata:
      name: ${each.key}-hpa
      namespace: ${var.microservices_namespace}
    spec:
      scaleTargetRef:
        apiVersion: apps/v1
        kind: Deployment
        name: ${each.key}
      minReplicas: ${var.microservices_replicas}
      maxReplicas: 20
      metrics:
      - type: Resource
        resource:
          name: cpu
          target:
            type: Utilization
            averageUtilization: 70
      - type: Resource
        resource:
          name: memory
          target:
            type: Utilization
            averageUtilization: 80
      behavior:
        scaleDown:
          stabilizationWindowSeconds: 300
          policies:
          - type: Percent
            value: 50
            periodSeconds: 60
        scaleUp:
          stabilizationWindowSeconds: 0
          policies:
          - type: Percent
            value: 100
            periodSeconds: 30
          - type: Pods
            value: 4
            periodSeconds: 30
          selectPolicy: Max
  YAML

  depends_on = [
    kubernetes_namespace.microservices,
    module.eks
  ]
}

# PodDisruptionBudget for each service
resource "kubectl_manifest" "microservices_pdb" {
  for_each = toset(["user-service", "payment-service", "credit-service", "merchant-service"])

  yaml_body = <<-YAML
    apiVersion: policy/v1
    kind: PodDisruptionBudget
    metadata:
      name: ${each.key}-pdb
      namespace: ${var.microservices_namespace}
    spec:
      minAvailable: 2
      selector:
        matchLabels:
          app: ${each.key}
  YAML

  depends_on = [
    kubernetes_namespace.microservices
  ]
}

# NetworkPolicy for microservices
resource "kubectl_manifest" "microservices_network_policy" {
  yaml_body = <<-YAML
    apiVersion: networking.k8s.io/v1
    kind: NetworkPolicy
    metadata:
      name: microservices-network-policy
      namespace: ${var.microservices_namespace}
    spec:
      podSelector:
        matchLabels:
          app: microservice
      policyTypes:
      - Ingress
      - Egress
      ingress:
      - from:
        - namespaceSelector:
            matchLabels:
              name: ${var.microservices_namespace}
        - namespaceSelector:
            matchLabels:
              name: istio-system
        - namespaceSelector:
            matchLabels:
              name: ingress-nginx
        ports:
        - protocol: TCP
          port: 8080
        - protocol: TCP
          port: 9090
      egress:
      - to:
        - namespaceSelector:
            matchLabels:
              name: ${var.microservices_namespace}
        ports:
        - protocol: TCP
          port: 8080
      - to:
        - namespaceSelector: {}
        ports:
        - protocol: TCP
          port: 53
        - protocol: UDP
          port: 53
      - to:
        - namespaceSelector:
            matchLabels:
              name: logging
        ports:
        - protocol: TCP
          port: 9200
      - to:
        - podSelector: {}
        ports:
        - protocol: TCP
          port: 5432
        - protocol: TCP
          port: 27017
        - protocol: TCP
          port: 9092
  YAML

  depends_on = [
    kubernetes_namespace.microservices,
    helm_release.calico
  ]
}
