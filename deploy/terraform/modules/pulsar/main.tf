###############################################################################
# Pulsar Module – ZooKeeper, BookKeeper, Broker with dual-network & TLS
###############################################################################

terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
  }
}

locals {
  common_labels = {
    "app.kubernetes.io/part-of"  = "pulsar"
    "app.kubernetes.io/instance" = var.cluster_name
  }

  # Multus network annotation – list of NAD names for this cluster
  multus_networks = compact([
    var.enable_network_a ? "pulsar-network-a" : "",
    var.enable_network_b ? "pulsar-network-b" : "",
  ])

  multus_annotation = length(local.multus_networks) > 0 ? {
    "k8s.v1.cni.cncf.io/networks" = jsonencode(local.multus_networks)
  } : {}

  # Broker advertised listeners – Cluster 1 (dual-homed) exposes both networks
  broker_advertised_listeners = var.is_dual_homed ? join(",", [
    "pulsar://pulsar-broker-network-a.${var.namespace}.svc.cluster.local:6650",
    "pulsar+ssl://pulsar-broker-network-a.${var.namespace}.svc.cluster.local:6651",
    "pulsar://pulsar-broker-network-b.${var.namespace}.svc.cluster.local:6650",
    "pulsar+ssl://pulsar-broker-network-b.${var.namespace}.svc.cluster.local:6651",
  ]) : ""

  # TLS volume mounts shared across broker / bookie
  tls_volume_mounts = [
    {
      name      = "broker-tls"
      mountPath = "/pulsar/certs/broker"
      readOnly  = true
    },
    {
      name      = "ca-tls"
      mountPath = "/pulsar/certs/ca"
      readOnly  = true
    },
  ]

  tls_volumes = [
    {
      name = "broker-tls"
      secret = {
        secretName = var.broker_tls_secret_name
      }
    },
    {
      name = "ca-tls"
      secret = {
        secretName = var.ca_tls_secret_name
      }
    },
  ]
}

# ── Namespace ────────────────────────────────────────────────────────────────
resource "kubernetes_namespace" "pulsar" {
  metadata {
    name   = var.namespace
    labels = local.common_labels
  }
}

###############################################################################
# ZooKeeper StatefulSet
###############################################################################
resource "kubernetes_stateful_set" "zookeeper" {
  metadata {
    name      = "pulsar-zookeeper"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "zookeeper" })
  }

  spec {
    service_name = "pulsar-zookeeper"
    replicas     = var.zookeeper_replicas

    selector {
      match_labels = {
        "app.kubernetes.io/component" = "zookeeper"
        "app.kubernetes.io/instance"  = var.cluster_name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { "app.kubernetes.io/component" = "zookeeper" })
        annotations = local.multus_annotation
      }

      spec {
        container {
          name  = "zookeeper"
          image = "${var.pulsar_image}:${var.pulsar_image_tag}"

          command = ["bin/pulsar", "zookeeper"]

          port {
            name           = "client"
            container_port = 2181
          }
          port {
            name           = "follower"
            container_port = 2888
          }
          port {
            name           = "election"
            container_port = 3888
          }

          env {
            name  = "PULSAR_MEM"
            value = var.zookeeper_mem
          }

          volume_mount {
            name       = "zk-data"
            mount_path = "/pulsar/data/zookeeper"
          }

          resources {
            requests = {
              cpu    = var.zookeeper_cpu_request
              memory = var.zookeeper_memory_request
            }
            limits = {
              cpu    = var.zookeeper_cpu_limit
              memory = var.zookeeper_memory_limit
            }
          }

          liveness_probe {
            exec {
              command = ["bin/pulsar-zookeeper-ruok.sh"]
            }
            initial_delay_seconds = 20
            period_seconds        = 30
          }

          readiness_probe {
            exec {
              command = ["bin/pulsar-zookeeper-ruok.sh"]
            }
            initial_delay_seconds = 20
            period_seconds        = 10
          }
        }
      }
    }

    volume_claim_template {
      metadata {
        name = "zk-data"
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.zookeeper_storage_class
        resources {
          requests = {
            storage = var.zookeeper_data_size
          }
        }
      }
    }
  }
}

