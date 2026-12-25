pipeline {
  agent any

  tools {
    jdk 'jdk17'
    maven 'maven3'
  }

  options {
    buildDiscarder(logRotator(numToKeepStr: '10'))
    disableConcurrentBuilds()
    timestamps()
  }

  environment {
    DOCKERHUB_USER = 'srinutechguru'
    IMAGE_NAME     = "${DOCKERHUB_USER}/cap08-corporate-cicd"
    IMAGE_TAG      = "v1.0.${BUILD_NUMBER}"
    SONAR_HOST     = 'http://localhost:9000'
    NEXUS_URL      = 'http://localhost:8081'
    TARGET_ENV     = 'dev'
    K8S_NAMESPACE  = "cap08-${TARGET_ENV}"
    ALERT_EMAIL    = 'srinutechguru@gmail.com'
    GIT_REPO       = 'https://github.com/srinutechguru/cap08-corporate-cicd-springboot-pipeline.git'
  }

  stages {
    stage('1. Git Checkout') {
      steps {
        git branch: 'main', url: "${GIT_REPO}"
      }
    }

    stage('2. Maven Compile') {
      steps {
        dir('app') {
          sh 'mvn -B clean compile'
        }
      }
    }

    stage('3. Unit Tests & JaCoCo Coverage') {
      steps {
        dir('app') {
          sh 'mvn -B test'
        }
      }
    }

    stage('4. Trivy Filesystem Scan') {
      steps {
        sh 'trivy fs --severity HIGH,CRITICAL --exit-code 0 --no-progress app/'
      }
    }

    stage('5. SonarQube Analysis') {
      steps {
        withCredentials([string(credentialsId: 'sonarqube-token', variable: 'SONAR_TOKEN')]) {
          sh """
            sonar-scanner \
              -Dsonar.projectKey=cap08-corporate-cicd \
              -Dsonar.sources=app/src/main \
              -Dsonar.tests=app/src/test \
              -Dsonar.java.binaries=app/target/classes \
              -Dsonar.coverage.jacoco.xmlReportPaths=app/target/site/jacoco/jacoco.xml \
              -Dsonar.host.url=${SONAR_HOST} \
              -Dsonar.login=\$SONAR_TOKEN || true
          """
        }
      }
    }

    stage('6. SonarQube Quality Gate') {
      steps {
        timeout(time: 3, unit: 'MINUTES') {
          waitForQualityGate abortPipeline: false
        }
      }
    }

    stage('7. Package JAR') {
      steps {
        dir('app') {
          sh 'mvn -B package -DskipTests'
        }
      }
    }

    stage('8. Publish Artifact to Nexus 3') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'nexus-creds', usernameVariable: 'NEXUS_USER', passwordVariable: 'NEXUS_PASS')]) {
          dir('app') {
            sh """
              mvn -B deploy -DskipTests \
                -Dnexus.url=${NEXUS_URL} \
                -DaltDeploymentRepository=maven-snapshots::default::${NEXUS_URL}/repository/maven-snapshots/ || \
                echo "[WARN] Nexus deploy skipped (configure maven-snapshots credentials in settings.xml)."
            """
          }
        }
      }
    }

    stage('9. Build & Tag Docker Image') {
      steps {
        sh "docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -t ${IMAGE_NAME}:latest ./app"
      }
    }

    stage('10. Trivy Container Image Scan') {
      steps {
        sh "trivy image --severity HIGH,CRITICAL --exit-code 0 --no-progress ${IMAGE_NAME}:${IMAGE_TAG}"
      }
    }

    stage('11. Push Image to Docker Hub') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'DH_USER', passwordVariable: 'DH_PASS')]) {
          sh 'echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin'
          sh "docker push ${IMAGE_NAME}:${IMAGE_TAG} && docker push ${IMAGE_NAME}:latest"
        }
      }
    }

    stage('12. Deploy to Kubernetes (RBAC Scoped)') {
      steps {
        withCredentials([file(credentialsId: 'k8s-jenkins-deployer-kubeconfig', variable: 'KUBECONFIG')]) {
          sh """
            ./scripts/promote.sh ${TARGET_ENV} ${IMAGE_TAG}
            kubectl apply -k k8s/overlays/${TARGET_ENV} -n ${K8S_NAMESPACE}
          """
        }
      }
    }

    stage('13. Verify Rollout Status') {
      steps {
        withCredentials([file(credentialsId: 'k8s-jenkins-deployer-kubeconfig', variable: 'KUBECONFIG')]) {
          sh """
            kubectl rollout status deployment/cap08-corporate-cicd -n ${K8S_NAMESPACE} --timeout=120s
            kubectl get pods,svc -n ${K8S_NAMESPACE}
          """
        }
      }
    }
  }

  post {
    success {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"✅ [SUCCESS] cap08-corporate-cicd build #${BUILD_NUMBER} deployed ${IMAGE_TAG} to ${K8S_NAMESPACE}."}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
      emailext(
        to: "${ALERT_EMAIL}",
        subject: "✅ [SUCCESS] cap08-corporate-cicd — Build #${BUILD_NUMBER} (${IMAGE_TAG})",
        body: """
          <h3>Corporate CI/CD Pipeline Succeeded</h3>
          <p><b>Project:</b> cap08-corporate-cicd-springboot-pipeline</p>
          <p><b>Image:</b> ${IMAGE_NAME}:${IMAGE_TAG}</p>
          <p><b>Namespace:</b> ${K8S_NAMESPACE}</p>
          <p><b>Build URL:</b> <a href="${BUILD_URL}">${BUILD_URL}</a></p>
        """,
        mimeType: 'text/html'
      )
    }
    failure {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"🚨 [FAILED] cap08-corporate-cicd build #${BUILD_NUMBER} failed — inspect ${BUILD_URL}."}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
      emailext(
        to: "${ALERT_EMAIL}",
        subject: "🚨 [FAILED] cap08-corporate-cicd — Build #${BUILD_NUMBER}",
        body: """
          <h3>Corporate CI/CD Pipeline Failed</h3>
          <p><b>Project:</b> cap08-corporate-cicd-springboot-pipeline</p>
          <p><b>Build #:</b> ${BUILD_NUMBER}</p>
          <p><b>Console Log:</b> <a href="${BUILD_URL}console">${BUILD_URL}console</a></p>
        """,
        mimeType: 'text/html'
      )
    }
    always {
      cleanWs()
    }
  }
}
