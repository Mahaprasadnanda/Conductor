# Jenkins CI/CD on AWS

The pipeline runs checkout -> backend pytest (temporary Redis + SQLite) -> frontend npm ci/Oxlint/Vite build -> Docker build -> Trivy scan -> ECR push -> blue/green EC2 deployment. Only main deploys; other branches validate and scan.

## Security

- Jenkins and the application EC2 use IAM instance roles for ECR access. No long-lived AWS access keys are stored in Jenkins.
- The deployment private key and Slack incoming webhook are Jenkins credentials.
- Production secrets remain in /opt/conductor/.env with root ownership and mode 600, or in a secrets manager. Never commit secrets.
- Trivy blocks HIGH/CRITICAL findings. Review exceptions instead of disabling scanning.
- Restrict inbound SSH and Jenkins administration to trusted IPs. Do not expose database/cache ports. Add HTTPS before handling real user data.

## Operational notes

The health endpoint is /api/v1/health and depends on PostgreSQL and Redis. Jenkins tests use temporary Redis and SQLite. Blue/green slots share a production database, so migrations must run once and remain backward-compatible (expand/contract). Two application slots on one EC2 host do not provide host-level high availability.
