output "frontend_url" {
  description = "Browser URL for the public front-end in C1. Access is limited to admin_cidr."
  value       = try("http://${data.kubernetes_service.c1_frontend_public.status[0].load_balancer[0].ingress[0].hostname}", null)
}