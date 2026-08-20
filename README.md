# demo-ecs-cluster

Terraform configuration for a demo Amazon ECS cluster using the **EC2 launch type**
(not Fargate). It provisions 7 EC2 instances as ECS container instances:

- 5 instances running the ECS-optimized **Amazon Linux 2023** AMI
- 2 instances running the ECS-optimized **Windows Server 2019** AMI
- Each instance uses a different instance size (see `ec2_instances` in [variables.tf](variables.tf))

Instances are launched into the account's **default VPC** and default subnets to keep
the demo self-contained, with an IAM role/instance profile that lets them register
with the ECS cluster automatically via `user_data`.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5.7
- An AWS account with a configured named profile (SSO or otherwise) that has
  permission to create EC2, ECS, and IAM resources
- The AWS CLI, if you're using SSO login (`aws sso login`)

## Files

| File              | Purpose                                                  |
|-------------------|-----------------------------------------------------------|
| `versions.tf`     | Terraform/provider version requirements                   |
| `providers.tf`    | AWS provider configuration (region + profile)              |
| `variables.tf`    | Input variables, including the 7-instance `ec2_instances` map |
| `main.tf`         | ECS cluster, IAM role, security group, and EC2 instances    |
| `outputs.tf`      | Cluster name/ARN and per-instance details                  |

## Step-by-step: running the code

### 1. Authenticate to AWS

If using AWS SSO:

```bash
aws sso login --profile <your-profile-name>
```

Otherwise, make sure a named profile with valid credentials exists in
`~/.aws/credentials` or `~/.aws/config`.

### 2. Set your variables

`aws_profile` has no default and must be supplied. Create a `terraform.tfvars`
file in this directory (it's already excluded from git by `.gitignore`):

```hcl
aws_region  = "us-east-2"
aws_profile = "<your-profile-name>"
```

Optionally override other variables in the same file, for example to enable
SSH/RDP access from your IP or attach an EC2 key pair:

```hcl
key_name          = "my-keypair"
admin_cidr_blocks = ["203.0.113.10/32"]
```

### 3. Initialize Terraform

Downloads the AWS provider plugin and sets up the working directory:

```bash
terraform init
```

### 4. Review the plan

```bash
terraform plan
```

Confirm it shows 7 `aws_instance` resources (5 Linux, 2 Windows), 1
`aws_ecs_cluster`, an IAM role/instance profile, and a security group.

### 5. Apply

```bash
terraform apply
```

Type `yes` when prompted. This will take a few minutes, especially for the
Windows instances.

### 6. Verify

```bash
terraform output instances
```

Or check the AWS Console: ECS → Clusters → `demo-ecs-cluster` → the 7
instances should appear as registered container instances once their ECS
agents finish bootstrapping (Windows instances take longer than Linux).

### 7. Tear down

When you're done, destroy everything to avoid ongoing charges:

```bash
terraform destroy
```

## Notes

- **Cost**: 7 running EC2 instances (including 2 Windows, which carry a
  licensing surcharge) will incur real hourly charges. Destroy the stack when
  you're not actively using it.
- **Access**: SSH (22) and RDP (3389) are closed by default. Set
  `admin_cidr_blocks` in your `terraform.tfvars` to open them from specific
  CIDRs, and `key_name` to attach a key pair for login.
- **State**: This config uses local state (`terraform.tfstate`) by default,
  which is gitignored. For anything beyond a personal demo, configure a
  remote backend (e.g., S3 + DynamoDB) instead.
- **Instance sizing**: Edit the `ec2_instances` map in `variables.tf` (or
  override it via `terraform.tfvars`) to change instance types. It must
  always contain exactly 5 `linux` and 2 `windows` entries — this is enforced
  by a variable validation rule.
