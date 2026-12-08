# Jenkins CI/CD on AWS

The pipeline stages are Checkout -> Backend Tests -> Frontend Lint/Build -> Docker Build -> Trivy Scan -> ECR Push -> Blue/Green Deploy. Only `main` deploys; other branches run validation and scanning.

## Security

- Jenkins uses an attached IAM role for ECR push; the application EC2 uses a separate instance role for ECR pull.
- SSH private key is a Jenkins credential.
- Application secrets remain in a root-owned host environment file or a secret manager, never Git.
- Trivy fails builds on HIGH/CRITICAL findings; review exceptions rather than disabling scanning.
- Restrict SSH and Jenkins administration to trusted IPs; prefer SSM or VPN for administration.

## Caveats

Before production use, verify the actual FastAPI health route, production Compose definition, Nginx site configuration, persistent volumes, backup/restore, and DB migration policy. Two application slots on one EC2 host do not provide host-level high availability.
