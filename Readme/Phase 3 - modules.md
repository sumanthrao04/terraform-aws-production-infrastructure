Passing values

It depends **where** you define the default value.

---

# Case 1: Default value in the Child Module ✅

Suppose in your child module (`modules/network/variables.tf`) you have:

```hcl
variable "name" {
  description = "Base name used for networking resources."
  type        = string

  default = "demo"

  validation {
    condition     = length(trimspace(var.name)) >= 3
    error_message = "Value must be at least 3 characters long."
  }
}
```

Then, in the root module, you can omit `name`:

```hcl
module "network" {
  source = "./modules/network"

  environment = var.environment
  vpc_cidr    = var.vpc_cidr
}
```

Terraform will automatically use:

```text
name = "demo"
```

inside the child module.

---

# Case 2: No Default Value (Your Current Code)

If your variable is:

```hcl
variable "name" {
  type = string
}
```

there is **no default**.

Then you **must** pass it:

```hcl
module "network" {
  source = "./modules/network"

  name = var.project_name
}
```

Otherwise Terraform will fail with an error similar to:

```text
The argument "name" is required, but no definition was found.
```

---

# Case 3: Default in the Root Module

Suppose your **root module** has:

```hcl
variable "project_name" {
  default = "banking"
}
```

and your module block is:

```hcl
module "network" {
  source = "./modules/network"

  name = var.project_name
}
```

Even though `project_name` has a default, you still write:

```hcl
name = var.project_name
```

Why?

Because:

* The **root variable** (`project_name`) and the **child variable** (`name`) are different variables.
* The child module cannot automatically read the root module's variables.
* The `module` block is what connects them.

---

## Visual Example

### Root Module

```hcl
variable "project_name" {
  default = "banking"
}

module "network" {
  source = "./modules/network"

  name = var.project_name
}
```

### Child Module

```hcl
variable "name" {
  type = string
}
```

Flow:

```text
Root Module
-------------------------
project_name = "banking"

        │
        ▼

module "network" {
    name = var.project_name
}

        │
        ▼

Child Module
-------------------------
variable "name"

Receives:
name = "banking"
```

---

# Terraform Associate Exam Rule

Remember these rules:

* ✅ **Child variable has a default** → Passing it from the root module is optional.
* ❌ **Child variable has no default** → The root module must provide a value.
* ✅ **Root variable has a default** → You still need to pass it to the child module if the child expects it.

In other words, a default value only makes **that specific variable** optional—it does **not** automatically make variables in other modules optional.


Your **`network`** is the **child module**.

Let's map it to your project.

## Your Project Structure

```text
terraform-aws-networking-modules-jenkins/
│
├── main.tf               ← Root Module
├── variables.tf          ← Root Module
├── outputs.tf            ← Root Module
├── terraform.tfvars      ← Root Module
├── providers.tf          ← Root Module
│
└── modules/
    └── network/          ← Child Module
        ├── main.tf
        ├── variables.tf
        ├── outputs.tf
        ├── vpc.tf
        ├── subnet.tf
        ├── nat.tf
        └── route-table.tf
```

---

# Root Module

Everything outside the `modules/` folder is the **Root Module**.

For example, your `main.tf`:

```hcl
locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
    ManagedBy   = "Terraform"
  }
}

module "network" {
  source = "./modules/network"

  name                    = var.project_name
  environment             = var.environment
  vpc_cidr                = var.vpc_cidr
  availability_zone_count = var.availability_zone_count

  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway

  common_tags = local.common_tags
}
```

This file belongs to the **Root Module**.

---

# Child Module

Everything inside

```text
modules/network/
```

is your **Child Module**.

Example:

```text
modules/
└── network/
      ├── variables.tf
      ├── main.tf
      ├── vpc.tf
      ├── subnet.tf
      └── outputs.tf
```

Inside `variables.tf` you might have:

```hcl
variable "name" {}

variable "environment" {}

variable "vpc_cidr" {}

variable "common_tags" {}
```

Those variables receive values from the root module.

---

# How the Data Flows

```text
                ROOT MODULE
          (main.tf, variables.tf)

project_name = "banking"
environment  = "dev"
vpc_cidr     = "10.0.0.0/16"

        │
        │
        ▼

module "network" {

    name        = var.project_name
    environment = var.environment
    vpc_cidr    = var.vpc_cidr
}

        │
        │ passes values
        ▼

        CHILD MODULE
     modules/network/

variable "name" {}
variable "environment" {}
variable "vpc_cidr" {}

        │
        ▼

Creates

✓ VPC
✓ Subnets
✓ Route Tables
✓ NAT Gateway
```

---

## Why is it called the Root Module?

Terraform always starts execution from the directory where you run:

```bash
terraform init
terraform plan
terraform apply
```

Suppose you're in:

```text
terraform-aws-networking-modules-jenkins/
```

and you run:

```bash
terraform apply
```

Terraform first reads:

```text
main.tf
variables.tf
providers.tf
outputs.tf
```

These files together make up the **Root Module**.

When Terraform reaches:

```hcl
module "network" {
  source = "./modules/network"
}
```

it enters the `modules/network` directory and loads the **Child Module**.

---


**Rule:**

* The directory where you run `terraform init`, `terraform plan`, or `terraform apply` is the **Root Module**.
* Any module referenced with a `module` block (using `source = ...`) is a **Child Module**.

In your case:

```text
terraform-aws-networking-modules-jenkins/   ← Root Module
│
├── main.tf
├── variables.tf
│
└── modules/
    └── network/                            ← Child Module
```

