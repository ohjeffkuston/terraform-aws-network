run "staging_layout" {
  command = plan
  variables { environment = "staging" }
  assert {
    condition = output.vpc == "10.20.0.0/16" && alltrue([
      for key, cidr in {
        public_a  = "10.20.0.0/24", public_b = "10.20.1.0/24",
        private_a = "10.20.10.0/24", private_b = "10.20.11.0/24"
      } : output.subnets[key].cidr == cidr
    ])
    error_message = "Staging addressing has changed."
  }
  assert {
    condition = alltrue([for zone in [0, 1] :
      length(distinct([for s in output.subnets : s.public if s.zone == zone])) == 2
    ])
    error_message = "Each zone needs both tiers."
  }
}
run "production_layout" {
  command = plan
  variables { environment = "production" }
  assert {
    condition = output.vpc == "10.30.0.0/16" && length(distinct([
      for s in output.subnets : s.cidr
    ])) == 4 && alltrue([for s in output.subnets : startswith(s.cidr, "10.30.")])
    error_message = "Expected four separate production networks."
  }
}
run "reject_typo" {
  command = plan
  variables { environment = "prodution" }
  expect_failures = [var.environment]
}
