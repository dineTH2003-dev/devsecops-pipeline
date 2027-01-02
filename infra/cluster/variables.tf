variable "account_id" {
  description = "The only AWS account that this stack may change."
  type        = string
}

variable "region" {
  description = "AWS region."
  type        = string
}

variable "operator_cidr" {
  description = "The one public address that may reach the Kubernetes API, such as 203.0.113.7/32."
  type        = string

  validation {
    condition     = can(cidrhost(var.operator_cidr, 0)) && endswith(var.operator_cidr, "/32")
    error_message = "operator_cidr must be a single IPv4 address ending in /32."
  }
}

variable "project" {
  description = "Value of the Project tag."
  type        = string
  default     = "devsecops-pipeline"
}

variable "name" {
  description = "Name of the cluster and prefix of its resources."
  type        = string
  default     = "devsecops-demo"
}

variable "repository_name" {
  description = "ECR repository from the foundation stack."
  type        = string
  default     = "shipping-quote"
}
