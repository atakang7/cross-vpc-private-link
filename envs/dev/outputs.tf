output "private_dns_hello" {
  value = module.privatelink_consumer.private_dns_name
}

output "vpce_dns" {
  value = module.privatelink_consumer.endpoint_dns
}

output "vpn_endpoint" {
  value = module.client_vpn.endpoint_id
}

output "vpn_dns" {
  value = module.client_vpn.dns_name
}
