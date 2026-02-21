variable "namespace" {
  description = "Kubernetes namespace"
  type        = string
  default     = "pulsar"
}

variable "cluster_name" {
  description = "Logical Pulsar cluster name"
  type        = string
}

variable "tls_organization" {
  description = "Organization name embedded in TLS certificates"
  type        = string
  default     = "PulsarGeoReplication"
}

variable "ca_validity_hours" {
  description = "Validity period of the CA certificate in hours"
  type        = number
  default     = 87600 # 10 years
}

variable "cert_validity_hours" {
  description = "Validity period of component certificates in hours"
  type        = number
  default     = 8760 # 1 year
}

variable "broker_extra_san_dns" {
  description = "Additional DNS SANs for broker certs (e.g. external/advertised hostnames)"
  type        = list(string)
  default     = []
}

variable "broker_extra_san_ips" {
  description = "Additional IP SANs for broker certs (e.g. Multus interface IPs)"
  type        = list(string)
  default     = []
}