# ── ZooKeeper headless Service ───────────────────────────────────────────────
resource "kubernetes_service" "zookeeper" {
  metadata {
    name      = "pulsar-zookeeper"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "zookeeper" })
  }

  spec {
    cluster_ip = "None"
    selector = {
      "app.kubernetes.io/component" = "zookeeper"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "client"
      port = 2181
    }
    port {
      name = "follower"
      port = 2888
    }
    port {
      name = "election"
      port = 3888
    }
  }
}

###############################################################################
# Global ZooKeeper (Configuration Store) – only deployed on Cluster 1
###############################################################################
resource "kubernetes_stateful_set" "global_zookeeper" {
  count = var.deploy_global_zookeeper ? 1 : 0

  metadata {
    name      = "pulsar-global-zookeeper"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "global-zookeeper" })
  }

  spec {
    service_name = "pulsar-global-zookeeper"
    replicas     = var.global_zookeeper_replicas

    selector {
      match_labels = {
        "app.kubernetes.io/component" = "global-zookeeper"
        "app.kubernetes.io/instance"  = var.cluster_name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { "app.kubernetes.io/component" = "global-zookeeper" })
        annotations = local.multus_annotation
      }

      spec {
        container {
          name  = "global-zookeeper"
          image = "${var.pulsar_image}:${var.pulsar_image_tag}"

          command = ["bin/pulsar", "configuration-store"]

          port {
            name           = "client"
            container_port = 2184
          }

          env {
            name  = "PULSAR_MEM"
            value = var.zookeeper_mem
          }

          volume_mount {
            name       = "global-zk-data"
            mount_path = "/pulsar/data/global-zookeeper"
          }

          resources {
            requests = {
              cpu    = var.zookeeper_cpu_request
              memory = var.zookeeper_memory_request
            }
            limits = {
              cpu    = var.zookeeper_cpu_limit
              memory = var.zookeeper_memory_limit
            }
          }
        }
      }
    }

    volume_claim_template {
      metadata {
        name = "global-zk-data"
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.zookeeper_storage_class
        resources {
          requests = {
            storage = var.zookeeper_data_size
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "global_zookeeper" {
  count = var.deploy_global_zookeeper ? 1 : 0

  metadata {
    name      = "pulsar-global-zookeeper"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "global-zookeeper" })
  }

  spec {
    cluster_ip = "None"
    selector = {
      "app.kubernetes.io/component" = "global-zookeeper"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "client"
      port = 2184
    }
  }
}

###############################################################################
# BookKeeper (Bookie) StatefulSet
###############################################################################
resource "kubernetes_stateful_set" "bookie" {
  metadata {
    name      = "pulsar-bookie"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "bookie" })
  }

  spec {
    service_name = "pulsar-bookie"
    replicas     = var.bookie_replicas

    selector {
      match_labels = {
        "app.kubernetes.io/component" = "bookie"
        "app.kubernetes.io/instance"  = var.cluster_name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { "app.kubernetes.io/component" = "bookie" })
        annotations = local.multus_annotation
      }

      spec {
        container {
          name  = "bookie"
          image = "${var.pulsar_image}:${var.pulsar_image_tag}"

          command = ["bin/pulsar", "bookie"]

          port {
            name           = "bookie"
            container_port = 3181
          }

          env {
            name  = "PULSAR_MEM"
            value = var.bookie_mem
          }
          # TLS settings for Bookie
          env {
            name  = "BOOKIE_EXTRA_OPTS"
            value = "-Dtls.enabled=true -Dtls.provider=OpenSSL"
          }

          volume_mount {
            name       = "journal"
            mount_path = "/pulsar/data/bookkeeper/journal"
          }
          volume_mount {
            name       = "ledger"
            mount_path = "/pulsar/data/bookkeeper/ledgers"
          }
          volume_mount {
            name       = "bookie-tls"
            mount_path = "/pulsar/certs/bookie"
            read_only  = true
          }
          volume_mount {
            name       = "ca-tls"
            mount_path = "/pulsar/certs/ca"
            read_only  = true
          }

          resources {
            requests = {
              cpu    = var.bookie_cpu_request
              memory = var.bookie_memory_request
            }
            limits = {
              cpu    = var.bookie_cpu_limit
              memory = var.bookie_memory_limit
            }
          }

          liveness_probe {
            http_get {
              path = "/api/v1/bookie/is_ready"
              port = 8000
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }
        }

        volume {
          name = "bookie-tls"
          secret {
            secret_name = var.bookie_tls_secret_name
          }
        }
        volume {
          name = "ca-tls"
          secret {
            secret_name = var.ca_tls_secret_name
          }
        }
      }
    }

    volume_claim_template {
      metadata {
        name = "journal"
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.bookie_journal_storage_class
        resources {
          requests = {
            storage = var.bookie_journal_size
          }
        }
      }
    }

    volume_claim_template {
      metadata {
        name = "ledger"
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.bookie_ledger_storage_class
        resources {
          requests = {
            storage = var.bookie_ledger_size
          }
        }
      }
    }
  }
}

