variable "aws_region" {
  description = "AWS region hosting the EKS cluster"
  type        = string
  default     = "ap-south-1"
}

variable "cluster_name" {
  description = "Target Amazon EKS cluster name"
  type        = string
  default     = "srinutechguru-eks"
}
