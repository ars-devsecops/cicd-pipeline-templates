# 🔄 cicd-pipeline-templates

> Production-grade CI/CD pipeline templates for Blue-Green deployments — by [@ars-devsecops](https://github.com/ars-devsecops)

## 📦 Templates

| Template | Tool | Target | Strategy |
|----------|------|--------|----------|
| [blue-green-deploy.jenkinsfile](./jenkins/) | Jenkins (Declarative) | ECS / EC2 | Blue-Green |
| [blue-green-deploy.yml](./github-actions/) | GitHub Actions | ECS | Blue-Green |
| [blue-green-pipeline.yml](./codepipeline/) | AWS CodePipeline | ECS | Blue-Green |
| [rollback.sh](./shared/) | Bash | ALB / ECS | Instant rollback |

## 🔵🟢 How Blue-Green Works

```
┌─────────────┐     ┌──────────────────────────────────────┐
│   ALB       │────▶│  Blue TG (current production)        │
│  Listener   │     └──────────────────────────────────────┘
│  Port 443   │
│             │     ┌──────────────────────────────────────┐
│  Test Port  │────▶│  Green TG (new release — staging)    │
│  Port 8443  │     └──────────────────────────────────────┘
└─────────────┘

After health checks pass + approval:
ALB Port 443 ──────────────────────▶ Green TG (becomes production)
Rollback: flip ALB back to Blue in < 60 seconds
```

## 🚀 Pipeline Stages

```
Source → Security Scan → Build → Test → Docker Build & Push
      → Deploy Green → Health Check → Approval Gate
      → Switch Traffic → Validate → (on fail: Auto Rollback)
```

## 🔐 Required Secrets

### GitHub Actions
| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM key for deployments |
| `AWS_SECRET_ACCESS_KEY` | IAM secret |
| `ECR_REGISTRY` | ECR registry URL |
| `GREEN_HEALTH_URL` | Green environment URL for health checks |

### Jenkins Credentials
| ID | Type | Description |
|----|------|-------------|
| `aws-credentials` | AWS credentials | Deployment IAM role |
| `ecr-registry-url` | Secret text | ECR registry URL |

## ⚡ Quick Rollback

```bash
chmod +x shared/rollback.sh
./shared/rollback.sh my-app production ap-south-1
```

## 📁 Structure

```
cicd-pipeline-templates/
├── jenkins/
│   └── blue-green-deploy.jenkinsfile
├── github-actions/
│   └── blue-green-deploy.yml
├── codepipeline/
│   └── blue-green-pipeline.yml        # CloudFormation template
└── shared/
    └── rollback.sh
```

## 🤝 Author

**Amol Shinde** · Cloud & DevOps Engineer  
[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=flat-square&logo=linkedin&logoColor=white)](https://linkedin.com/in/amol-shinde-profile)
