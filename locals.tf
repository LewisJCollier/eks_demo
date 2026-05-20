locals {
  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = "demo"
      Workload    = "sock-shop"
    }
  )

  c1_public_subnet_cidrs  = [cidrsubnet(var.c1_vpc_cidr, 8, 0), cidrsubnet(var.c1_vpc_cidr, 8, 1)]
  c1_private_subnet_cidrs = [cidrsubnet(var.c1_vpc_cidr, 8, 10), cidrsubnet(var.c1_vpc_cidr, 8, 11)]
  c2_public_subnet_cidrs  = [cidrsubnet(var.c2_vpc_cidr, 8, 0), cidrsubnet(var.c2_vpc_cidr, 8, 1)]
  c2_private_subnet_cidrs = [cidrsubnet(var.c2_vpc_cidr, 8, 10), cidrsubnet(var.c2_vpc_cidr, 8, 11)]
  c2_bridge_source_cidr   = var.allow_c1_to_c2 ? aws_vpc.c1.cidr_block : aws_vpc.c2.cidr_block

  nodeport_from = 30000
  nodeport_to   = 32767

  rendered_sockshop_yaml = replace(
    replace(
      replace(
        replace(
          data.http.sockshop_yaml.response_body,
          "beta.kubernetes.io/os: linux",
          "kubernetes.io/os: linux"
        ),
        "image: mongo\n",
        "image: mongo:4.4.29\n"
      ),
      "image: redis:alpine\n        ports:",
      "image: redis:7.2-alpine\n        args:\n        - --save\n        - \"\"\n        - --appendonly\n        - \"no\"\n        ports:"
    ),
    "        env:\n        - name: SESSION_REDIS\n          value: \"true\"\n",
    ""
  )

  api_gateway_nginx_config = <<-EOT
    worker_processes  1;

    events {
      worker_connections  1024;
    }

    http {
      server {
        listen 8080;

        location = /healthz {
          add_header Content-Type text/plain;
          return 200 "ok";
        }

        location /catalogue {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://catalogue;
        }

        location /tags {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://catalogue;
        }

        location /carts {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://carts;
        }

        location /orders {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://orders;
        }

        location /customers {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://user;
        }

        location /addresses {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://user;
        }

        location /cards {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://user;
        }

        location /login {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://user;
        }

        location /register {
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_pass http://user;
        }

        location / {
          add_header Content-Type text/plain;
          return 404 "route not exposed";
        }
      }
    }
  EOT
}