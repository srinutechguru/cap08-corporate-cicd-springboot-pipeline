What This Project Is & Real-Time Use Cases:
What it does: Implements a complete, corporate-grade Java 17 / Spring Boot 3 CI/CD & DevSecOps pipeline from scratch. Every code push triggers automated Maven compilation, JUnit 5 unit testing, JaCoCo code coverage, Trivy filesystem scan, SonarQube SAST & Quality Gate, Maven package & Nexus 3 JAR publishing, multi-stage non-root Docker build, Trivy container image scan, Docker Hub push, least-privilege Kubernetes deployment via RBAC ServiceAccount/Role/RoleBinding, and dual Gmail + Slack alerts on build success or failure.

Key Upgrades Over the Reference Boardgame-main_2.pdf:
 Removes hardcoded IPs/credentials (no hardcoded Nexus IP 13.127.177.61 in pom.xml or hardcoded image owner adijaiswal/boardshack:latest) — parameterized via Jenkins credentials and immutable v1.0.<BUILD_NUMBER> tags.   

 Upgrades from Spring Boot 2.5.6 / Java 11 (WebSecurityConfigurerAdapter) to Java 17 / Spring Boot 3 style container runtime (eclipse-temurin:17-jre-alpine) running as non-root stguser with /actuator/health readiness/liveness probes.

 Adds dual-channel alerting (Gmail SMTP via emailext + Slack webhook), RBAC least-privilege deployment, and 6-environment Kustomize overlays (dev → prod) compatible with both Method 1 (Local KinD cka) and Method 2 (AWS EKS).

Real-Time Use Cases:
 Enterprise Java microservice release pipelines where security gates (Trivy FS + Image, SonarQube Quality Gate) must pass before artifact promotion.

 Remote/consulting client engagements requiring strict Kubernetes RBAC (Jenkins deploys only inside target namespaces via scoped ServiceAccount tokens instead of cluster-admin).

 Automated auditability and incident response via Gmail + Slack build alerts and Nexus 3 versioned JAR archival.


Developer Push (feature branch -> main) ──▶ GitHub (srinutechguru/cap08-corporate-cicd-springboot-pipeline)
                                                   │
                                                   ▼ (Webhook / Poll)
                                     Jenkins Controller (:8080)
  ┌────────────────────────────────────────────────┼────────────────────────────────────────────────┐
  │ 1. Git Checkout        │ 2. mvn compile & test │ 3. Trivy FS Scan      │ 4. SonarQube + QG      │
  │ 5. mvn package + Nexus │ 6. Docker Build (17)  │ 7. Trivy Image Scan   │ 8. Push Docker Hub     │
  │ 9. K8s RBAC Deploy     │ 10. Rollout Verify    │ 11. Gmail + Slack Alerts (Success / Failure)   │
  └────────────────────────────────────────────────┴────────────────────────────────────────────────┘
                                                   │
                      ┌────────────────────────────┴────────────────────────────┐
                      ▼                                                         ▼
   Method 1: Local Mac mini (OrbStack + KinD CKA)            Method 2: AWS Cloud (Terraform IaC)
     ├── Terraform (kubernetes provider: 6 namespaces)         ├── AWS EKS 1.31 + LoadBalancer/ALB
     ├── K8s RBAC (ServiceAccount + Role + RoleBinding)        └── HPA + PDB on perf/pre-prod/prod
     └── Spring Boot JAR (:8080, non-root stguser)                 + Gmail SMTP & Slack Webhook Alerts


cap08-corporate-cicd-springboot-pipeline/
├── terraform/
│   ├── method1-local-kind/
│   │   ├── versions.tf
│   │   ├── main.tf
│   │   └── outputs.tf
│   └── method2-aws-eks/
│       ├── versions.tf
│       ├── variables.tf
│       ├── main.tf
│       └── outputs.tf
├── app/
│   ├── pom.xml
│   ├── Dockerfile
│   └── src/
│       ├── main/
│       │   ├── java/com/srinutechguru/cap08/
│       │   │   ├── Cap08Application.java
│       │   │   ├── controller/
│       │   │   │   └── CatalogController.java
│       │   │   └── model/
│       │   │       └── Item.java
│       │   └── resources/
│       │       └── application.properties
│       └── test/
│           └── java/com/srinutechguru/cap08/
│               └── CatalogControllerTest.java
├── k8s/
│   ├── rbac/
│   │   ├── jenkins-deployer-sa.yaml
│   │   ├── jenkins-deployer-role.yaml
│   │   └── jenkins-deployer-rolebinding.yaml
│   ├── base/
│   │   ├── kustomization.yaml
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   └── overlays/
│       ├── dev/kustomization.yaml
│       ├── qa/kustomization.yaml
│       ├── perf/
│       │   ├── kustomization.yaml
│       │   └── hpa.yaml
│       ├── uat/kustomization.yaml
│       ├── pre-prod/
│       │   ├── kustomization.yaml
│       │   └── pdb.yaml
│       └── prod/
│           ├── kustomization.yaml
│           ├── hpa.yaml
│           ├── pdb.yaml
│           └── ingress-alb.yaml
├── scripts/
│   ├── autofix.sh
│   ├── build-and-load.sh
│   ├── promote.sh
│   └── validate.sh
├── docs/
│   ├── local_instructions_execution_validation.txt
│   ├── aws_terraform_execution_validation.txt
│   ├── jenkins_corporate_cicd_gmail_slack_runbook.txt
│   └── k8s_rbac_and_ports_reference.txt
├── sonar-project.properties
├── .env.example
├── .gitignore
├── .gitignore.example
├── Jenkinsfile
└── README.md



# cap08-corporate-cicd-springboot-pipeline

Production-grade **Corporate DevSecOps CI/CD Pipeline** for a **Java 17 / Spring Boot** microservice integrating **Maven, JUnit 5, JaCoCo, Trivy (FS + Image), SonarQube Quality Gate, Nexus 3, multi-stage non-root Docker, Kubernetes RBAC (`ServiceAccount`/`Role`/`RoleBinding`), 6-environment Kustomize overlays (`dev` → `prod`)**, and **dual Gmail + Slack notifications**.

## Quick Start (Method 1: Local KinD `cka`)
```bash
cp .env.example .env
chmod +x scripts/*.sh
./scripts/autofix.sh
./scripts/validate.sh
cd terraform/method1-local-kind && terraform init && terraform apply -auto-approve && cd ../..
kubectl apply -f k8s/rbac/ -n cap08-dev
./scripts/build-and-load.sh v1.0.0
kubectl apply -k k8s/overlays/dev
