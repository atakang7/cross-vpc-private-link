output "hello_world_service_name" {
  description = "Pass this value to the consumer stack; do not share the provider state."
  value       = module.privatelink_provider.service_name
}

output "hello_world_demo_ip" {
  value = module.privatelink_provider.demo_private_ip
}
