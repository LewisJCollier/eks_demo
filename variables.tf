variable "project_name" {
  description = "Prefix used for AWS resources in this demo deployment."
  type        = string
  default     = "sockshop-multicluster-demo"
}

variable "namespace" {
  description = "Kubernetes namespace used for the Sock Shop application."
  type        = string
  default     = "sock-shop"
}

variable "admin_cidr" {
  description = "Single client CIDR allowed to reach the front-end public load balancer and the EKS public API endpoints."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0))
    error_message = "admin_cidr must be a valid CIDR block, for example 203.0.113.10/32."
  }
}

variable "c1_region" {
  description = "AWS region for cluster C1."
  type        = string
  default     = "us-east-2"
}

variable "c2_region" {
  description = "AWS region for cluster C2."
  type        = string
  default     = "us-west-1"
}

variable "c1_cluster_name" {
  description = "Name of the EKS cluster in region C1."
  type        = string
  default     = "sockshop-c1"
}

variable "c2_cluster_name" {
  description = "Name of the EKS cluster in region C2."
  type        = string
  default     = "sockshop-c2"
}

variable "kubernetes_version" {
  description = "Kubernetes version used by both EKS clusters."
  type        = string
  default     = "1.29"
}

variable "c1_vpc_cidr" {
  description = "CIDR block for the C1 VPC."
  type        = string
  default     = "10.10.0.0/16"
}

variable "c2_vpc_cidr" {
  description = "CIDR block for the C2 VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "node_instance_type" {
  description = "EC2 instance type used by both managed node groups."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro", "t3.small", "t3.medium"], var.node_instance_type)
    error_message = "node_instance_type must be one of t2.micro, t3.micro, t3.small, or t3.medium for this demo."
  }
}

variable "c1_node_min_size" {
  description = "Minimum number of worker nodes in cluster C1."
  type        = number
  default     = 2
}

variable "c1_node_desired_size" {
  description = "Desired number of worker nodes in cluster C1."
  type        = number
  default     = 2
}

variable "c1_node_max_size" {
  description = "Maximum number of worker nodes in cluster C1."
  type        = number
  default     = 4
}

variable "c2_node_min_size" {
  description = "Minimum number of worker nodes in cluster C2."
  type        = number
  default     = 4
}

variable "c2_node_desired_size" {
  description = "Desired number of worker nodes in cluster C2."
  type        = number
  default     = 4
}

variable "c2_node_max_size" {
  description = "Maximum number of worker nodes in cluster C2."
  type        = number
  default     = 10
}

variable "allow_c1_to_c2" {
  description = "When true, the private C2 bridge ingress is sourced from C1. When false, the same ingress rules stay in place but are narrowed to local C2 source CIDRs so cross-region traffic is blocked."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Optional extra AWS tags applied to all resources."
  type        = map(string)
  default     = {}
}