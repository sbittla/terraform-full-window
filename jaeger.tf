# Jaeger Operator
resource "helm_release" "jaeger_operator" {
  count = var.enable_observability_stack ? 1 : 0

  name       = "jaeger-operator"
  repository = "https://jaegertracing.github.io/helm-charts"
  chart      = "jaeger-operator"
  namespace  = "observability"
  version    = "2.49.0"

  values = [
    <<-EOT
    rbac:
      create: true
    
    jaeger:
      create: false
    
    resources:
      limits:
        cpu: 200m
        memory: 256Mi
      requests:
        cpu: 100m
        memory: 128Mi
    EOT
  ]

  depends_on = [
    kubernetes_namespace.observability,
    module.eks
  ]
}

# Jaeger Instance with Elasticsearch storage
resource "kubectl_manifest" "jaeger_instance" {
  count = var.enable_observability_stack ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: jaegertracing.io/v1
    kind: Jaeger
    metadata:
      name: jaeger
      namespace: observability
    spec:
      strategy: production
      
      storage:
        type: elasticsearch
        options:
          es:
            server-urls: http://elasticsearch-master.logging.svc.cluster.local:9200
            index-prefix: jaeger
            
        esIndexCleaner:
          enabled: true
          numberOfDays: 7
          schedule: "0 0 * * *"
      
      ingress:
        enabled: false
      
      collector:
        maxReplicas: 5
        resources:
          limits:
            cpu: 1000m
            memory: 1Gi
          requests:
            cpu: 200m
            memory: 256Mi
        
        options:
          collector:
            zipkin:
              host-port: 9411
      
      query:
        replicas: 2
        resources:
          limits:
            cpu: 500m
            memory: 512Mi
          requests:
            cpu: 100m
            memory: 128Mi
        
        serviceType: LoadBalancer
        service:
          annotations:
            service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
            external-dns.alpha.kubernetes.io/hostname: "jaeger.${var.domain_name}"
      
      agent:
        strategy: DaemonSet
        resources:
          limits:
            cpu: 500m
            memory: 512Mi
          requests:
            cpu: 100m
            memory: 128Mi
      
      annotations:
        sidecar.istio.io/inject: "false"
      
      affinity:
        nodeAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            preference:
              matchExpressions:
              - key: Workload
                operator: In
                values:
                - observability
  YAML

  depends_on = [
    helm_release.jaeger_operator,
    helm_release.elasticsearch
  ]
}

# ServiceMonitor for Jaeger
resource "kubectl_manifest" "jaeger_service_monitor" {
  count = var.enable_observability_stack ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: monitoring.coreos.com/v1
    kind: ServiceMonitor
    metadata:
      name: jaeger-monitor
      namespace: observability
      labels:
        release: prometheus
    spec:
      selector:
        matchLabels:
          app: jaeger
      endpoints:
      - port: admin-http
        interval: 30s
        path: /metrics
  YAML

  depends_on = [
    kubectl_manifest.jaeger_instance,
    helm_release.prometheus
  ]
}

# ConfigMap for Jaeger sampling strategies
resource "kubernetes_config_map" "jaeger_sampling" {
  count = var.enable_observability_stack ? 1 : 0

  metadata {
    name      = "jaeger-sampling-configuration"
    namespace = "observability"
  }

  data = {
    "sampling.json" = jsonencode({
      service_strategies = [
        {
          service = "payment-service"
          type    = "probabilistic"
          param   = 1.0
        },
        {
          service = "user-service"
          type    = "probabilistic"
          param   = 0.5
        },
        {
          service = "credit-service"
          type    = "probabilistic"
          param   = 1.0
        },
        {
          service = "merchant-service"
          type    = "probabilistic"
          param   = 0.5
        }
      ]
      default_strategy = {
        type  = "probabilistic"
        param = 0.1
      }
    })
  }

  depends_on = [
    kubernetes_namespace.observability
  ]
}
