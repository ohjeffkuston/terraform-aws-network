# Two-zone AWS network | Jeffrey Ikuoyemwen

Independent Terraform demonstration. No employer code or data.
The root defines one VPC, four subnets, one internet gateway, two route tables, one IPv4 default route and four associations. The first two available standard zones sorted by name are used. Review any zone changes in subsequent plans.

| Environment | VPC | Public A / B | Private A / B |
|---|---|---|---|
| staging | 10.20.0.0/16 | 10.20.0.0/24 and 10.20.1.0/24 | 10.20.10.0/24 and 10.20.11.0/24 |
| production | 10.30.0.0/16 | 10.30.0.0/24 and 10.30.1.0/24 | 10.30.10.0/24 and 10.30.11.0/24 |

Only the public table routes 0.0.0.0/0 through the internet gateway. Public IP assignment is off. A workload would need an appropriate public address and traffic rules to use that route. Private subnets have VPC-local routing only. No NAT, endpoints, compute, firewalls or application failover are included. Add workload security groups and an explicit egress design as required.

## Reproduce offline from this folder
Use Terraform 1.8 or later within 1.x.
```sh
terraform fmt -check -recursive
terraform -chdir=modules/addressing validate
terraform -chdir=modules/addressing test
```
Tests verify staging addresses and both tiers per zone, distinct production ranges and rejection of an invalid environment. See evidence.txt for local results.

## Check the root without AWS credentials
Internet access to the Terraform registry is required. Commit the generated .terraform.lock.hcl after reviewing it.
```sh
terraform init -backend=false
terraform validate
terraform test
```
The root test uses a mock provider for subnet counts, zone distribution, automatic IP settings, association count and default destination. The GitHub Actions workflow runs checks only. Local verification covered the offline commands only, because the registry was unreachable and the sandbox blocked the cached provider from opening a local socket.

## Optional AWS sandbox review
Use an authorized disposable AWS account and a short-lived AWS profile. Confirm the account and available zones. Use a clean state for each environment. Changing environment in existing state can replace infrastructure. For team use configure a protected, locked remote backend first.
```sh
aws sts get-caller-identity
terraform init
terraform workspace new staging
terraform plan -var='environment=staging' -out=review.tfplan
terraform show review.tfplan
```
Review all 13 expected additions and confirm each private association uses the private table. Stop at plan for a preview. Only if explicitly choosing to provision, run `terraform apply review.tfplan`. AWS usage may incur charges. Inspect subnet associations and routes in the VPC console. In the same staging workspace run `terraform plan -destroy -var='environment=staging' -out=cleanup.tfplan`, review, then `terraform apply cleanup.tfplan`. Verify cleanup. Keep state and plan files private.
