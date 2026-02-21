###############################################################################
# TLS Module – Self-signed CA & per-component certificates for Pulsar
###############################################################################

terraform {
  required_providers {
    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
  }
}

# ── CA Private Key & Self-Signed Certificate ─────────────────────────────────
resource "tls_private_key" "ca" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P384"
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem = tls_private_key.ca.private_key_pem

  subject {
    common_name  = "Pulsar CA – ${var.cluster_name}"
    organization = var.tls_organization
  }

  validity_period_hours = var.ca_validity_hours
  is_ca_certificate     = true

  allowed_uses = [
    "cert_signing",
    "crl_signing",
    "digital_signature",
  ]
}

# ── Broker TLS Key & Certificate ─────────────────────────────────────────────
resource "tls_private_key" "broker" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P384"
}

resource "tls_cert_request" "broker" {
  private_key_pem = tls_private_key.broker.private_key_pem

  subject {
    common_name  = "pulsar-broker.${var.namespace}.svc.cluster.local"
    organization = var.tls_organization
  }

  dns_names = concat(
    [
      "pulsar-broker.${var.namespace}.svc.cluster.local",
      "pulsar-broker.${var.namespace}.svc",
      "pulsar-broker.${var.namespace}",
      "*.pulsar-broker.${var.namespace}.svc.cluster.local",
      "localhost",
    ],
    var.broker_extra_san_dns,
  )

  ip_addresses = concat(["127.0.0.1"], var.broker_extra_san_ips)
}

resource "tls_locally_signed_cert" "broker" {
  cert_request_pem   = tls_cert_request.broker.cert_request_pem
  ca_private_key_pem = tls_private_key.ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca.cert_pem

  validity_period_hours = var.cert_validity_hours

  allowed_uses = [
    "digital_signature",
    "key_encipherment",
    "server_auth",
    "client_auth",
  ]
}

# ── Bookie TLS Key & Certificate ─────────────────────────────────────────────
resource "tls_private_key" "bookie" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P384"
}

resource "tls_cert_request" "bookie" {
  private_key_pem = tls_private_key.bookie.private_key_pem

  subject {
    common_name  = "pulsar-bookie.${var.namespace}.svc.cluster.local"
    organization = var.tls_organization
  }

  dns_names = [
    "pulsar-bookie.${var.namespace}.svc.cluster.local",
    "*.pulsar-bookie.${var.namespace}.svc.cluster.local",
    "localhost",
  ]

  ip_addresses = ["127.0.0.1"]
}

resource "tls_locally_signed_cert" "bookie" {
  cert_request_pem   = tls_cert_request.bookie.cert_request_pem
  ca_private_key_pem = tls_private_key.ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca.cert_pem

  validity_period_hours = var.cert_validity_hours

  allowed_uses = [
    "digital_signature",
    "key_encipherment",
    "server_auth",
    "client_auth",
  ]
}

# ── Kubernetes Secrets ───────────────────────────────────────────────────────
resource "kubernetes_secret" "pulsar_ca" {
  metadata {
    name      = "pulsar-ca-tls"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of" = "pulsar"
      "app.kubernetes.io/component" = "tls"
    }
  }

  type = "Opaque"

  data = {
    "ca.crt" = tls_self_signed_cert.ca.cert_pem
  }
}

resource "kubernetes_secret" "broker_tls" {
  metadata {
    name      = "pulsar-broker-tls"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "broker"
    }
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = tls_locally_signed_cert.broker.cert_pem
    "tls.key" = tls_private_key.broker.private_key_pem
    "ca.crt"  = tls_self_signed_cert.ca.cert_pem
  }
}

resource "kubernetes_secret" "bookie_tls" {
  metadata {
    name      = "pulsar-bookie-tls"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "bookie"
    }
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = tls_locally_signed_cert.bookie.cert_pem
    "tls.key" = tls_private_key.bookie.private_key_pem
    "ca.crt"  = tls_self_signed_cert.ca.cert_pem
  }
}