# ── Bookie headless Service ──────────────────────────────────────────────────
resource "kubernetes_service" "bookie" {
  metadata {
    name      = "pulsar-bookie"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "bookie" })
  }

  spec {
    cluster_ip = "None"
    selector = {
      "app.kubernetes.io/component" = "bookie"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "bookie"
      port = 3181
    }
  }
}

###############################################################################
# Broker StatefulSet
###############################################################################
resource "kubernetes_stateful_set" "broker" {
  metadata {
    name      = "pulsar-broker"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "broker" })
  }

  spec {
    service_name = "pulsar-broker"
    replicas     = var.broker_replicas

    selector {
      match_labels = {
        "app.kubernetes.io/component" = "broker"
        "app.kubernetes.io/instance"  = var.cluster_name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { "app.kubernetes.io/component" = "broker" })
        annotations = local.multus_annotation
      }

      spec {
        container {
          name  = "broker"
          image = "${var.pulsar_image}:${var.pulsar_image_tag}"

          command = ["bin/pulsar", "broker"]

          port {
            name           = "pulsar"
            container_port = 6650
          }
          port {
            name           = "pulsar-tls"
            container_port = 6651
          }
          port {
            name           = "http"
            container_port = 8080
          }
          port {
            name           = "https"
            container_port = 8443
          }

          env {
            name  = "PULSAR_MEM"
            value = var.broker_mem
          }
          env {
            name  = "clusterName"
            value = var.cluster_name
          }

          # ── Core broker configuration via env vars ─────────────────────
          # ZooKeeper connection (local)
          env {
            name  = "zookeeperServers"
            value = var.zookeeper_servers
          }
          # Global Configuration Store (shared across all clusters)
          env {
            name  = "configurationStoreServers"
            value = var.configuration_store_servers
          }

          # ── TLS configuration ──────────────────────────────────────────
          env {
            name  = "tlsEnabled"
            value = "true"
          }
          env {
            name  = "brokerServicePortTls"
            value = "6651"
          }
          env {
            name  = "webServicePortTls"
            value = "8443"
          }
          env {
            name  = "tlsCertificateFilePath"
            value = "/pulsar/certs/broker/tls.crt"
          }
          env {
            name  = "tlsKeyFilePath"
            value = "/pulsar/certs/broker/tls.key"
          }
          env {
            name  = "tlsTrustCertsFilePath"
            value = "/pulsar/certs/ca/ca.crt"
          }
          env {
            name  = "brokerClientTlsEnabled"
            value = "true"
          }
          env {
            name  = "brokerClientTrustCertsFilePath"
            value = "/pulsar/certs/ca/ca.crt"
          }
          env {
            name  = "brokerClientCertificateFilePath"
            value = "/pulsar/certs/broker/tls.crt"
          }
          env {
            name  = "brokerClientKeyFilePath"
            value = "/pulsar/certs/broker/tls.key"
          }

          # ── Geo-replication TLS ────────────────────────────────────────
          env {
            name  = "replicationTlsEnabled"
            value = "true"
          }

          # ── Advertised listeners (dual-homed for Cluster 1) ────────────
          dynamic "env" {
            for_each = var.is_dual_homed ? [1] : []
            content {
              name  = "advertisedListeners"
              value = local.broker_advertised_listeners
            }
          }
          dynamic "env" {
            for_each = var.broker_advertised_address != "" ? [1] : []
            content {
              name  = "advertisedAddress"
              value = var.broker_advertised_address
            }
          }

          volume_mount {
            name       = "broker-tls"
            mount_path = "/pulsar/certs/broker"
            read_only  = true
          }
          volume_mount {
            name       = "ca-tls"
            mount_path = "/pulsar/certs/ca"
            read_only  = true
          }

          resources {
            requests = {
              cpu    = var.broker_cpu_request
              memory = var.broker_memory_request
            }
            limits = {
              cpu    = var.broker_cpu_limit
              memory = var.broker_memory_limit
            }
          }

          liveness_probe {
            http_get {
              path = "/admin/v2/brokers/health"
              port = 8080
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }

          readiness_probe {
            http_get {
              path = "/admin/v2/brokers/health"
              port = 8080
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }
        }

        volume {
          name = "broker-tls"
          secret {
            secret_name = var.broker_tls_secret_name
          }
        }
        volume {
          name = "ca-tls"
          secret {
            secret_name = var.ca_tls_secret_name
          }
        }
      }
    }
  }
}

