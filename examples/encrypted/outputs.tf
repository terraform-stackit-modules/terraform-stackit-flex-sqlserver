output "instance_id" {
  description = "The ID of the encrypted SQLServer Flex instance created by the example."
  value       = module.encrypted_sqlserver.instance_id
}

output "edition" {
  description = "The edition of the encrypted instance."
  value       = module.encrypted_sqlserver.edition
}
