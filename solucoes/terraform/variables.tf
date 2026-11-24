variable "region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "lab-devsecops"
}

variable "admin_cidr" {
  description = "Faixa de IP autorizada para acesso administrativo (ex.: VPN da empresa)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "github_repo" {
  description = "Repositório autorizado a assumir a role via OIDC, no formato org/repo"
  type        = string
  default     = "SEU-USUARIO/lab-devsecops"
}
