output "endpoint_id" {
  value = aws_vpc_endpoint.this.id
}

output "endpoint_dns" {
  value = aws_vpc_endpoint.this.dns_entry[0].dns_name
}

output "private_dns_name" {
  value = var.create_private_dns ? "${var.record_name}.${var.private_zone_name}" : null
}

output "endpoint_security_group_id" {
  value = aws_security_group.endpoint.id
}
