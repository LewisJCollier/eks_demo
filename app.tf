resource "kubernetes_namespace" "c1" {
  provider = kubernetes.c1

  metadata {
    name = var.namespace
  }

  depends_on = [aws_eks_node_group.c1]
}

resource "kubernetes_namespace" "c2" {
  provider = kubernetes.c2

  metadata {
    name = var.namespace
  }

  depends_on = [aws_eks_node_group.c2]
}

data "kubectl_file_documents" "c2_backend" {
  provider = kubectl.c2
  content = join("\n---\n", [
    for doc in split("\n---\n", local.rendered_sockshop_yaml) : trimspace(doc)
    if trimspace(doc) != ""
    && can(regex("namespace: sock-shop", doc))
    && !can(regex("name: front-end", doc))
    && !can(regex("kind: Namespace", doc))
  ])
}

resource "kubectl_manifest" "c2_backend" {
  provider   = kubectl.c2
  for_each   = data.kubectl_file_documents.c2_backend.manifests
  yaml_body  = each.value
  depends_on = [kubernetes_namespace.c2]
}

resource "kubernetes_config_map" "c2_api_gateway" {
  provider = kubernetes.c2

  metadata {
    name      = "cross-region-api-gateway-config"
    namespace = var.namespace
  }

  data = {
    "nginx.conf" = local.api_gateway_nginx_config
  }

  depends_on = [kubectl_manifest.c2_backend]
}

resource "kubernetes_deployment" "c2_api_gateway" {
  provider = kubernetes.c2

  metadata {
    name      = "cross-region-api-gateway"
    namespace = var.namespace
    labels = {
      app = "cross-region-api-gateway"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "cross-region-api-gateway"
      }
    }

    template {
      metadata {
        labels = {
          app = "cross-region-api-gateway"
        }
      }

      spec {
        container {
          name  = "nginx"
          image = "nginx:1.27-alpine"

          port {
            container_port = 8080
          }

          resources {
            limits = {
              cpu    = "100m"
              memory = "128Mi"
            }

            requests = {
              cpu    = "25m"
              memory = "64Mi"
            }
          }

          liveness_probe {
            http_get {
              path = "/healthz"
              port = 8080
            }

            initial_delay_seconds = 10
            period_seconds        = 10
          }

          readiness_probe {
            http_get {
              path = "/healthz"
              port = 8080
            }

            initial_delay_seconds = 5
            period_seconds        = 5
          }

          volume_mount {
            name       = "nginx-config"
            mount_path = "/etc/nginx/nginx.conf"
            sub_path   = "nginx.conf"
            read_only  = true
          }
        }

        volume {
          name = "nginx-config"

          config_map {
            name = kubernetes_config_map.c2_api_gateway.metadata[0].name

            items {
              key  = "nginx.conf"
              path = "nginx.conf"
            }
          }
        }
      }
    }
  }

  depends_on = [kubernetes_config_map.c2_api_gateway]
}

resource "kubernetes_service" "c2_api_gateway" {
  provider = kubernetes.c2

  metadata {
    name      = "cross-region-api-gateway"
    namespace = var.namespace
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-internal"        = "true"
      "service.beta.kubernetes.io/aws-load-balancer-security-groups" = aws_security_group.c2_api_lb.id
      "service.beta.kubernetes.io/aws-load-balancer-subnets"         = join(",", aws_subnet.c2_private[*].id)
    }
  }

  spec {
    selector = {
      app = "cross-region-api-gateway"
    }

    port {
      name        = "http"
      port        = 80
      target_port = 8080
    }

    type = "LoadBalancer"
  }

  depends_on = [kubernetes_deployment.c2_api_gateway]
}

resource "kubernetes_service" "c2_session_bridge" {
  provider = kubernetes.c2

  metadata {
    name      = "cross-region-session-db"
    namespace = var.namespace
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-internal"        = "true"
      "service.beta.kubernetes.io/aws-load-balancer-security-groups" = aws_security_group.c2_redis_lb.id
      "service.beta.kubernetes.io/aws-load-balancer-subnets"         = join(",", aws_subnet.c2_private[*].id)
    }
  }

  spec {
    selector = {
      name = "session-db"
    }

    port {
      name        = "redis"
      port        = 6379
      target_port = 6379
    }

    type = "LoadBalancer"
  }

  depends_on = [kubectl_manifest.c2_backend]
}

resource "time_sleep" "wait_for_c2_load_balancers" {
  create_duration = "90s"

  depends_on = [
    kubernetes_service.c2_api_gateway,
    kubernetes_service.c2_session_bridge,
  ]
}

data "kubernetes_service" "c2_api_gateway" {
  provider = kubernetes.c2

  metadata {
    name      = kubernetes_service.c2_api_gateway.metadata[0].name
    namespace = var.namespace
  }

  depends_on = [time_sleep.wait_for_c2_load_balancers]
}

