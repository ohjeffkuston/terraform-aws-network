terraform {
  required_version = ">= 1.8, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 5.87.0"
    }
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  type    = string
  default = "staging"
}

provider "aws" {
  region = var.region
  default_tags {
    tags = { Project = "network-demo", Environment = var.environment, ManagedBy = "Terraform" }
  }
}

module "addressing" {
  source      = "./modules/addressing"
  environment = var.environment
}

data "aws_availability_zones" "active" {
  state = "available"
  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

resource "aws_vpc" "main" {
  cidr_block           = module.addressing.vpc
  enable_dns_hostnames = true
  tags                 = { Name = "demo-${var.environment}" }
}

resource "aws_subnet" "tier" {
  for_each                = module.addressing.subnets
  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value.cidr
  availability_zone       = sort(data.aws_availability_zones.active.names)[each.value.zone]
  map_public_ip_on_launch = false
  tags                    = { Name = "${var.environment}-${each.key}" }
}

resource "aws_internet_gateway" "edge" {
  vpc_id = aws_vpc.main.id
}

resource "aws_route_table" "tier" {
  for_each = toset(["public", "private"])
  vpc_id   = aws_vpc.main.id
  tags     = { Name = "${var.environment}-${each.key}" }
}

resource "aws_route" "internet" {
  route_table_id         = aws_route_table.tier["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.edge.id
}

resource "aws_route_table_association" "tier" {
  for_each       = module.addressing.subnets
  subnet_id      = aws_subnet.tier[each.key].id
  route_table_id = aws_route_table.tier[each.value.public ? "public" : "private"].id
}

output "subnet_ids" {
  value = { for key, subnet in aws_subnet.tier : key => subnet.id }
}
