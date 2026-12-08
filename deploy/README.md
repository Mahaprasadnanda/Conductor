# Conductor CI/CD deployment

This folder contains Jenkins deployment automation.

## Prerequisites

The target EC2 host needs Docker Engine + Compose, Nginx, AWS CLI, an EC2 instance role with ECR pull permissions, and `/opt/conductor/.env` with mode 600. Jenkins needs AWS push permissions and SSH access stored as a Jenkins credential. Never commit AWS keys, database passwords, JWT secrets, or Slack tokens.

The production Compose file must define two isolated application slots (`backend-blue`/`frontend-blue` and `backend-green`/`frontend-green`), shared durable PostgreSQL/Redis services, and health checks. Expose backend ports 8100/8200 and frontend ports 3100/3200 only on localhost. Do not copy development bind mounts or expose database ports publicly. Handle DB changes with backward-compatible expand/contract migrations.

## Jenkins credentials

- `aws-ecr-registry`: ECR registry hostname, e.g. `123456789012.dkr.ecr.ap-south-1.amazonaws.com`
- `conductor-deploy-host`: application EC2 public DNS or static IP
- `conductor-ec2-ssh`: SSH private key credential

Install AWS CLI, Docker, Trivy, Python 3, Node.js/npm, Git, SSH Agent and Workspace Cleanup plugins on the Jenkins agent. Prefer an attached IAM role for Jenkins ECR push permissions and an EC2 instance role for ECR pulls.

## Trigger

Set a GitHub webhook to `https://JENKINS_HOST/github-webhook/` and configure a Multibranch Pipeline or Pipeline-from-SCM job using this Jenkinsfile. Builds on `main` deploy; other branches validate only.

## Health-check contract

The script currently expects `GET /health` on the backend and `/healthz` on Nginx. Confirm the application's real health endpoint before enabling production deployment and configure Nginx `/healthz` accordingly.
