 **Phase 2: Remote Backend Setup**.

> **Goal:** Configure an **Amazon S3 backend** so Terraform stores its state remotely instead of in a local `terraform.tfstate` file.

---

## 📋 Step 1: Create an S3 Bucket for Terraform State

You can do this from the AWS Console or AWS CLI.

### Using AWS CLI

Replace the bucket name with something globally unique.

```bash
aws s3api create-bucket \
    --bucket terraform-state-<your-name>-001 \
    --region ap-south-1
```

Example:

```bash
aws s3api create-bucket \
    --bucket terraform-state-sumanth-001 \
    --region ap-south-1
```

Verify:

```bash
aws s3 ls
```

Expected:

```text
terraform-state-sumanth-001
```

---

## 📋 Step 2: Enable Versioning

Versioning helps recover previous versions of the state file.

```bash
aws s3api put-bucket-versioning \
    --bucket terraform-state-sumanth-001 \
    --versioning-configuration Status=Enabled
```

Verify:

```bash
aws s3api get-bucket-versioning \
    --bucket terraform-state-sumanth-001
```

Expected:

```json
{
    "Status": "Enabled"
}
```

---

## 📋 Step 3: (Optional but Recommended) Enable Server-Side Encryption

```bash
aws s3api put-bucket-encryption \
    --bucket terraform-state-sumanth-001 \
    --server-side-encryption-configuration '{
      "Rules":[{
        "ApplyServerSideEncryptionByDefault":{
          "SSEAlgorithm":"AES256"
        }
      }]
    }'
```

---

## 📋 Step 4: Create `backend.tf`

Create a new file:

```text
backend.tf
```

Add:

```hcl
terraform {
  backend "s3" {
    bucket       = "terraform-state-sumanth-001"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    use_lockfile = true
    profile      = "terraform-project"
  }
}
```

### Explanation

| Parameter    | Meaning                             |
| ------------ | ----------------------------------- |
| bucket       | S3 bucket name                      |
| key          | Path where the state file is stored |
| region       | AWS region                          |
| use_lockfile | Enables native S3 state locking     |
| profile      | AWS CLI profile to use              |

---

## 📋 Step 5: Initialize the Backend

Run:

```bash
terraform init
```

Expected:

```text
Initializing the backend...

Successfully configured the backend "s3"!
```

Terraform will migrate from the local backend to the S3 backend.

If prompted:

```text
Do you want to copy existing state?
```

Choose:

```text
yes
```

If you already have a local state file and want to migrate it explicitly, you can use:

```bash
terraform init -migrate-state
```

---

## 📋 Step 6: Verify the Backend

Check your bucket:

```bash
aws s3 ls s3://terraform-state-sumanth-001/dev/
```

Expected:

```text
terraform.tfstate
terraform.tfstate.tflock
```

The lock file appears only while Terraform holds a lock during operations.

---

## 📋 Step 7: Verify Terraform

Run:

```bash
terraform plan
```

Expected:

```text
No changes.
```

This confirms Terraform is reading the state from S3.

---

## 📋 Step 8: Verify in AWS Console

Navigate to:

```
AWS Console
→ S3
→ terraform-state-sumanth-001
→ dev/
```

You should see:

```text
terraform.tfstate
```

---

# 📒 Notebook Notes

### Backend

* Backend stores Terraform state.
* Local backend is the default.
* S3 backend stores state remotely.
* One backend per Terraform configuration.

### S3 Backend

```hcl
terraform {
  backend "s3" {
    bucket       = "terraform-state-sumanth-001"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    use_lockfile = true
  }
}
```

### Commands

```bash
terraform init
terraform init -migrate-state
terraform plan
```

### Exam Tips

* `terraform init` initializes the backend.
* `terraform init -migrate-state` migrates existing state to a new backend.
* `use_lockfile = true` enables native S3 locking.
* Backend stores **state**, not infrastructure.

---

# 🎯 Before We Continue

Please complete these steps and let me know:

1. ✅ S3 bucket created
2. ✅ Versioning enabled
3. ✅ `backend.tf` created
4. ✅ `terraform init` successful
5. ✅ `terraform plan` successful
6. ✅ `terraform.tfstate` visible in your S3 bucket
