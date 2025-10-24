# Elasticsearch
resource "helm_release" "elasticsearch" {
  count = var.enable_observability_stack ? 1 : 0

  name       = "elasticsearch"
  repository = "https://helm.elastic.co"
  chart      = "elasticsearch"
  namespace  = "logging"
  version    = "8.5.1"

  values = [
    <<-EOT
    replicas: 3
    minimumMasterNodes: 2
    
    esJavaOpts: "-Xmx2g -Xms2g"
    
    resources:
      requests:
        cpu: "500m"
        memory: "2Gi"
      limits:
        cpu: "1000m"
        memory: "4Gi"
    
    volumeClaimTemplate:
      accessModes: ["ReadWriteOnce"]
      storageClassName: ebs-gp3
      resources:
        requests:
          storage: 100Gi
    
    persistence:
      enabled: true
    
    # Index lifecycle management
    esConfig:
      elasticsearch.yml: |
        xpack.security.enabled: false
        xpack.monitoring.collection.enabled: true
        
        # Index settings
        action.auto_create_index: true
        
        # Cluster settings
        cluster.routing.allocation.disk.threshold_enabled: true
        cluster.routing.allocation.disk.watermark.low: 85%
        cluster.routing.allocation.disk.watermark.high: 90%
    
    # Anti-affinity to ensure replicas are on different nodes
    antiAffinity: "hard"
    
    # Node affinity for monitoring nodes
    nodeSelector:
      Workload: observability
    
    tolerations:
    - key: "monitoring"
      operator: "Equal"
      value: "true"
      effect: "NoSchedule"
    EOT
  ]

  depends_on = [
    kubernetes_namespace.logging,
    module.eks
  ]
}

# Kibana
resource "helm_release" "kibana" {
  count = var.enable_observability_stack ? 1 : 0

  name       = "kibana"
  repository = "https://helm.elastic.co"
  chart      = "kibana"
  namespace  = "logging"
  version    = "8.5.1"

  values = [
    <<-EOT
    replicas: 1
    
    elasticsearchHosts: "http://elasticsearch-master:9200"
    
    resources:
      requests:
        cpu: "100m"
        memory: "512Mi"
      limits:
        cpu: "1000m"
        memory: "1Gi"
    
    service:
      type: LoadBalancer
      port: 5601
      annotations:
        service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
        external-dns.alpha.kubernetes.io/hostname: "kibana.${var.domain_name}"
    
    kibanaConfig:
      kibana.yml: |
        server.name: kibana
        server.host: "0.0.0.0"
        elasticsearch.hosts: ["http://elasticsearch-master:9200"]
        
        # Monitoring
        monitoring.ui.container.elasticsearch.enabled: true
        
        # Logging
        logging.dest: stdout
        logging.quiet: false
    
    # Node affinity
    nodeSelector:
      Workload: observability
    
    tolerations:
    - key: "monitoring"
      operator: "Equal"
      value: "true"
      effect: "NoSchedule"
    EOT
  ]

  depends_on = [
    helm_release.elasticsearch
  ]
}

