locals {
  environments = toset(["dev", "qa", "perf", "uat", "pre-prod", "prod"])
}

resource "kubernetes_namespace" "cap08_envs" {
  for_each = local.environments

  metadata {
    name = "cap08-${each.key}"
    labels = {
      project     = "cap08-corporate-cicd"
      environment = each.key
      managed-by  = "terraform"
      owner       = "srinutechguru"
    }
  }
}