data "kubernetes_service" "c2_session_bridge" {
  provider = kubernetes.c2

  metadata {
    name      = kubernetes_service.c2_session_bridge.metadata[0].name
    namespace = var.namespace
  }

  depends_on = [time_sleep.wait_for_c2_load_balancers]
}

resource "kubernetes_service" "c1_catalogue_bridge" {
  provider = kubernetes.c1

  metadata {
    name      = "catalogue"
    namespace = var.namespace
  }

  spec {
    type          = "ExternalName"
    external_name = data.kubernetes_service.c2_api_gateway.status[0].load_balancer[0].ingress[0].hostname

    port {
      port        = 80
      target_port = 80
    }
  }

  depends_on = [data.kubernetes_service.c2_api_gateway, kubernetes_namespace.c1]
}

resource "kubernetes_service" "c1_carts_bridge" {
  provider = kubernetes.c1

  metadata {
    name      = "carts"
    namespace = var.namespace
  }

  spec {
    type          = "ExternalName"
    external_name = data.kubernetes_service.c2_api_gateway.status[0].load_balancer[0].ingress[0].hostname

    port {
      port        = 80
      target_port = 80
    }
  }

  depends_on = [data.kubernetes_service.c2_api_gateway, kubernetes_namespace.c1]
}

resource "kubernetes_service" "c1_orders_bridge" {
  provider = kubernetes.c1

  metadata {
    name      = "orders"
    namespace = var.namespace
  }

  spec {
    type          = "ExternalName"
    external_name = data.kubernetes_service.c2_api_gateway.status[0].load_balancer[0].ingress[0].hostname

    port {
      port        = 80
      target_port = 80
    }
  }

  depends_on = [data.kubernetes_service.c2_api_gateway, kubernetes_namespace.c1]
}

resource "kubernetes_service" "c1_user_bridge" {
  provider = kubernetes.c1

  metadata {
    name      = "user"
    namespace = var.namespace
  }

  spec {
    type          = "ExternalName"
    external_name = data.kubernetes_service.c2_api_gateway.status[0].load_balancer[0].ingress[0].hostname

    port {
      port        = 80
      target_port = 80
    }
  }

  depends_on = [data.kubernetes_service.c2_api_gateway, kubernetes_namespace.c1]
}

resource "kubernetes_service" "c1_session_db_bridge" {
  provider = kubernetes.c1

  metadata {
    name      = "session-db"
    namespace = var.namespace
  }

  spec {
    type          = "ExternalName"
    external_name = data.kubernetes_service.c2_session_bridge.status[0].load_balancer[0].ingress[0].hostname

    port {
      port        = 6379
      target_port = 6379
    }
  }

  depends_on = [data.kubernetes_service.c2_session_bridge, kubernetes_namespace.c1]
}

data "kubectl_file_documents" "c1_frontend" {
  provider = kubectl.c1
  content = join("\n---\n", [
    for doc in split("\n---\n", local.rendered_sockshop_yaml) : trimspace(doc)
    if trimspace(doc) != ""
    && can(regex("kind: Deployment", doc))
    && can(regex("name: front-end", doc))
  ])
}

resource "kubectl_manifest" "c1_frontend" {
  provider  = kubectl.c1
  for_each  = data.kubectl_file_documents.c1_frontend.manifests
  yaml_body = each.value

  depends_on = [
    kubernetes_service.c1_catalogue_bridge,
    kubernetes_service.c1_carts_bridge,
    kubernetes_service.c1_orders_bridge,
    kubernetes_service.c1_user_bridge,
    kubernetes_service.c1_session_db_bridge,
  ]
}

resource "kubernetes_service" "c1_frontend_public" {
  provider = kubernetes.c1

  metadata {
    name      = "front-end-public"
    namespace = var.namespace
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-security-groups" = aws_security_group.c1_frontend_lb.id
      "service.beta.kubernetes.io/aws-load-balancer-subnets"         = join(",", aws_subnet.c1_public[*].id)
    }
  }

  spec {
    selector = {
      name = "front-end"
    }

    port {
      name        = "http"
      port        = 80
      target_port = 8079
    }

    type = "LoadBalancer"
  }

  depends_on = [kubectl_manifest.c1_frontend]
}

resource "time_sleep" "wait_for_c1_frontend" {
  create_duration = "90s"

  depends_on = [kubernetes_service.c1_frontend_public]
}

data "kubernetes_service" "c1_frontend_public" {
  provider = kubernetes.c1

  metadata {
    name      = kubernetes_service.c1_frontend_public.metadata[0].name
    namespace = var.namespace
  }

  depends_on = [time_sleep.wait_for_c1_frontend]
}