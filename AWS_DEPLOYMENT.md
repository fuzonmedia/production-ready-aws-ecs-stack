# AWS Deployment Guide (Reference Implementation)

This guide documents a production-ready deployment flow with example placeholder values.

## 1. Terraform First Apply

1. Move into infra/terraform.
2. Copy and fill:
   - terraform.staging.tfvars.example -> terraform.staging.tfvars
   - backend-staging.hcl.example -> backend-staging.hcl
3. Run STAGING:
   - terraform init -backend-config=backend-staging.hcl -reconfigure
   - terraform apply -var-file=terraform.staging.tfvars
4. Run PROD similarly:
   - terraform init -backend-config=backend-prod.hcl -reconfigure
   - terraform apply -var-file=terraform.prod.tfvars

## 2. Export Deploy Variables

1. Copy deployment template:
   - scripts/.env.deploy.staging.example -> scripts/.env.deploy.staging
2. Fill placeholders from Terraform outputs and your app secrets.
3. Source:
   - source scripts/.env.deploy.staging

## 3. Deploy ECS Services

Run:

- ./scripts/deploy-ecs-local.sh

Script actions:

- builds API, worker, and frontend images
- pushes to ECR
- registers ECS task definitions
- runs migration task
- updates ECS services

## 4. GitHub Actions CD

The deploy workflow can run on push to main or manual dispatch.
Configure repository secrets and variables used by .github/workflows/deploy.yml.

## 5. Staging ACM, ALB, and Subdomain Details

For staging, use:

- domain_name = staging.example.com
- api_subdomain = api
- frontend URL = https://staging.example.com
- API URL = https://api.staging.example.com

ACM behavior in Terraform:

- certificate domain: staging.example.com
- SAN wildcard: *.staging.example.com

ALB behavior in Terraform:

- HTTPS listener uses the validated ACM certificate
- host rules route frontend and API traffic to different target groups

## 6. Configuration Values to Replace

Customize all placeholder values before deployment:

- domain_name values for staging and production
- AWS account placeholders (111122223333)
- DB passwords and API keys
- GitHub environment secrets
