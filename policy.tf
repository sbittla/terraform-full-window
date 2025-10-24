# Open Policy Agent (OPA) Gatekeeper
resource "helm_release" "opa_gatekeeper" {
  count = var.enable_opa ? 1 : 0

  name       = "gatekeeper"
  repository = "https://open-policy-agent.github.io/gatekeeper/charts"
  chart      = "gatekeeper"
  namespace  = "gatekeeper-system"
  version    = "3.14.0"
  create_namespace = true

  values = [
    <<-EOT
    replicas: 3
    
    audit:
      replicas: 2
      resources:
        limits:
          cpu: 1000m
          memory: 512Mi
        requests:
          cpu: 100m
          memory: 256Mi
    
    controllerManager:
      resources:
        limits:
          cpu: 1000m
          memory: 512Mi
        requests:
          cpu: 100m
          memory: 256Mi
    
    podAnnotations:
      prometheus.io/scrape: "true"
      prometheus.io/port: "8888"
    
    enableExternalData: true
    enableGeneratorResourceExpansion: true
    
    postInstall:
      labelNamespace:
        enabled: true
    EOT
  ]

  depends_on = [module.eks]
}

# OPA Constraint Template - Require resource limits
resource "kubectl_manifest" "opa_require_limits" {
  count = var.enable_opa ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: templates.gatekeeper.sh/v1
    kind: ConstraintTemplate
    metadata:
      name: k8srequireresourcelimits
    spec:
      crd:
        spec:
          names:
            kind: K8sRequireResourceLimits
      targets:
        - target: admission.k8s.gatekeeper.sh
          rego: |
            package k8srequireresourcelimits
            
            violation[{"msg": msg}] {
              container := input.review.object.spec.containers[_]
              not container.resources.limits.cpu
              msg := sprintf("Container %v must have CPU limits", [container.name])
            }
            
            violation[{"msg": msg}] {
              container := input.review.object.spec.containers[_]
              not container.resources.limits.memory
              msg := sprintf("Container %v must have memory limits", [container.name])
            }
  YAML

  depends_on = [helm_release.opa_gatekeeper]
}

# OPA Constraint - Enforce resource limits
resource "kubectl_manifest" "opa_enforce_limits" {
  count = var.enable_opa ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: constraints.gatekeeper.sh/v1beta1
    kind: K8sRequireResourceLimits
    metadata:
      name: must-have-limits
    spec:
      match:
        kinds:
          - apiGroups: [""]
            kinds: ["Pod"]
        namespaces:
          - microservices
  YAML

  depends_on = [kubectl_manifest.opa_require_limits]
}

# Kyverno Policy Engine
resource "helm_release" "kyverno" {
  count = var.enable_kyverno ? 1 : 0

  name       = "kyverno"
  repository = "https://kyverno.github.io/kyverno"
  chart      = "kyverno"
  namespace  = "kyverno"
  version    = "3.1.0"
  create_namespace = true

  values = [
    <<-EOT
    replicaCount: 3
    
    resources:
      limits:
        cpu: 1000m
        memory: 512Mi
      requests:
        cpu: 100m
        memory: 256Mi
    
    serviceMonitor:
      enabled: true
      labels:
        release: prometheus
    
    config:
      webhooks:
        - objectSelector:
            matchExpressions:
            - key: webhooks.kyverno.io/exclude
              operator: DoesNotExist
    
    admissionController:
      replicas: 3
      
      serviceMonitor:
        enabled: true
    
    backgroundController:
      enabled: true
      replicas: 2
    
    cleanupController:
      enabled: true
      replicas: 2
    
    reportsController:
      enabled: true
      replicas: 2
    EOT
  ]

  depends_on = [module.eks]
}

# Kyverno Policy - Require labels
resource "kubectl_manifest" "kyverno_require_labels" {
  count = var.enable_kyverno ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: kyverno.io/v1
    kind: ClusterPolicy
    metadata:
      name: require-labels
      annotations:
        policies.kyverno.io/title: Require Labels
        policies.kyverno.io/category: Best Practices
        policies.kyverno.io/severity: medium
        policies.kyverno.io/description: >-
          Require app, version, and owner labels on all resources
    spec:
      validationFailureAction: enforce
      background: true
      rules:
      - name: check-for-labels
        match:
          any:
          - resources:
              kinds:
              - Pod
              - Deployment
              - Service
              namespaces:
              - microservices
        validate:
          message: "Required labels are missing: app, version, owner"
          pattern:
            metadata:
              labels:
                app: "?*"
                version: "?*"
                owner: "?*"
  YAML

  depends_on = [helm_release.kyverno]
}

# Kyverno Policy - Add default network policy
resource "kubectl_manifest" "kyverno_add_network_policy" {
  count = var.enable_kyverno ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: kyverno.io/v1
    kind: ClusterPolicy
    metadata:
      name: add-default-network-policy
      annotations:
        policies.kyverno.io/title: Add Default Network Policy
        policies.kyverno.io/category: Security
        policies.kyverno.io/severity: high
    spec:
      rules:
      - name: default-deny-ingress
        match:
          any:
          - resources:
              kinds:
              - Namespace
        generate:
          apiVersion: networking.k8s.io/v1
          kind: NetworkPolicy
          name: default-deny-ingress
          namespace: "{{request.object.metadata.name}}"
          synchronize: true
          data:
            spec:
              podSelector: {}
              policyTypes:
              - Ingress
  YAML

  depends_on = [helm_release.kyverno]
}

# Kyverno Policy - Restrict container registries
resource "kubectl_manifest" "kyverno_restrict_registries" {
  count = var.enable_kyverno ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: kyverno.io/v1
    kind: ClusterPolicy
    metadata:
      name: restrict-image-registries
      annotations:
        policies.kyverno.io/title: Restrict Image Registries
        policies.kyverno.io/category: Security
        policies.kyverno.io/severity: high
    spec:
      validationFailureAction: enforce
      background: true
      rules:
      - name: validate-registries
        match:
          any:
          - resources:
              kinds:
              - Pod
              namespaces:
              - microservices
        validate:
          message: >-
            Images must come from approved registries:
            ghcr.io, gcr.io, or ECR
          pattern:
            spec:
              containers:
              - image: "ghcr.io/* | gcr.io/* | *.dkr.ecr.*.amazonaws.com/*"
  YAML

  depends_on = [helm_release.kyverno]
}

# Kyverno Policy - Disallow latest tag
resource "kubectl_manifest" "kyverno_disallow_latest_tag" {
  count = var.enable_kyverno ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: kyverno.io/v1
    kind: ClusterPolicy
    metadata:
      name: disallow-latest-tag
      annotations:
        policies.kyverno.io/title: Disallow Latest Tag
        policies.kyverno.io/category: Best Practices
        policies.kyverno.io/severity: medium
    spec:
      validationFailureAction: enforce
      background: true
      rules:
      - name: require-image-tag
        match:
          any:
          - resources:
              kinds:
              - Pod
              namespaces:
              - microservices
        validate:
          message: "Using 'latest' tag is not allowed"
          pattern:
            spec:
              containers:
              - image: "!*:latest"
  YAML

  depends_on = [helm_release.kyverno]
}
