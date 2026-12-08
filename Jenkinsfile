pipeline {
    agent any
    options { timestamps(); disableConcurrentBuilds(); buildDiscarder(logRotator(numToKeepStr: '20')) }
    environment {
        AWS_DEFAULT_REGION = 'ap-south-1'
        ECR_REGISTRY = credentials('aws-ecr-registry')
        ECR_BACKEND_REPOSITORY = 'conductor-backend'
        ECR_FRONTEND_REPOSITORY = 'conductor-frontend'
        DEPLOY_HOST = credentials('conductor-deploy-host')
        DEPLOY_USER = 'ubuntu'
        SSH_CREDENTIALS = 'conductor-ec2-ssh'
        TRIVY_SEVERITY = 'CRITICAL,HIGH'
    }
    triggers { githubPush() }
    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script { env.IMAGE_TAG = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim() }
            }
        }
        stage('Backend tests') {
            steps { dir('backend') { sh '''python3 -m venv .ci-venv
. .ci-venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
pytest -q''' } }
        }
        stage('Frontend lint and build') {
            steps { dir('frontend') { sh 'npm ci && npm run lint && npm run build' } }
        }
        stage('Build images') {
            steps { sh '''docker build -t conductor-backend:${IMAGE_TAG} ./backend
docker build -t conductor-frontend:${IMAGE_TAG} ./frontend''' }
        }
        stage('Trivy vulnerability scan') {
            steps { sh '''trivy image --exit-code 1 --severity ${TRIVY_SEVERITY} conductor-backend:${IMAGE_TAG}
trivy image --exit-code 1 --severity ${TRIVY_SEVERITY} conductor-frontend:${IMAGE_TAG}''' }
        }
        stage('Push to ECR') {
            steps { sh '''aws ecr get-login-password --region "$AWS_DEFAULT_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
docker tag conductor-backend:${IMAGE_TAG} "$ECR_REGISTRY/$ECR_BACKEND_REPOSITORY:${IMAGE_TAG}"
docker tag conductor-frontend:${IMAGE_TAG} "$ECR_REGISTRY/$ECR_FRONTEND_REPOSITORY:${IMAGE_TAG}"
docker push "$ECR_REGISTRY/$ECR_BACKEND_REPOSITORY:${IMAGE_TAG}"
docker push "$ECR_REGISTRY/$ECR_FRONTEND_REPOSITORY:${IMAGE_TAG}"''' }
        }
        stage('Deploy blue/green') {
            when { branch 'main' }
            steps {
                sshagent(credentials: [env.SSH_CREDENTIALS]) {
                    sh '''scp -o StrictHostKeyChecking=yes deploy/scripts/deploy.sh "$DEPLOY_USER@$DEPLOY_HOST:/tmp/conductor-deploy.sh"
ssh -o StrictHostKeyChecking=yes "$DEPLOY_USER@$DEPLOY_HOST" "chmod +x /tmp/conductor-deploy.sh && /tmp/conductor-deploy.sh '$ECR_REGISTRY' '$AWS_DEFAULT_REGION' '$IMAGE_TAG'"'''
                }
            }
        }
    }
    post {
        success { echo "Conductor CI/CD completed for ${IMAGE_TAG}" }
        failure { echo 'Pipeline failed. Review stage logs and deployment rollback status.' }
        always { sh 'docker image prune -f || true'; cleanWs() }
    }
}
