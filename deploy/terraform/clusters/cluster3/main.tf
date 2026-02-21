###############################################################################
# Cluster 3 – Isolated to Network B only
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

# ── Network (Multus NAD – Network B only) ────────────────────────────────────
module "network" {
  source = "../../modules/network"

  namespace        = var.namespace
  enable_network_a = false
  enable_network_b = true

  network_b_subnet  = var.network_b_subnet
  network_b_gateway = var.network_b_gateway
  network_b_vlan_id = var.network_b_vlan_id
}

# ── Storage ──────────────────────────────────────────────────────────────────
module "storage" {
  source = "../../modules/storage"

  namespace           = var.namespace
  cluster_name        = "cluster3"
  storage_provisioner = var.storage_provisioner
}

# ── TLS ──────────────────────────────────────────────────────────────────────
module "tls" {
  source = "../../modules/tls"

  namespace    = var.namespace
  cluster_name = "cluster3"
}

# ── Pulsar (ZK, Bookie, Broker) ──────────────────────────────────────────────
module "pulsar" {
  source = "../../modules/pulsar"

  namespace    = var.namespace
  cluster_name = "cluster3"

  pulsar_image     = var.pulsar_image
  pulsar_image_tag = var.pulsar_image_tag

  # Network B only
  enable_network_a = false
  enable_network_b = true
  is_dual_homed    = false

  # Advertised address on Network B for Cluster 3
  broker_advertised_address = "pulsar-broker.${var.namespace}.svc.cluster.local"

  # Local ZK
  zookeeper_servers = join(",", [
    for i in range(3) :
    "pulsar-zookeeper-${i}.pulsar-zookeeper.${var.namespace}.svc.cluster.local:2181"
  ])

  # Same global configurationStoreServers as all other clusters
  configuration_store_servers = var.configuration_store_servers

  # No global ZK on this cluster
  deploy_global_zookeeper = false

  # TLS
  broker_tls_secret_name = module.tls.broker_tls_secret_name
  bookie_tls_secret_name = module.tls.bookie_tls_secret_name
  ca_tls_secret_name     = module.tls.ca_secret_name

  depends_on = [module.network, module.storage, module.tls]
}
