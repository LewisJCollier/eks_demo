resource "aws_iam_role" "eks_cluster" {
  provider = aws.c1
  name     = "${var.project_name}-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "eks_cluster" {
  provider   = aws.c1
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role" "eks_node" {
  provider = aws.c1
  name     = "${var.project_name}-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "eks_node" {
  provider = aws.c1
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
  ])

  role       = aws_iam_role.eks_node.name
  policy_arn = each.value
}

resource "aws_launch_template" "c1_nodes" {
  provider               = aws.c1
  name_prefix            = "${var.project_name}-c1-node-"
  update_default_version = true
  vpc_security_group_ids = [aws_security_group.c1_node.id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-c1-node"
    }
  }
}

resource "aws_launch_template" "c2_nodes" {
  provider               = aws.c2
  name_prefix            = "${var.project_name}-c2-node-"
  update_default_version = true
  vpc_security_group_ids = [aws_security_group.c2_node.id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-c2-node"
    }
  }
}

resource "aws_eks_cluster" "c1" {
  provider = aws.c1
  name     = var.c1_cluster_name
  role_arn = aws_iam_role.eks_cluster.arn
  version  = var.kubernetes_version

  vpc_config {
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = [var.admin_cidr]
    subnet_ids              = aws_subnet.c1_private[*].id
    security_group_ids      = [aws_security_group.c1_cluster.id]
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster]

  tags = {
    Name = var.c1_cluster_name
  }
}

resource "aws_eks_cluster" "c2" {
  provider = aws.c2
  name     = var.c2_cluster_name
  role_arn = aws_iam_role.eks_cluster.arn
  version  = var.kubernetes_version

  vpc_config {
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = [var.admin_cidr]
    subnet_ids              = aws_subnet.c2_private[*].id
    security_group_ids      = [aws_security_group.c2_cluster.id]
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster]

  tags = {
    Name = var.c2_cluster_name
  }
}

resource "aws_eks_node_group" "c1" {
  provider        = aws.c1
  cluster_name    = aws_eks_cluster.c1.name
  node_group_name = "${var.project_name}-c1-ng"
  node_role_arn   = aws_iam_role.eks_node.arn
  subnet_ids      = aws_subnet.c1_private[*].id
  capacity_type   = "ON_DEMAND"
  instance_types  = [var.node_instance_type]

  launch_template {
    id      = aws_launch_template.c1_nodes.id
    version = "$Latest"
  }

  scaling_config {
    desired_size = var.c1_node_desired_size
    max_size     = var.c1_node_max_size
    min_size     = var.c1_node_min_size
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [aws_iam_role_policy_attachment.eks_node, aws_eks_cluster.c1]

  tags = {
    Name = "${var.project_name}-c1-ng"
  }
}

resource "aws_eks_node_group" "c2" {
  provider        = aws.c2
  cluster_name    = aws_eks_cluster.c2.name
  node_group_name = "${var.project_name}-c2-ng"
  node_role_arn   = aws_iam_role.eks_node.arn
  subnet_ids      = aws_subnet.c2_private[*].id
  capacity_type   = "ON_DEMAND"
  instance_types  = [var.node_instance_type]

  launch_template {
    id      = aws_launch_template.c2_nodes.id
    version = "$Latest"
  }

  scaling_config {
    desired_size = var.c2_node_desired_size
    max_size     = var.c2_node_max_size
    min_size     = var.c2_node_min_size
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [aws_iam_role_policy_attachment.eks_node, aws_eks_cluster.c2]

  tags = {
    Name = "${var.project_name}-c2-ng"
  }
}

data "aws_eks_cluster_auth" "c1" {
  provider = aws.c1
  name     = aws_eks_cluster.c1.name
}

data "aws_eks_cluster_auth" "c2" {
  provider = aws.c2
  name     = aws_eks_cluster.c2.name
}

provider "kubernetes" {
  alias                  = "c1"
  host                   = aws_eks_cluster.c1.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.c1.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.c1.token
}

provider "kubernetes" {
  alias                  = "c2"
  host                   = aws_eks_cluster.c2.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.c2.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.c2.token
}

provider "kubectl" {
  alias                  = "c1"
  host                   = aws_eks_cluster.c1.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.c1.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.c1.token
  load_config_file       = false
}

provider "kubectl" {
  alias                  = "c2"
  host                   = aws_eks_cluster.c2.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.c2.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.c2.token
  load_config_file       = false
}