# ── Broker headless Service ──────────────────────────────────────────────────
resource "kubernetes_service" "broker" {
  metadata {
    name      = "pulsar-broker"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, { "app.kubernetes.io/component" = "broker" })
  }

  spec {
    cluster_ip = "None"
    selector = {
      "app.kubernetes.io/component" = "broker"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "pulsar"
      port = 6650
    }
    port {
      name = "pulsar-tls"
      port = 6651
    }
    port {
      name = "http"
      port = 8080
    }
    port {
      name = "https"
      port = 8443
    }
  }
}

# ── Network-specific Services for Cluster 1 (dual-homed bridge) ─────────────
resource "kubernetes_service" "broker_network_a" {
  count = var.is_dual_homed ? 1 : 0

  metadata {
    name      = "pulsar-broker-network-a"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, {
      "app.kubernetes.io/component" = "broker"
      "network-zone"                = "a"
    })
  }

  spec {
    selector = {
      "app.kubernetes.io/component" = "broker"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "pulsar"
      port = 6650
    }
    port {
      name = "pulsar-tls"
      port = 6651
    }
    port {
      name = "http"
      port = 8080
    }
    port {
      name = "https"
      port = 8443
    }
  }
}

resource "kubernetes_service" "broker_network_b" {
  count = var.is_dual_homed ? 1 : 0

  metadata {
    name      = "pulsar-broker-network-b"
    namespace = kubernetes_namespace.pulsar.metadata[0].name
    labels    = merge(local.common_labels, {
      "app.kubernetes.io/component" = "broker"
      "network-zone"                = "b"
    })
  }

  spec {
    selector = {
      "app.kubernetes.io/component" = "broker"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
    port {
      name = "pulsar"
      port = 6650
    }
    port {
      name = "pulsar-tls"
      port = 6651
    }
    port {
      name = "http"
      port = 8080
    }
    port {
      name = "https"
      port = 8443
    }
  }
}
