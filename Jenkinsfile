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
                // 비밀번호는 Jenkins Credentials에서 주입.
                // sshpass 없이 OpenSSH의 SSH_ASKPASS 기능으로 비밀번호를 전달한다 (OpenSSH 8.4 이상).
                withCredentials([usernamePassword(credentialsId: env.SSH_CREDENTIAL,
                                                  usernameVariable: 'DEPLOY_USER',
                                                  passwordVariable: 'SSH_PASSWORD')]) {
                    sh '''
                        set -e
                        JAR_FILE=$(ls build/libs/*.jar | grep -v -- '-plain.jar' | head -n 1)
                        SSH_OPTS="-o StrictHostKeyChecking=no -o PreferredAuthentications=password,keyboard-interactive -o PubkeyAuthentication=no"
                        TARGET="$DEPLOY_USER@$DEPLOY_HOST"

                        # 비밀번호를 출력하는 임시 askpass 스크립트 (비밀번호 자체는 파일에 쓰지 않음)
                        ASKPASS_FILE=$(mktemp)
                        trap 'rm -f "$ASKPASS_FILE"' EXIT
                        printf '%s\\n' '#!/bin/sh' 'echo "$SSH_PASSWORD"' > "$ASKPASS_FILE"
                        chmod 700 "$ASKPASS_FILE"
                        export SSH_ASKPASS="$ASKPASS_FILE" SSH_ASKPASS_REQUIRE=force DISPLAY=none

                        ssh $SSH_OPTS $TARGET "mkdir -p $DEPLOY_DIR"
                        scp $SSH_OPTS "$JAR_FILE" $TARGET:$DEPLOY_DIR/app.jar.new
                        scp $SSH_OPTS scripts/deploy.sh $TARGET:$DEPLOY_DIR/deploy.sh
                        ssh $SSH_OPTS $TARGET "chmod +x $DEPLOY_DIR/deploy.sh && $DEPLOY_DIR/deploy.sh $DEPLOY_DIR $APP_PORT"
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
