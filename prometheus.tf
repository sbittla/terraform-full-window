# Prometheus Stack (includes Prometheus, Grafana, Alertmanager)
resource "helm_release" "prometheus" {
  count = var.enable_observability_stack ? 1 : 0

  name       = "prometheus"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = "monitoring"
  version    = "54.0.0"

  values = [
    <<-EOT
    prometheus:
      prometheusSpec:
        retention: ${var.prometheus_retention_days}d
        retentionSize: "50GB"
        replicas: 2
        
        resources:
          requests:
            cpu: 500m
            memory: 2Gi
          limits:
            cpu: 2000m
            memory: 4Gi
        
        storageSpec:
          volumeClaimTemplate:
            spec:
              storageClassName: ebs-gp3
              accessModes: ["ReadWriteOnce"]
              resources:
                requests:
                  storage: 100Gi
        
        # Service monitors
        serviceMonitorSelectorNilUsesHelmValues: false
        podMonitorSelectorNilUsesHelmValues: false
        
        # Additional scrape configs for Istio
        additionalScrapeConfigs:
        - job_name: 'istio-mesh'
          kubernetes_sd_configs:
          - role: endpoints
            namespaces:
              names:
              - istio-system
          relabel_configs:
          - source_labels: [__meta_kubernetes_service_name, __meta_kubernetes_endpoint_port_name]
            action: keep
            regex: istio-telemetry;prometheus
        
        - job_name: 'envoy-stats'
          metrics_path: /stats/prometheus
          kubernetes_sd_configs:
          - role: pod
          relabel_configs:
          - source_labels: [__meta_kubernetes_pod_container_port_name]
            action: keep
            regex: '.*-envoy-prom'
      
      service:
        type: ClusterIP
        port: 9090
    
    grafana:
      enabled: true
      replicas: 1
      
      adminPassword: admin
      
      resources:
        requests:
          cpu: 100m
          memory: 256Mi
        limits:
          cpu: 500m
          memory: 512Mi
      
      persistence:
        enabled: true
        storageClassName: ebs-gp3
        size: 10Gi
      
      service:
        type: LoadBalancer
        port: 80
        annotations:
          service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
          external-dns.alpha.kubernetes.io/hostname: "grafana.${var.domain_name}"
      
      # Pre-configured dashboards
      dashboardProviders:
        dashboardproviders.yaml:
          apiVersion: 1
          providers:
          - name: 'default'
            orgId: 1
            folder: ''
            type: file
            disableDeletion: false
            editable: true
            options:
              path: /var/lib/grafana/dashboards/default
      
      dashboards:
        default:
          kubernetes-cluster:
            gnetId: 7249
            revision: 1
            datasource: Prometheus
          istio-mesh:
            gnetId: 7639
            revision: 1
            datasource: Prometheus
          istio-service:
            gnetId: 7636
            revision: 1
            datasource: Prometheus
          istio-workload:
            gnetId: 7630
            revision: 1
            datasource: Prometheus
          nginx-ingress:
            gnetId: 9614
            revision: 1
            datasource: Prometheus
          postgres:
            gnetId: 9628
            revision: 7
            datasource: Prometheus
          kafka:
            gnetId: 7589
            revision: 5
            datasource: Prometheus
      
      datasources:
        datasources.yaml:
          apiVersion: 1
          datasources:
          - name: Prometheus
            type: prometheus
            url: http://prometheus-server:80
            access: proxy
            isDefault: true
          - name: Jaeger
            type: jaeger
            url: http://jaeger-query.observability.svc.cluster.local:16686
            access: proxy
          - name: Loki
            type: loki
            url: http://loki:3100
            access: proxy
    
    alertmanager:
      alertmanagerSpec:
        replicas: 2
        
        resources:
          requests:
            cpu: 10m
            memory: 128Mi
          limits:
            cpu: 100m
            memory: 256Mi
        
        storage:
          volumeClaimTemplate:
            spec:
              storageClassName: ebs-gp3
              accessModes: ["ReadWriteOnce"]
              resources:
                requests:
                  storage: 10Gi
      
      config:
        global:
          resolve_timeout: 5m
        
        route:
          group_by: ['alertname', 'cluster', 'service']
          group_wait: 10s
          group_interval: 10s
          repeat_interval: 12h
          receiver: 'null'
          routes:
          - match:
              alertname: Watchdog
            receiver: 'null'
        
        receivers:
        - name: 'null'
    
    # Node exporter
    nodeExporter:
      enabled: true
    
    # Kube-state-metrics
    kubeStateMetrics:
      enabled: true
    
    # Prometheus operator
    prometheusOperator:
      resources:
        requests:
          cpu: 100m
          memory: 128Mi
        limits:
          cpu: 500m
          memory: 512Mi
    EOT
  ]

  depends_on = [
    kubernetes_namespace.monitoring,
    module.eks
  ]
}

# ServiceMonitor for microservices
resource "kubectl_manifest" "microservices_service_monitor" {
  count = var.enable_observability_stack ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: monitoring.coreos.com/v1
    kind: ServiceMonitor
    metadata:
      name: microservices-monitor
      namespace: ${var.microservices_namespace}
      labels:
        release: prometheus
    spec:
      selector:
        matchLabels:
          app: microservice
      endpoints:
      - port: metrics
        interval: 30s
        path: /metrics
  YAML

  depends_on = [
    helm_release.prometheus,
    kubernetes_namespace.microservices
  ]
}

# PrometheusRule for custom alerts
resource "kubectl_manifest" "microservices_alerts" {
  count = var.enable_observability_stack ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: monitoring.coreos.com/v1
    kind: PrometheusRule
    metadata:
      name: microservices-alerts
      namespace: monitoring
      labels:
        release: prometheus
    spec:
      groups:
      - name: microservices
        interval: 30s
        rules:
        - alert: HighErrorRate
          expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.05
          for: 5m
          labels:
            severity: critical
          annotations:
            summary: "High error rate detected"
            description: "Error rate is above 5% for {{ $labels.service }}"
        
        - alert: HighLatency
          expr: histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m])) > 1
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "High latency detected"
            description: "95th percentile latency is above 1s for {{ $labels.service }}"
        
        - alert: PodCrashLooping
          expr: rate(kube_pod_container_status_restarts_total[15m]) > 0
          for: 5m
          labels:
            severity: critical
          annotations:
            summary: "Pod is crash looping"
            description: "Pod {{ $labels.pod }} in namespace {{ $labels.namespace }} is crash looping"
        
        - alert: HighMemoryUsage
          expr: container_memory_usage_bytes / container_spec_memory_limit_bytes > 0.9
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "High memory usage"
            description: "Container {{ $labels.container }} is using more than 90% of its memory limit"
  YAML

  depends_on = [
    helm_release.prometheus
  ]
}
