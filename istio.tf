# Istio Base (CRDs)
resource "helm_release" "istio_base" {
  count = var.enable_istio ? 1 : 0

  name       = "istio-base"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "base"
  namespace  = "istio-system"
  version    = "1.20.0"
  create_namespace = false

  depends_on = [
    kubernetes_namespace.istio_system
  ]
}

# Istiod (Control Plane)
resource "helm_release" "istiod" {
  count = var.enable_istio ? 1 : 0

  name       = "istiod"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "istiod"
  namespace  = "istio-system"
  version    = "1.20.0"

  values = [
    <<-EOT
    global:
      proxy:
        resources:
          requests:
            cpu: 100m
            memory: 128Mi
          limits:
            cpu: 2000m
            memory: 1024Mi
    
    pilot:
      autoscaleEnabled: true
      autoscaleMin: 2
      autoscaleMax: 5
      resources:
        requests:
          cpu: 500m
          memory: 2048Mi
      
      traceSampling: 1.0
      
    telemetry:
      enabled: true
      v2:
        enabled: true
        prometheus:
          enabled: true
    
    meshConfig:
      enableTracing: true
      defaultConfig:
        tracing:
          zipkin:
            address: jaeger-collector.observability.svc.cluster.local:9411
          sampling: 100.0
      
      accessLogFile: /dev/stdout
      accessLogEncoding: JSON
      
      # Traffic management
      outboundTrafficPolicy:
        mode: ALLOW_ANY
    EOT
  ]

  depends_on = [
    helm_release.istio_base
  ]
}

# Istio Ingress Gateway
resource "helm_release" "istio_ingress" {
  count = var.enable_istio ? 1 : 0

  name       = "istio-ingress"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "gateway"
  namespace  = "istio-system"
  version    = "1.20.0"

  values = [
    <<-EOT
    service:
      type: LoadBalancer
      annotations:
        service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
        service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled: "true"
    
    autoscaling:
      enabled: true
      minReplicas: 2
      maxReplicas: 10
      targetCPUUtilizationPercentage: 80
    
    resources:
      requests:
        cpu: 100m
        memory: 128Mi
      limits:
        cpu: 2000m
        memory: 1024Mi
    EOT
  ]

  depends_on = [
    helm_release.istiod
  ]
}

# Kiali (Service Mesh Observability)
resource "helm_release" "kiali" {
  count = var.enable_istio ? 1 : 0

  name       = "kiali-server"
  repository = "https://kiali.org/helm-charts"
  chart      = "kiali-server"
  namespace  = "istio-system"
  version    = "1.77.0"

  values = [
    <<-EOT
    auth:
      strategy: anonymous
    
    deployment:
      replicas: 1
      resources:
        requests:
          cpu: 10m
          memory: 128Mi
        limits:
          cpu: 500m
          memory: 1024Mi
    
    external_services:
      prometheus:
        url: http://prometheus-server.monitoring.svc.cluster.local:80
      grafana:
        url: http://grafana.monitoring.svc.cluster.local:80
      tracing:
        enabled: true
        in_cluster_url: http://jaeger-query.observability.svc.cluster.local:16686
        url: http://jaeger-query.observability.svc.cluster.local:16686
    
    server:
      web_root: /kiali
    EOT
  ]

  depends_on = [
    helm_release.istiod
  ]
}

# Istio Gateway for microservices
resource "kubectl_manifest" "istio_gateway" {
  count = var.enable_istio ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: networking.istio.io/v1beta1
    kind: Gateway
    metadata:
      name: microservices-gateway
      namespace: ${var.microservices_namespace}
    spec:
      selector:
        istio: ingress
      servers:
      - port:
          number: 80
          name: http
          protocol: HTTP
        hosts:
        - "*"
        tls:
          httpsRedirect: true
      - port:
          number: 443
          name: https
          protocol: HTTPS
        hosts:
        - "*"
        tls:
          mode: SIMPLE
          credentialName: microservices-tls-cert
  YAML

  depends_on = [
    helm_release.istio_ingress,
    kubernetes_namespace.microservices
  ]
}

# Istio Virtual Service for routing
resource "kubectl_manifest" "istio_virtual_service" {
  count = var.enable_istio ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: networking.istio.io/v1beta1
    kind: VirtualService
    metadata:
      name: microservices-routes
      namespace: ${var.microservices_namespace}
    spec:
      hosts:
      - "*"
      gateways:
      - microservices-gateway
      http:
      - match:
        - uri:
            prefix: "/api/users"
        route:
        - destination:
            host: user-service
            port:
              number: 8080
          weight: 100
        retries:
          attempts: 3
          perTryTimeout: 2s
        timeout: 10s
      - match:
        - uri:
            prefix: "/api/payments"
        route:
        - destination:
            host: payment-service
            port:
              number: 8080
          weight: 100
        retries:
          attempts: 3
          perTryTimeout: 2s
        timeout: 10s
      - match:
        - uri:
            prefix: "/api/credits"
        route:
        - destination:
            host: credit-service
            port:
              number: 8080
          weight: 100
        retries:
          attempts: 3
          perTryTimeout: 2s
        timeout: 10s
      - match:
        - uri:
            prefix: "/api/merchants"
        route:
        - destination:
            host: merchant-service
            port:
              number: 8080
          weight: 100
        retries:
          attempts: 3
          perTryTimeout: 2s
        timeout: 10s
  YAML

  depends_on = [
    kubectl_manifest.istio_gateway
  ]
}

# Destination Rules for circuit breaking and load balancing
resource "kubectl_manifest" "istio_destination_rules" {
  count = var.enable_istio ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: networking.istio.io/v1beta1
    kind: DestinationRule
    metadata:
      name: microservices-circuit-breaker
      namespace: ${var.microservices_namespace}
    spec:
      host: "*.${var.microservices_namespace}.svc.cluster.local"
      trafficPolicy:
        connectionPool:
          tcp:
            maxConnections: 100
          http:
            http1MaxPendingRequests: 50
            http2MaxRequests: 100
            maxRequestsPerConnection: 2
        outlierDetection:
          consecutiveErrors: 5
          interval: 30s
          baseEjectionTime: 30s
          maxEjectionPercent: 50
          minHealthPercent: 40
        loadBalancer:
          simple: LEAST_REQUEST
        tls:
          mode: ISTIO_MUTUAL
  YAML

  depends_on = [
    helm_release.istiod,
    kubernetes_namespace.microservices
  ]
}

# Peer Authentication for mTLS
resource "kubectl_manifest" "peer_authentication" {
  count = var.enable_istio ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: security.istio.io/v1beta1
    kind: PeerAuthentication
    metadata:
      name: default
      namespace: ${var.microservices_namespace}
    spec:
      mtls:
        mode: STRICT
  YAML

  depends_on = [
    helm_release.istiod,
    kubernetes_namespace.microservices
  ]
}

# Authorization Policy
resource "kubectl_manifest" "authorization_policy" {
  count = var.enable_istio ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: security.istio.io/v1beta1
    kind: AuthorizationPolicy
    metadata:
      name: microservices-authz
      namespace: ${var.microservices_namespace}
    spec:
      action: ALLOW
      rules:
      - from:
        - source:
            namespaces: ["${var.microservices_namespace}", "istio-system"]
        to:
        - operation:
            methods: ["GET", "POST", "PUT", "DELETE"]
  YAML

  depends_on = [
    helm_release.istiod,
    kubernetes_namespace.microservices
  ]
}
