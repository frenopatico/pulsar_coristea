###############################################################################
# Cluster 1 – Dual-homed (Network A + Network B), Global ZK, replication bridge
###############################################################################

terraform {
  required_version = ">= 1.5"
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.0"
    }
  }

  backend "local" {
    path = "terraform.tfstate"
  }
}

provider "kubernetes" {
  config_path    = var.kubeconfig_path
  config_context = var.kubeconfig_context
}

# ── Network (Multus NADs – both networks) ────────────────────────────────────
module "network" {
  source = "../../modules/network"

  namespace        = var.namespace
  enable_network_a = true
  enable_network_b = true

  network_a_subnet  = var.network_a_subnet
  network_a_gateway = var.network_a_gateway
  network_a_vlan_id = var.network_a_vlan_id
  network_b_subnet  = var.network_b_subnet
  network_b_gateway = var.network_b_gateway
  network_b_vlan_id = var.network_b_vlan_id
}

# ── Storage ──────────────────────────────────────────────────────────────────
module "storage" {
  source = "../../modules/storage"

  namespace           = var.namespace
  cluster_name        = "cluster1"
  storage_provisioner = var.storage_provisioner
}

# ── TLS ──────────────────────────────────────────────────────────────────────
module "tls" {
  source = "../../modules/tls"

  namespace    = var.namespace
  cluster_name = "cluster1"

  # Cluster 1 brokers need SANs for both network-specific service names
  broker_extra_san_dns = [
    "pulsar-broker-network-a.${var.namespace}.svc.cluster.local",
    "pulsar-broker-network-b.${var.namespace}.svc.cluster.local",
    "*.pulsar-broker-network-a.${var.namespace}.svc.cluster.local",
    "*.pulsar-broker-network-b.${var.namespace}.svc.cluster.local",
  ]
}

# ── Pulsar (ZK, Bookie, Broker + Global ZK) ─────────────────────────────────
module "pulsar" {
  source = "../../modules/pulsar"

  namespace    = var.namespace
  cluster_name = "cluster1"

  pulsar_image     = var.pulsar_image
  pulsar_image_tag = var.pulsar_image_tag

  # Dual-homed – attach both networks
  enable_network_a = true
  enable_network_b = true
  is_dual_homed    = true

  # Local ZK
  zookeeper_servers = join(",", [
    for i in range(3) :
    "pulsar-zookeeper-${i}.pulsar-zookeeper.${var.namespace}.svc.cluster.local:2181"
  ])

  # Global Configuration Store (shared across all clusters)
  configuration_store_servers = var.configuration_store_servers

  # Deploy the Global ZK on Cluster 1
  deploy_global_zookeeper   = true
  global_zookeeper_replicas = 3

  # TLS
  broker_tls_secret_name = module.tls.broker_tls_secret_name
  bookie_tls_secret_name = module.tls.bookie_tls_secret_name
  ca_tls_secret_name     = module.tls.ca_secret_name

  depends_on = [module.network, module.storage, module.tls]
}
