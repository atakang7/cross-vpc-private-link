output "service_name" {
  value = aws_vpc_endpoint_service.this.service_name
}

output "demo_private_ip" {
  value = try(aws_instance.demo[0].private_ip, null)
}
