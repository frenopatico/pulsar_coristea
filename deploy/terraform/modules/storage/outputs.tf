output "bookie_journal_storage_class" {
  value = kubernetes_storage_class.bookie_journal.metadata[0].name
}

output "bookie_ledger_storage_class" {
  value = kubernetes_storage_class.bookie_ledger.metadata[0].name
}

output "zookeeper_storage_class" {
  value = kubernetes_storage_class.zookeeper.metadata[0].name
}

output "bookie_journal_pvc_names" {
  value = kubernetes_persistent_volume_claim.bookie_journal[*].metadata[0].name
}

output "bookie_ledger_pvc_names" {
  value = kubernetes_persistent_volume_claim.bookie_ledger[*].metadata[0].name
}

output "zookeeper_pvc_names" {
  value = kubernetes_persistent_volume_claim.zookeeper[*].metadata[0].name
}
