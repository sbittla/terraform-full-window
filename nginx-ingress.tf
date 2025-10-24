# NGINX Ingress Controller
resource "helm_release" "nginx_ingress" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  namespace  = "ingress-nginx"
  version    = "4.8.3"

  values = [
    <<-EOT
    controller:
      replicaCount: 3
      
      resources:
        requests:
          cpu: 100m
          memory: 128Mi
        limits:
          cpu: 1000m
          memory: 512Mi
      
      autoscaling:
        enabled: true
        minReplicas: 3
        maxReplicas: 11
        targetCPUUtilizationPercentage: 80
        targetMemoryUtilizationPercentage: 80
      
      service:
        type: LoadBalancer
        annotations:
          service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
          service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled: "true"
          service.beta.kubernetes.io/aws-load-balancer-backend-protocol: "tcp"
          external-dns.alpha.kubernetes.io/hostname: "ingress.${var.domain_name}"
      
      config:
        # Performance tuning
        use-gzip: "true"
        gzip-level: "5"
        enable-brotli: "true"
        
        # Security
        ssl-protocols: "TLSv1.2 TLSv1.3"
        ssl-ciphers: "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384"
        ssl-prefer-server-ciphers: "true"
        
        # Rate limiting
        limit-req-status-code: "429"
        limit-conn-status-code: "429"
        
        # Logging
        log-format-upstream: '{"time": "$time_iso8601", "remote_addr": "$remote_addr", "x_forwarded_for": "$proxy_add_x_forwarded_for", "request_id": "$req_id", "remote_user": "$remote_user", "bytes_sent": $bytes_sent, "request_time": $request_time, "status": $status, "vhost": "$host", "request_proto": "$server_protocol", "path": "$uri", "request_query": "$args", "request_length": $request_length, "duration": $request_time, "method": "$request_method", "http_referrer": "$http_referer", "http_user_agent": "$http_user_agent"}'
        
        # Proxy settings
        proxy-connect-timeout: "15"
        proxy-send-timeout: "600"
        proxy-read-timeout: "600"
        proxy-buffer-size: "16k"
        
        # Client settings
        client-body-buffer-size: "16k"
        client-body-timeout: "60"
        client-header-timeout: "60"
        
        # Keep-alive
        keep-alive-requests: "100"
        
        # CORS (if needed)
        enable-cors: "true"
        cors-allow-origin: "*"
        cors-allow-methods: "GET, POST, PUT, DELETE, OPTIONS"
        cors-allow-headers: "DNT,X-CustomHeader,Keep-Alive,User-Agent,X-Requested-With,If-Modified-Since,Cache-Control,Content-Type,Authorization"
      
      metrics:
        enabled: true
        serviceMonitor:
          enabled: true
        prometheusRule:
          enabled: true
      
      # Pod disruption budget
      podDisruptionBudget:
        enabled: true
        minAvailable: 2
      
      # Affinity rules for high availability
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app.kubernetes.io/name
                  operator: In
                  values:
                  - ingress-nginx
              topologyKey: kubernetes.io/hostname
    
    # Default backend
    defaultBackend:
      enabled: true
      replicaCount: 2
      resources:
        requests:
          cpu: 10m
          memory: 32Mi
        limits:
          cpu: 100m
          memory: 64Mi
    EOT
  ]

  depends_on = [
    kubernetes_namespace.ingress_nginx,
    module.eks
  ]
}

# Ingress for microservices
resource "kubectl_manifest" "microservices_ingress" {
  yaml_body = <<-YAML
    apiVersion: networking.k8s.io/v1
    kind: Ingress
    metadata:
      name: microservices-ingress
      namespace: ${var.microservices_namespace}
      annotations:
        kubernetes.io/ingress.class: nginx
        nginx.ingress.kubernetes.io/ssl-redirect: "true"
        nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
        nginx.ingress.kubernetes.io/rate-limit: "100"
        nginx.ingress.kubernetes.io/limit-rps: "10"
        nginx.ingress.kubernetes.io/limit-connections: "10"
        nginx.ingress.kubernetes.io/proxy-body-size: "10m"
        nginx.ingress.kubernetes.io/proxy-connect-timeout: "15"
        nginx.ingress.kubernetes.io/proxy-send-timeout: "600"
        nginx.ingress.kubernetes.io/proxy-read-timeout: "600"
        cert-manager.io/cluster-issuer: "letsencrypt-prod"
    spec:
      tls:
      - hosts:
        - app.${var.domain_name}
        secretName: microservices-tls-cert
      rules:
      - host: app.${var.domain_name}
        http:
          paths:
          - path: /api/users
            pathType: Prefix
            backend:
              service:
                name: user-service
                port:
                  number: 8080
          - path: /api/payments
            pathType: Prefix
            backend:
              service:
                name: payment-service
                port:
                  number: 8080
          - path: /api/credits
            pathType: Prefix
            backend:
              service:
                name: credit-service
                port:
                  number: 8080
          - path: /api/merchants
            pathType: Prefix
            backend:
              service:
                name: merchant-service
                port:
                  number: 8080
          - path: /health
            pathType: Exact
            backend:
              service:
                name: user-service
                port:
                  number: 8080
  YAML

  depends_on = [
    helm_release.nginx_ingress,
    kubernetes_namespace.microservices
  ]
}

# Rate limiting ConfigMap
resource "kubernetes_config_map" "nginx_rate_limit" {
  metadata {
    name      = "nginx-rate-limit-config"
    namespace = "ingress-nginx"
  }

  data = {
    "rate-limit.conf" = <<-EOF
      limit_req_zone $binary_remote_addr zone=api_limit:10m rate=100r/s;
      limit_req_zone $binary_remote_addr zone=payment_limit:10m rate=10r/s;
      limit_conn_zone $binary_remote_addr zone=conn_limit:10m;
    EOF
  }

  depends_on = [
    kubernetes_namespace.ingress_nginx
  ]
}
