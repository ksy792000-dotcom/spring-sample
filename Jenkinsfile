pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        DEPLOY_HOST    = '172.30.0.10'
        DEPLOY_DIR     = '/home/rocky/spring-sample' // 배포 서버의 배포 경로
        SSH_CREDENTIAL = 'deploy-server-ssh'         // Jenkins Credentials ID (Username with password)
        APP_PORT       = '8081'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build') {
            steps {
                sh 'chmod +x gradlew'
                sh './gradlew clean bootJar --no-daemon'
            }
        }

        stage('Test') {
            steps {
                sh './gradlew test --no-daemon'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'build/test-results/test/*.xml'
                }
            }
        }

        stage('Archive') {
            steps {
                archiveArtifacts artifacts: 'build/libs/*.jar', excludes: 'build/libs/*-plain.jar', fingerprint: true
            }
        }

        stage('Deploy') {
            steps {
                // 비밀번호는 Jenkins Credentials에서 주입 (sshpass 필요: Jenkins 에이전트에 설치)
                withCredentials([usernamePassword(credentialsId: env.SSH_CREDENTIAL,
                                                  usernameVariable: 'DEPLOY_USER',
                                                  passwordVariable: 'SSHPASS')]) {
                    sh '''
                        set -e
                        JAR_FILE=$(ls build/libs/*.jar | grep -v -- '-plain.jar' | head -n 1)
                        SSH_OPTS="-o StrictHostKeyChecking=no"
                        TARGET="$DEPLOY_USER@$DEPLOY_HOST"

                        sshpass -e ssh $SSH_OPTS $TARGET "mkdir -p $DEPLOY_DIR"
                        sshpass -e scp $SSH_OPTS "$JAR_FILE" $TARGET:$DEPLOY_DIR/app.jar.new
                        sshpass -e scp $SSH_OPTS scripts/deploy.sh $TARGET:$DEPLOY_DIR/deploy.sh
                        sshpass -e ssh $SSH_OPTS $TARGET "chmod +x $DEPLOY_DIR/deploy.sh && $DEPLOY_DIR/deploy.sh $DEPLOY_DIR $APP_PORT"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "배포 성공: http://${env.DEPLOY_HOST}:${env.APP_PORT}"
        }
        failure {
            echo '빌드 또는 배포 실패'
        }
    }
}
