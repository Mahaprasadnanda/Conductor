# Conductor CI/CD deployment

Jenkins tests, builds and scans Docker images, pushes immutable commit-tagged images to ECR, then deploys to the inactive blue/green slot on EC2. PostgreSQL and Redis are shared durable services. Nginx routes traffic to the active frontend.

## First-time setup

1. Create ECR repos:
   - aws ecr create-repository --repository-name conductor-backend --image-tag-mutability IMMUTABLE --image-scanning-configuration scanOnPush=true --region ap-south-1
   - Repeat for conductor-frontend.
2. Run sudo bash deploy/scripts/bootstrap-ec2.sh on the application EC2.
3. Copy deploy/compose/production.yml to /opt/conductor/production.yml.
4. Create /opt/conductor/.env, owned by root and mode 600. Example values (URL-encode special characters in the DB password):
   - POSTGRES_USER=conductor
   - POSTGRES_PASSWORD=replace-with-long-random-password
   - POSTGRES_DB=conductor
   - DATABASE_URL=postgresql+asyncpg://conductor:URL_ENCODED_PASSWORD@postgres:5432/conductor
   - REDIS_URL=redis://redis:6379/0
   - JWT_SECRET_KEY=replace-with-long-random-secret
   - FRONTEND_URL=http://YOUR_EC2_HOST
   - CORS_ORIGINS=["http://YOUR_EC2_HOST"]
5. The first deployment targets blue; later deployments use the inactive slot. The old slot remains running for manual rollback.
6. Bootstrap uses HTTP for initial validation. Add HTTPS before handling real user data.

## Jenkins prerequisites and credentials

Use a Jenkins Multibranch Pipeline. Install GitHub integration, SSH Agent, Credentials Binding, and Workspace Cleanup plugins. The agent needs Git, Python 3 + venv, Node.js/npm, Docker Engine, AWS CLI, and Trivy.

Create credentials:
- aws-ecr-registry: Secret text containing the ECR registry hostname.
- conductor-deploy-host: Secret text containing the application EC2 private IP or DNS name.
- conductor-ec2-ssh: SSH private key for deployment user ubuntu.
- slack-webhook: Secret text containing a Slack incoming-webhook URL.

Configure GitHub webhook https://JENKINS_HOST/github-webhook/ and scan the repository. Only main deploys; other branches run CI and scanning.

## IAM

The Jenkins host/agent role needs ecr:GetAuthorizationToken on * and ECR upload/push actions on the two repository ARNs. The application EC2 instance role needs ecr:GetAuthorizationToken on * and ECR download/pull actions on the two repository ARNs. For a single-EC2 learning deployment, the host role must include both push and pull permissions.

Do not store AWS access keys in Jenkins or EC2. Restrict SSH and Jenkins administration to trusted IPs; prefer SSM/VPN. Do not expose PostgreSQL or Redis ports publicly.

## Health checks and migrations

The actual backend health endpoint is GET /api/v1/health; it returns status=ok only when PostgreSQL and Redis are both reachable. Backend slots set RUN_MIGRATIONS=false; Jenkins executes migrations once through the one-off migrate service before starting the candidate. Use backward-compatible expand/contract DB migrations so the active release remains compatible during rollout.


## Optional GitLab source integration

GitHub is the current canonical repository and webhook source. To show GitLab in the same workflow, create a GitLab mirror of this repository, install the Jenkins GitLab plugin, configure a Pipeline job to check out the GitLab mirror, and enable push plus merge-request triggers. Configure the GitLab project integration/webhook to call the Jenkins project endpoint and use a webhook secret. The existing Jenkins stages remain the build/test/scan/deploy implementation; this does not add a second GitLab CI pipeline.


## Install Jenkins on Ubuntu EC2

For a new controller, install Java 21 first, then Jenkins LTS using the official Jenkins apt repository. The current Jenkins Linux guide recommends at least 4 GB RAM and 50 GB disk for a small team; a tiny EC2 instance may run out of memory during Docker builds. AWS's current Free Tier is credit-based for new accounts and lasts up to six months or until credits are exhausted, so check the Billing console before treating an instance as free.

After Jenkins is installed, install the required plugins and configure the credentials above. The Jenkins service account needs access to Docker on the build host; add the jenkins user to the docker group only on a dedicated learning host, then restart Jenkins. Access the Jenkins UI only through a trusted IP, VPN, or SSH tunnel.

If Jenkins and the application share one EC2, set DEPLOY_HOST to the host's private address (or loopback for a local SSH setup), install the matching public key for the ubuntu user, and give the EC2 role the union of ECR push and pull permissions. For better isolation, use a separate application EC2 with its own pull-only role. In either layout, add the deployment host's verified SSH host key to the Jenkins agent known_hosts before using StrictHostKeyChecking=yes.

## Security group baseline

- Public web traffic: allow 80 and 443 only when the application is meant to be public.
- SSH: allow port 22 only from your current trusted IP or a tightly scoped security group.
- Jenkins UI: do not expose port 8080 to the whole internet; use a tunnel, VPN, or restricted ingress.
- Never expose PostgreSQL 5432 or Redis 6379 publicly.

## GitLab option

GitHub is the current canonical repository and webhook source. To show GitLab in the same workflow, mirror this repository to GitLab, install the Jenkins GitLab plugin, configure a Pipeline job to check out the GitLab mirror, and enable push plus merge-request triggers. Configure GitLab's Jenkins integration/webhook to call the Jenkins project endpoint and use a webhook secret. Jenkins remains the pipeline runner; this does not add a second GitLab CI pipeline.
