mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-1b", "us-east-1a"] }
  }
}

run "check_network" {
  command = plan
  assert {
    condition = length(aws_subnet.tier) == 4 && length(distinct([
      for s in aws_subnet.tier : s.availability_zone
    ])) == 2 && alltrue([for s in aws_subnet.tier : !s.map_public_ip_on_launch])
    error_message = "Expected two zones, four subnets and no automatic public IPs."
  }
  assert {
    condition     = length(aws_route_table_association.tier) == 4 && aws_route.internet.destination_cidr_block == "0.0.0.0/0"
    error_message = "Check route associations and default route."
  }
}
