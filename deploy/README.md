# Apache Pulsar – Multi-Cluster Geo-Replication with Dual-Network Isolation

Deploy Apache Pulsar across 3 OpenShift clusters with dual-network (A/B) isolation
and geo-replication using Terraform (infrastructure) and Ansible (Pulsar setup).

## Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Network A (VLAN 100)                        │
│                                                                     │
│  ┌──────────────┐         ┌──────────────────────────┐              │
│  │  Cluster 2   │◄───────►│       Cluster 1          │              │
│  │ (Network A)  │         │   (Dual-Homed Bridge)    │              │
│  │              │         │                          │              │
│  │ • Broker     │         │ • Broker (A+B listeners) │              │
│  │ • Bookie     │         │ • Bookie                 │              │
│  │ • ZooKeeper  │         │ • ZooKeeper (local)      │              │
│  └──────────────┘         │ • Global ZooKeeper       │              │
│                           │   (Configuration Store)  │              │
│                           └────────────┬─────────────┘              │
└────────────────────────────────────────┼────────────────────────────┘
                                         │
┌────────────────────────────────────────┼────────────────────────────┐
│                         Network B (VLAN 200)                        │
│                                         │                           │
│                           ┌─────────────▼────────────┐              │
│                           │       Cluster 1          │              │
│                           │   (same pods, Network B  │              │
│                           │    interface via Multus)  │              │
│                           └─────────────┬────────────┘              │
│                                         │                           │
│  ┌──────────────┐                       │                           │
│  │  Cluster 3   │◄──────────────────────┘                           │
│  │ (Network B)  │                                                   │
│  │              │                                                   │
│  │ • Broker     │                                                   │
│  │ • Bookie     │                                                   │
│  │ • ZooKeeper  │                                                   │
│  └──────────────┘                                                   │
└─────────────────────────────────────────────────────────────────────┘
```

### Key Design Decisions

- **Cluster 1 is the replication bridge**: It is dual-homed on both Network A and
  Network B. Cluster 2 (Network A only) and Cluster 3 (Network B only) cannot
  communicate directly, so all geo-replication traffic between them flows through
  Cluster 1.
- **Global ZooKeeper (Configuration Store)** is hosted on Cluster 1 and reachable by
  all brokers via `configurationStoreServers`.
- **Multus CNI** is used to attach secondary network interfaces (Network A / Network B)
  to all Pulsar pods via `NetworkAttachmentDefinition` resources.
- **TLS** is enabled for all broker-to-broker, broker-to-bookie, and replication traffic.

## Directory Structure

```
deploy/
├── terraform/
│   ├── variables.tf                 # Shared variable definitions
│   ├── modules/
│   │   ├── network/                 # Multus NetworkAttachmentDefinitions
│   │   ├── storage/                 # StorageClasses & PVCs
│   │   ├── tls/                     # CA + component certificates & K8s secrets
│   │   └── pulsar/                  # ZooKeeper, Bookie, Broker StatefulSets
│   └── clusters/
│       ├── cluster1/                # Dual-homed (A+B), Global ZK
│       ├── cluster2/                # Network A only
│       └── cluster3/                # Network B only
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/hosts.yml
│   ├── group_vars/all.yml
│   ├── playbooks/
│   │   └── setup-geo-replication.yml
│   └── roles/
│       ├── pulsar-cluster-register/ # Registers all 3 clusters
│       ├── pulsar-tenant-setup/     # Creates multi-cluster tenant
│       └── pulsar-geo-replication/  # Creates namespace with replication
└── README.md
```

## Prerequisites

- 3 OpenShift clusters with Multus CNI installed
- `terraform` >= 1.5
- `ansible` >= 2.14
- `kubectl` configured with contexts: `cluster1`, `cluster2`, `cluster3`
- Network connectivity: Cluster 1 reachable from both Network A and Network B

## Usage

### 1. Deploy Infrastructure (Terraform)

Deploy each cluster sequentially, starting with Cluster 1 (which hosts the Global ZK):

```bash
# Cluster 1 (deploy first – hosts Global ZK)
cd deploy/terraform/clusters/cluster1
terraform init
terraform plan -out=plan.out
terraform apply plan.out

# Cluster 2
cd ../cluster2
terraform init
terraform plan -out=plan.out
terraform apply plan.out

# Cluster 3
cd ../cluster3
terraform init
terraform plan -out=plan.out
terraform apply plan.out
```

Override defaults with `-var` or a `.tfvars` file:

```bash
terraform apply -var="kubeconfig_path=/path/to/kubeconfig" \
                -var="network_a_subnet=10.100.0.0/24"
```

### 2. Configure Geo-Replication (Ansible)

After all 3 clusters are running:

```bash
cd deploy/ansible
ansible-playbook playbooks/setup-geo-replication.yml
```

This will:
1. Register `cluster1`, `cluster2`, `cluster3` in the Global Configuration Store
2. Create tenant `geo-tenant` authorized on all 3 clusters
3. Create namespace `geo-tenant/global-ns` with geo-replication enabled

### 3. Verify

```bash
# List clusters
kubectl --context=cluster1 -n pulsar exec pulsar-broker-0 -- \
  /pulsar/bin/pulsar-admin clusters list

# Check namespace replication
kubectl --context=cluster1 -n pulsar exec pulsar-broker-0 -- \
  /pulsar/bin/pulsar-admin namespaces get-clusters geo-tenant/global-ns
```

## Customization

| Variable | Default | Description |
|----------|---------|-------------|
| `namespace` | `pulsar` | Kubernetes namespace |
| `pulsar_image_tag` | `3.2.0` | Pulsar container image tag |
| `configuration_store_servers` | Cluster 1 Global ZK | Global ZK connect string |
| `network_a_subnet` | `10.100.0.0/24` | CIDR for Network A |
| `network_b_subnet` | `10.200.0.0/24` | CIDR for Network B |
| `bookie_journal_size` | `20Gi` | Bookie journal PVC size |
| `bookie_ledger_size` | `50Gi` | Bookie ledger PVC size |
| `zookeeper_data_size` | `20Gi` | ZooKeeper data PVC size |
