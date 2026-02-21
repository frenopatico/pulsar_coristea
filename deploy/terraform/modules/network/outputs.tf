output "network_a_nad_name" {
  description = "Name of the Network A NetworkAttachmentDefinition"
  value       = var.enable_network_a ? "pulsar-network-a" : ""
}

output "network_b_nad_name" {
  description = "Name of the Network B NetworkAttachmentDefinition"
  value       = var.enable_network_b ? "pulsar-network-b" : ""
}

output "multus_annotation" {
  description = "JSON annotation value for k8s.v1.cni.cncf.io/networks"
  value = jsonencode(compact([
    var.enable_network_a ? "pulsar-network-a" : "",
    var.enable_network_b ? "pulsar-network-b" : "",
  ]))
}
