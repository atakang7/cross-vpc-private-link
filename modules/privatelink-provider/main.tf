# Publishes the backend as a PrivateLink endpoint service: an internal NLB
# in front of the target group, exposed only to the allowed principals.

resource "aws_lb" "nlb" {
  name                             = "${var.name}-nlb"
  internal                         = true
  load_balancer_type               = "network"
  enable_cross_zone_load_balancing = true
  subnets                          = var.private_subnet_ids
  tags                             = { Name = "${var.name}-nlb" }
}

resource "aws_lb_target_group" "tg" {
  name        = "${var.name}-tg"
  port        = var.port
  protocol    = "TCP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    protocol = "TCP"
    port     = "traffic-port"
  }
}

resource "aws_lb_target_group_attachment" "attach" {
  count            = var.create_demo_instance ? 1 : 0
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.demo[0].id
  port             = var.port
}

resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.nlb.arn
  port              = var.port
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

resource "aws_vpc_endpoint_service" "this" {
  acceptance_required        = false # demo-only: tighten approval policy for production
  network_load_balancer_arns = [aws_lb.nlb.arn]
  tags                       = { Name = "${var.name}-vpce-svc" }
}

resource "aws_vpc_endpoint_service_allowed_principal" "allow" {
  for_each                = toset(var.allowed_principals)
  vpc_endpoint_service_id = aws_vpc_endpoint_service.this.id
  principal_arn           = each.value
}
