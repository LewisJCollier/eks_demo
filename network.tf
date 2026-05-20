resource "aws_vpc" "c1" {
  provider             = aws.c1
  cidr_block           = var.c1_vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-c1-vpc"
  }
}

resource "aws_subnet" "c1_public" {
  provider                = aws.c1
  count                   = 2
  vpc_id                  = aws_vpc.c1.id
  cidr_block              = local.c1_public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.c1.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                                           = "${var.project_name}-c1-public-${count.index + 1}"
    "kubernetes.io/role/elb"                       = "1"
    "kubernetes.io/cluster/${var.c1_cluster_name}" = "shared"
  }
}

resource "aws_subnet" "c1_private" {
  provider          = aws.c1
  count             = 2
  vpc_id            = aws_vpc.c1.id
  cidr_block        = local.c1_private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.c1.names[count.index]

  tags = {
    Name                                           = "${var.project_name}-c1-private-${count.index + 1}"
    "kubernetes.io/role/internal-elb"              = "1"
    "kubernetes.io/cluster/${var.c1_cluster_name}" = "shared"
  }
}

resource "aws_internet_gateway" "c1" {
  provider = aws.c1
  vpc_id   = aws_vpc.c1.id

  tags = {
    Name = "${var.project_name}-c1-igw"
  }
}

resource "aws_eip" "c1_nat" {
  provider = aws.c1
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-c1-nat-eip"
  }
}

resource "aws_nat_gateway" "c1" {
  provider      = aws.c1
  allocation_id = aws_eip.c1_nat.id
  subnet_id     = aws_subnet.c1_public[0].id

  tags = {
    Name = "${var.project_name}-c1-nat"
  }

  depends_on = [aws_internet_gateway.c1]
}

resource "aws_route_table" "c1_public" {
  provider = aws.c1
  vpc_id   = aws_vpc.c1.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.c1.id
  }

  tags = {
    Name = "${var.project_name}-c1-public-rt"
  }
}

resource "aws_route_table" "c1_private" {
  provider = aws.c1
  vpc_id   = aws_vpc.c1.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.c1.id
  }

  route {
    cidr_block                = aws_vpc.c2.cidr_block
    vpc_peering_connection_id = aws_vpc_peering_connection.c1_to_c2.id
  }

  tags = {
    Name = "${var.project_name}-c1-private-rt"
  }
}

resource "aws_route_table_association" "c1_public" {
  provider       = aws.c1
  count          = 2
  subnet_id      = aws_subnet.c1_public[count.index].id
  route_table_id = aws_route_table.c1_public.id
}

resource "aws_route_table_association" "c1_private" {
  provider       = aws.c1
  count          = 2
  subnet_id      = aws_subnet.c1_private[count.index].id
  route_table_id = aws_route_table.c1_private.id
}

resource "aws_vpc" "c2" {
  provider             = aws.c2
  cidr_block           = var.c2_vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-c2-vpc"
  }
}

resource "aws_subnet" "c2_public" {
  provider                = aws.c2
  count                   = 2
  vpc_id                  = aws_vpc.c2.id
  cidr_block              = local.c2_public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.c2.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                                           = "${var.project_name}-c2-public-${count.index + 1}"
    "kubernetes.io/role/elb"                       = "1"
    "kubernetes.io/cluster/${var.c2_cluster_name}" = "shared"
  }
}

resource "aws_subnet" "c2_private" {
  provider          = aws.c2
  count             = 2
  vpc_id            = aws_vpc.c2.id
  cidr_block        = local.c2_private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.c2.names[count.index]

  tags = {
    Name                                           = "${var.project_name}-c2-private-${count.index + 1}"
    "kubernetes.io/role/internal-elb"              = "1"
    "kubernetes.io/cluster/${var.c2_cluster_name}" = "shared"
  }
}

resource "aws_internet_gateway" "c2" {
  provider = aws.c2
  vpc_id   = aws_vpc.c2.id

  tags = {
    Name = "${var.project_name}-c2-igw"
  }
}

resource "aws_eip" "c2_nat" {
  provider = aws.c2
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-c2-nat-eip"
  }
}

resource "aws_nat_gateway" "c2" {
  provider      = aws.c2
  allocation_id = aws_eip.c2_nat.id
  subnet_id     = aws_subnet.c2_public[0].id

  tags = {
    Name = "${var.project_name}-c2-nat"
  }

  depends_on = [aws_internet_gateway.c2]
}

resource "aws_route_table" "c2_public" {
  provider = aws.c2
  vpc_id   = aws_vpc.c2.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.c2.id
  }

  tags = {
    Name = "${var.project_name}-c2-public-rt"
  }
}

resource "aws_route_table" "c2_private" {
  provider = aws.c2
  vpc_id   = aws_vpc.c2.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.c2.id
  }

  route {
    cidr_block                = aws_vpc.c1.cidr_block
    vpc_peering_connection_id = aws_vpc_peering_connection.c1_to_c2.id
  }

  tags = {
    Name = "${var.project_name}-c2-private-rt"
  }
}

resource "aws_route_table_association" "c2_public" {
  provider       = aws.c2
  count          = 2
  subnet_id      = aws_subnet.c2_public[count.index].id
  route_table_id = aws_route_table.c2_public.id
}

resource "aws_route_table_association" "c2_private" {
  provider       = aws.c2
  count          = 2
  subnet_id      = aws_subnet.c2_private[count.index].id
  route_table_id = aws_route_table.c2_private.id
}

resource "aws_vpc_peering_connection" "c1_to_c2" {
  provider    = aws.c1
  vpc_id      = aws_vpc.c1.id
  peer_vpc_id = aws_vpc.c2.id
  peer_region = var.c2_region
  auto_accept = false

  tags = {
    Name = "${var.project_name}-c1-to-c2"
  }
}

resource "aws_vpc_peering_connection_accepter" "c2_accept" {
  provider                  = aws.c2
  vpc_peering_connection_id = aws_vpc_peering_connection.c1_to_c2.id
  auto_accept               = true

  tags = {
    Name = "${var.project_name}-c2-accept-c1"
  }
}

resource "aws_vpc_peering_connection_options" "c1_requester" {
  provider                  = aws.c1
  vpc_peering_connection_id = aws_vpc_peering_connection.c1_to_c2.id

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  depends_on = [aws_vpc_peering_connection_accepter.c2_accept]
}

resource "aws_vpc_peering_connection_options" "c2_accepter" {
  provider                  = aws.c2
  vpc_peering_connection_id = aws_vpc_peering_connection.c1_to_c2.id

  accepter {
    allow_remote_vpc_dns_resolution = true
  }

  depends_on = [aws_vpc_peering_connection_accepter.c2_accept]
}

