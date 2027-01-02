variable "account_id" {
  description = "The only AWS account that this stack may change."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "account_id must have 12 digits."
  }
}

variable "region" {
  description = "AWS region."
  type        = string
}

variable "project" {
  description = "Value of the Project tag and prefix of resource names."
  type        = string
  default     = "devsecops-pipeline"
}

variable "repository_name" {
  description = "ECR repository for the service image."
  type        = string
  default     = "shipping-quote"
}

variable "github_subject" {
  description = "Exact OIDC subject that may publish images, in GitHub's immutable format."
  type        = string
  default     = "repo:dineTH2003-dev@217802327/devsecops-pipeline@1519639536:environment:aws-ecr"

  validation {
    condition     = can(regex("^repo:[^@/*?]+@[0-9]+/[^@/*?]+@[0-9]+:environment:[^*?]+$", var.github_subject))
    error_message = "github_subject must name one repository by ID and one environment, without wildcards."
  }
}

variable "monthly_budget_usd" {
  description = "Monthly cost that triggers the 100% alert."
  type        = number
}

variable "budget_email" {
  description = "Address that receives the budget alerts."
  type        = string
  sensitive   = true
}
