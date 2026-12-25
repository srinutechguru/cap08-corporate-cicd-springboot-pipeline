output "created_namespaces" {
  description = "List of Terraform-managed Kubernetes namespaces on AWS EKS"
  value       = [for ns in kubernetes_namespace.cap08_envs : ns.metadata[0].name]
}
