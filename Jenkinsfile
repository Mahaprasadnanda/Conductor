pipeline {
    agent any
    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }
    environment {
        AWS_DEFAULT_REGION = 'ap-south-1'
        ECR_REGISTRY = credentials('aws-ecr-registry')
        ECR_BACKEND_REPOSITORY = 'conductor-backend'
        ECR_FRONTEND_REPOSITORY = 'conductor-frontend'
        DEPLOY_HOST = credentials('conductor-deploy-host')
        DEPLOY_USER = 'ubuntu'
        SSH_CREDENTIALS = 'conductor-ec2-ssh'
        TRIVY_SEVERITY = 'HIGH,CRITICAL'
    }
    triggers { githubPush() }
    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.IMAGE_TAG = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
                }
            }
        }
        stage('Backend tests') {
            steps {
                sh '''
                  docker rm -f conductor-ci-redis >/dev/null 2>&1 || true
                  docker run -d --name conductor-ci-redis -p 127.0.0.1:6379:6379 redis:7-alpine
                  for attempt in $(seq 1 20); do
                    if docker exec conductor-ci-redis redis-cli ping | grep -q PONG; then break; fi
                    sleep 2
                  done
                  docker exec conductor-ci-redis redis-cli ping | grep -q PONG
                '''
                script {
                    try {
                        dir('backend') {
                            withEnv([
                                'DATABASE_URL=sqlite+aiosqlite:///:memory:',
                                'REDIS_URL=redis://127.0.0.1:6379/15',
                                'JWT_SECRET_KEY=ci-only-not-for-production',
                                'CORS_ORIGINS=["http://localhost:3000"]'
                            ]) {
                                sh '''
                                  python3 -m venv .ci-venv
                                  . .ci-venv/bin/activate
                                  pip install --upgrade pip
                                  pip install -r requirements.txt
                                  pytest -q
                                '''
                            }
                        }
                    } finally {
                        sh 'docker rm -f conductor-ci-redis >/dev/null 2>&1 || true'
                    }
                }
            }
        }
        stage('Frontend lint and build') {
            steps {
                dir('frontend') {
                    sh 'npm ci && npm run lint && npm run build'
                }
            }
        }
        stage('Build Docker images') {
            steps {
                sh '''
                  docker build -t conductor-backend:$IMAGE_TAG ./backend
                  docker build -t conductor-frontend:$IMAGE_TAG ./frontend
                '''
            }
        }
        stage('Trivy vulnerability scan') {
            steps {
                sh '''
                  trivy image --exit-code 1 --severity $TRIVY_SEVERITY conductor-backend:$IMAGE_TAG
                  trivy image --exit-code 1 --severity $TRIVY_SEVERITY conductor-frontend:$IMAGE_TAG
                '''
            }
        }
        stage('Push images to ECR') {
            steps {
                sh '''
                  aws ecr get-login-password --region "$AWS_DEFAULT_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
                  docker tag conductor-backend:$IMAGE_TAG "$ECR_REGISTRY/$ECR_BACKEND_REPOSITORY:$IMAGE_TAG"
                  docker tag conductor-frontend:$IMAGE_TAG "$ECR_REGISTRY/$ECR_FRONTEND_REPOSITORY:$IMAGE_TAG"
                  docker push "$ECR_REGISTRY/$ECR_BACKEND_REPOSITORY:$IMAGE_TAG"
                  docker push "$ECR_REGISTRY/$ECR_FRONTEND_REPOSITORY:$IMAGE_TAG"
                '''
            }
        }
        stage('Deploy blue/green') {
            when { branch 'main' }
            steps {
                sshagent(credentials: [env.SSH_CREDENTIALS]) {
                    sh '''
                      scp -o StrictHostKeyChecking=yes deploy/scripts/deploy.sh deploy/scripts/health-check.sh "$DEPLOY_USER@$DEPLOY_HOST:/tmp/"
                      ssh -o StrictHostKeyChecking=yes "$DEPLOY_USER@$DEPLOY_HOST" "sudo install -m 0750 /tmp/deploy.sh /usr/local/sbin/conductor-deploy && sudo install -m 0750 /tmp/health-check.sh /usr/local/sbin/conductor-health-check && sudo /usr/local/sbin/conductor-deploy '$ECR_REGISTRY' '$AWS_DEFAULT_REGION' '$IMAGE_TAG'"
                    '''
                }
            }
        }
    }
    post {
        success {
            echo 'Conductor CI/CD completed successfully.'
            withCredentials([string(credentialsId: 'slack-webhook', variable: 'SLACK_WEBHOOK')]) {
                sh '''curl -fsS -X POST -H 'Content-type: application/json' --data-binary "{\"text\":\"SUCCESS: Conductor build $BUILD_NUMBER ($IMAGE_TAG) - $BUILD_URL\"}" "$SLACK_WEBHOOK" >/dev/null || true'''
            }
        }
        failure {
            echo 'Pipeline failed. Inspect the stage logs and deployment rollback status.'
            withCredentials([string(credentialsId: 'slack-webhook', variable: 'SLACK_WEBHOOK')]) {
                sh '''curl -fsS -X POST -H 'Content-type: application/json' --data-binary "{\"text\":\"FAILURE: Conductor build $BUILD_NUMBER - $BUILD_URL\"}" "$SLACK_WEBHOOK" >/dev/null || true'''
            }
        }
        always {
            sh 'docker image prune -f || true'
            cleanWs()
        }
    }
}