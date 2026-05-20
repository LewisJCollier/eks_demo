resource "aws_security_group" "c1_cluster" {
  provider    = aws.c1
  name_prefix = "${var.project_name}-c1-cluster-"
  description = "EKS control plane security group for cluster C1"
  vpc_id      = aws_vpc.c1.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c1-cluster-sg"
  }
}

resource "aws_security_group" "c1_node" {
  provider    = aws.c1
  name_prefix = "${var.project_name}-c1-node-"
  description = "Worker node security group for cluster C1"
  vpc_id      = aws_vpc.c1.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c1-node-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "c1_nodes_self" {
  provider                     = aws.c1
  security_group_id            = aws_security_group.c1_node.id
  referenced_security_group_id = aws_security_group.c1_node.id
  ip_protocol                  = "-1"
}

resource "aws_security_group" "c1_frontend_lb" {
  provider    = aws.c1
  name_prefix = "${var.project_name}-c1-frontend-lb-"
  description = "Security group for the public front-end load balancer in C1"
  vpc_id      = aws_vpc.c1.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c1-frontend-lb-sg"
  }
}

resource "aws_security_group_rule" "c1_cluster_from_nodes" {
  provider                 = aws.c1
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.c1_cluster.id
  source_security_group_id = aws_security_group.c1_node.id
}

resource "aws_security_group_rule" "c1_nodes_from_cluster" {
  provider                 = aws.c1
  type                     = "ingress"
  from_port                = 0
  to_port                  = 65535
  protocol                 = "-1"
  security_group_id        = aws_security_group.c1_node.id
  source_security_group_id = aws_security_group.c1_cluster.id
}

resource "aws_security_group_rule" "c1_nodes_from_frontend_lb" {
  provider                 = aws.c1
  type                     = "ingress"
  from_port                = local.nodeport_from
  to_port                  = local.nodeport_to
  protocol                 = "tcp"
  security_group_id        = aws_security_group.c1_node.id
  source_security_group_id = aws_security_group.c1_frontend_lb.id
}

resource "aws_security_group" "c2_cluster" {
  provider    = aws.c2
  name_prefix = "${var.project_name}-c2-cluster-"
  description = "EKS control plane security group for cluster C2"
  vpc_id      = aws_vpc.c2.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c2-cluster-sg"
  }
}

resource "aws_security_group" "c2_node" {
  provider    = aws.c2
  name_prefix = "${var.project_name}-c2-node-"
  description = "Worker node security group for cluster C2"
  vpc_id      = aws_vpc.c2.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c2-node-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "c2_nodes_self" {
  provider                     = aws.c2
  security_group_id            = aws_security_group.c2_node.id
  referenced_security_group_id = aws_security_group.c2_node.id
  ip_protocol                  = "-1"
}

resource "aws_security_group" "c2_api_lb" {
  provider    = aws.c2
  name_prefix = "${var.project_name}-c2-api-lb-"
  description = "Security group for the private HTTP gateway load balancer in C2"
  vpc_id      = aws_vpc.c2.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c2-api-lb-sg"
  }
}

resource "aws_security_group" "c2_redis_lb" {
  provider    = aws.c2
  name_prefix = "${var.project_name}-c2-redis-lb-"
  description = "Security group for the private Redis bridge load balancer in C2"
  vpc_id      = aws_vpc.c2.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-c2-redis-lb-sg"
  }
}

resource "aws_security_group_rule" "c2_cluster_from_nodes" {
  provider                 = aws.c2
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.c2_cluster.id
  source_security_group_id = aws_security_group.c2_node.id
}

resource "aws_security_group_rule" "c2_nodes_from_cluster" {
  provider                 = aws.c2
  type                     = "ingress"
  from_port                = 0
  to_port                  = 65535
  protocol                 = "-1"
  security_group_id        = aws_security_group.c2_node.id
  source_security_group_id = aws_security_group.c2_cluster.id
}

resource "aws_security_group_rule" "c2_nodes_from_api_lb" {
  provider                 = aws.c2
  type                     = "ingress"
  from_port                = local.nodeport_from
  to_port                  = local.nodeport_to
  protocol                 = "tcp"
  security_group_id        = aws_security_group.c2_node.id
  source_security_group_id = aws_security_group.c2_api_lb.id
}

resource "aws_security_group_rule" "c2_nodes_from_redis_lb" {
  provider                 = aws.c2
  type                     = "ingress"
  from_port                = local.nodeport_from
  to_port                  = local.nodeport_to
  protocol                 = "tcp"
  security_group_id        = aws_security_group.c2_node.id
  source_security_group_id = aws_security_group.c2_redis_lb.id
}

resource "aws_security_group_rule" "c2_api_lb_from_c1" {
  provider          = aws.c2
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  security_group_id = aws_security_group.c2_api_lb.id
  cidr_blocks       = [local.c2_bridge_source_cidr]
}

resource "aws_security_group_rule" "c2_redis_lb_from_c1" {
  provider          = aws.c2
  type              = "ingress"
  from_port         = 6379
  to_port           = 6379
  protocol          = "tcp"
  security_group_id = aws_security_group.c2_redis_lb.id
  cidr_blocks       = [local.c2_bridge_source_cidr]
}