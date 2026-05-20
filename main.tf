provider "aws" {
  alias  = "c1"
  region = var.c1_region

  default_tags {
    tags = local.common_tags
  }
}

provider "aws" {
  alias  = "c2"
  region = var.c2_region

  default_tags {
    tags = local.common_tags
  }
}

data "http" "sockshop_yaml" {
  url = "https://raw.githubusercontent.com/microservices-demo/microservices-demo/master/deploy/kubernetes/complete-demo.yaml"
}

data "aws_availability_zones" "c1" {
  provider = aws.c1
  state    = "available"
}

data "aws_availability_zones" "c2" {
  provider = aws.c2
  state    = "available"
}