# Fluentd (DaemonSet for log collection)
resource "helm_release" "fluentd" {
  count = var.enable_observability_stack ? 1 : 0

  name       = "fluentd"
  repository = "https://fluent.github.io/helm-charts"
  chart      = "fluentd"
  namespace  = "logging"
  version    = "0.5.0"

  values = [
    <<-EOT
    kind: "DaemonSet"
    
    image:
      repository: "fluent/fluentd-kubernetes-daemonset"
      tag: "v1.16-debian-elasticsearch8-1"
    
    resources:
      requests:
        cpu: "100m"
        memory: "256Mi"
      limits:
        cpu: "500m"
        memory: "512Mi"
    
    env:
    - name: FLUENT_ELASTICSEARCH_HOST
      value: "elasticsearch-master"
    - name: FLUENT_ELASTICSEARCH_PORT
      value: "9200"
    - name: FLUENT_ELASTICSEARCH_SCHEME
      value: "http"
    - name: FLUENT_ELASTICSEARCH_LOGSTASH_PREFIX
      value: "logstash"
    - name: FLUENT_ELASTICSEARCH_LOGSTASH_FORMAT
      value: "true"
    - name: FLUENT_ELASTICSEARCH_LOGSTASH_DATEFORMAT
      value: "%Y.%m.%d"
    
    fileConfigs:
      01_sources.conf: |-
        <source>
          @type tail
          @id in_tail_container_logs
          path /var/log/containers/*.log
          pos_file /var/log/fluentd-containers.log.pos
          tag kubernetes.*
          read_from_head true
          <parse>
            @type json
            time_format %Y-%m-%dT%H:%M:%S.%NZ
          </parse>
        </source>
      
      02_filters.conf: |-
        <filter kubernetes.**>
          @type kubernetes_metadata
          @id filter_kube_metadata
          kubernetes_url "#{ENV['FLUENT_FILTER_KUBERNETES_URL'] || 'https://' + ENV.fetch('KUBERNETES_SERVICE_HOST') + ':' + ENV.fetch('KUBERNETES_SERVICE_PORT') + '/api'}"
          verify_ssl "#{ENV['KUBERNETES_VERIFY_SSL'] || true}"
          ca_file "#{ENV['KUBERNETES_CA_FILE']}"
        </filter>
        
        <filter kubernetes.**>
          @type parser
          key_name log
          reserve_data true
          remove_key_name_field true
          <parse>
            @type json
          </parse>
        </filter>
        
        <filter kubernetes.**>
          @type record_transformer
          <record>
            cluster_name ${var.project_name}
          </record>
        </filter>
      
      03_outputs.conf: |-
        <match kubernetes.**>
          @type elasticsearch
          @id out_es
          @log_level info
          include_tag_key true
          host "#{ENV['FLUENT_ELASTICSEARCH_HOST']}"
          port "#{ENV['FLUENT_ELASTICSEARCH_PORT']}"
          scheme "#{ENV['FLUENT_ELASTICSEARCH_SCHEME'] || 'http'}"
          ssl_verify "#{ENV['FLUENT_ELASTICSEARCH_SSL_VERIFY'] || 'false'}"
          reload_connections "#{ENV['FLUENT_ELASTICSEARCH_RELOAD_CONNECTIONS'] || 'true'}"
          logstash_prefix "#{ENV['FLUENT_ELASTICSEARCH_LOGSTASH_PREFIX'] || 'logstash'}"
          logstash_format true
          logstash_dateformat %Y.%m.%d
          type_name _doc
          <buffer>
            @type file
            path /var/log/fluentd-buffers/kubernetes.system.buffer
            flush_mode interval
            retry_type exponential_backoff
            flush_thread_count 2
            flush_interval 5s
            retry_forever
            retry_max_interval 30
            chunk_limit_size 2M
            queue_limit_length 8
            overflow_action block
          </buffer>
        </match>
    
    tolerations:
    - key: node-role.kubernetes.io/master
      effect: NoSchedule
    - key: node-role.kubernetes.io/control-plane
      effect: NoSchedule
    EOT
  ]

  depends_on = [
    helm_release.elasticsearch
  ]
}

# Curator for managing Elasticsearch indices
resource "kubectl_manifest" "elasticsearch_curator" {
  count = var.enable_observability_stack ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: batch/v1
    kind: CronJob
    metadata:
      name: elasticsearch-curator
      namespace: logging
    spec:
      schedule: "0 1 * * *"
      jobTemplate:
        spec:
          template:
            spec:
              restartPolicy: OnFailure
              containers:
              - name: curator
                image: bitnami/elasticsearch-curator:8.0.4
                args:
                - --config
                - /etc/curator/config.yml
                - /etc/curator/actions.yml
                volumeMounts:
                - name: config
                  mountPath: /etc/curator
              volumes:
              - name: config
                configMap:
                  name: elasticsearch-curator-config
              nodeSelector:
                Workload: observability
              tolerations:
              - key: "monitoring"
                operator: "Equal"
                value: "true"
                effect: "NoSchedule"
  YAML

  depends_on = [
    helm_release.elasticsearch,
    kubernetes_namespace.logging
  ]
}

# Curator ConfigMap
resource "kubernetes_config_map" "elasticsearch_curator" {
  count = var.enable_observability_stack ? 1 : 0

  metadata {
    name      = "elasticsearch-curator-config"
    namespace = "logging"
  }

  data = {
    "config.yml" = <<-EOF
      client:
        hosts:
          - elasticsearch-master
        port: 9200
        use_ssl: False
      logging:
        loglevel: INFO
    EOF

    "actions.yml" = <<-EOF
      actions:
        1:
          action: delete_indices
          description: Delete indices older than ${var.elasticsearch_retention_days} days
          options:
            ignore_empty_list: True
          filters:
          - filtertype: pattern
            kind: prefix
            value: logstash-
          - filtertype: age
            source: name
            direction: older
            timestring: '%Y.%m.%d'
            unit: days
            unit_count: ${var.elasticsearch_retention_days}
    EOF
  }

  depends_on = [
    kubernetes_namespace.logging
  ]
}
