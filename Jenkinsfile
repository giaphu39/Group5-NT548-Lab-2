
pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        SONAR_HOST_URL = 'http://127.0.0.1:9000'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build') {
            steps {
                script {
                    env.IMAGE_TAG = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
                }
                sh '''
                    docker build --build-arg SERVICE=catalog -t "nt548/catalog:$IMAGE_TAG" app
                    docker build --build-arg SERVICE=gateway -t "nt548/gateway:$IMAGE_TAG" app
                '''
            }
        }

        stage('Test') {
            steps {
                sh '''
                    coverage erase
                    coverage run -m unittest discover -s app/tests -v
                    coverage xml -o coverage.xml
                '''
            }
        }

        stage('SonarQube Quality Gate') {
            steps {
                withCredentials([string(credentialsId: 'nt548-sonar-token', variable: 'SONAR_TOKEN')]) {
                    sh '''
                        set +x
                        docker run --rm --network host -v nt548_jenkins_home:/var/jenkins_home \
                          --user "$(id -u):$(id -g)" --workdir "$WORKSPACE" \
                          --env SONAR_HOST_URL --env SONAR_TOKEN --env SONAR_USER_HOME=/tmp/.sonar \
                          sonarsource/sonar-scanner-cli:11.5.0.2154_7.3.0 \
                          -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh 'bash ops/deploy.sh "$IMAGE_TAG"'
            }
        }

        stage('Smoke test') {
            steps {
                sh '''
                    kubectl --context kind-nt548 --namespace nt548-lab2 \
                      exec -i deployment/gateway -- python - < ops/smoke_test.py
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'coverage.xml', allowEmptyArchive: true
        }
    }
}
