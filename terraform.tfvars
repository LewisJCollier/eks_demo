admin_cidr = "136.57.207.147/32"

c1_region       = "us-east-2"
c2_region       = "us-west-1"
c1_cluster_name = "sockshop-c1"
c2_cluster_name = "sockshop-c2"

node_instance_type = "t3.medium"

c1_node_min_size     = 2
c1_node_desired_size = 2
c1_node_max_size     = 4

c2_node_min_size     = 4
c2_node_desired_size = 10
c2_node_max_size     = 10

allow_c1_to_c2 = false