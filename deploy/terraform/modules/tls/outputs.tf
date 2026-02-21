output "ca_cert_pem" {
  description = "PEM-encoded CA certificate"
  value       = tls_self_signed_cert.ca.cert_pem
  sensitive   = true
}

output "broker_tls_secret_name" {
  value = kubernetes_secret.broker_tls.metadata[0].name
}

output "bookie_tls_secret_name" {
  value = kubernetes_secret.bookie_tls.metadata[0].name
}

output "ca_secret_name" {
  value = kubernetes_secret.pulsar_ca.metadata[0].name
}
