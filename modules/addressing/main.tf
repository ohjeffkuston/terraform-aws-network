variable "environment" {
  type = string
  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Choose staging or production."
  }
}

locals {
  networks = {
    staging    = "10.20.0.0/16"
    production = "10.30.0.0/16"
  }
  vpc = local.networks[var.environment]
  layout = {
    public_a  = { zone = 0, index = 0, public = true }
    public_b  = { zone = 1, index = 1, public = true }
    private_a = { zone = 0, index = 10, public = false }
    private_b = { zone = 1, index = 11, public = false }
  }
}

output "vpc" {
  value = local.vpc
}

output "subnets" {
  value = {
    for name, spec in local.layout : name => merge(spec, {
      cidr = cidrsubnet(local.vpc, 8, spec.index)
    })
  }
}
