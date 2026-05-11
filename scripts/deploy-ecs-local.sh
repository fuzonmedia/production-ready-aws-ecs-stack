#!/usr/bin/env bash
set -euo pipefail

# Required environment variables:
# AWS_REGION
# ECR_API_REPOSITORY_URI
# ECR_WORKER_REPOSITORY_URI
# ECR_FRONTEND_REPOSITORY_URI
# ECS_CLUSTER
# ECS_API_SERVICE
# ECS_WORKER_SERVICE
# ECS_FRONTEND_SERVICE
# ECS_TASK_EXECUTION_ROLE_ARN
# ECS_TASK_ROLE_ARN
# API_LOG_GROUP
# WORKER_LOG_GROUP
# FRONTEND_LOG_GROUP
# PRIVATE_SUBNET_IDS (comma-separated)
# ECS_SECURITY_GROUP
# API_TASK_FAMILY
# WORKER_TASK_FAMILY
# FRONTEND_TASK_FAMILY
# API_TASK_CPU
# API_TASK_MEMORY
# WORKER_TASK_CPU
# WORKER_TASK_MEMORY
# FRONTEND_TASK_CPU
# FRONTEND_TASK_MEMORY
# DATABASE_HOST
# DATABASE_NAME
# DATABASE_USER
# DATABASE_PASSWORD
# REDIS_URL
# API_URL
# NEXT_PUBLIC_API_URL
# NEXTAUTH_URL
# NEXTAUTH_SECRET
# NODE_ENV

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

export AWS_PAGER=""

command -v aws >/dev/null 2>&1 || { echo "aws CLI is required"; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "docker is required"; exit 1; }
command -v envsubst >/dev/null 2>&1 || { echo "envsubst is required (install gettext)"; exit 1; }
docker buildx version >/dev/null 2>&1 || { echo "docker buildx is required"; exit 1; }

IMAGE_TAG=${IMAGE_TAG:-"manual-$(date +%Y%m%d%H%M%S)"}
ECS_CPU_ARCH=${ECS_CPU_ARCH:-"X86_64"}
ECS_OS_FAMILY=${ECS_OS_FAMILY:-"LINUX"}

if [[ -z "${DOCKER_PLATFORM:-}" ]]; then
  case "$ECS_CPU_ARCH" in
    X86_64) DOCKER_PLATFORM="linux/amd64" ;;
    ARM64) DOCKER_PLATFORM="linux/arm64" ;;
    *)
      echo "Unsupported ECS_CPU_ARCH: $ECS_CPU_ARCH (use X86_64 or ARM64)"
      exit 1
      ;;
  esac
fi

aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "${ECR_API_REPOSITORY_URI%/*}"

API_IMAGE="${ECR_API_REPOSITORY_URI}:${IMAGE_TAG}"
WORKER_IMAGE="${ECR_WORKER_REPOSITORY_URI}:${IMAGE_TAG}"
FRONTEND_IMAGE="${ECR_FRONTEND_REPOSITORY_URI}:${IMAGE_TAG}"
API_IMAGE_LATEST="${ECR_API_REPOSITORY_URI}:latest"
WORKER_IMAGE_LATEST="${ECR_WORKER_REPOSITORY_URI}:latest"
FRONTEND_IMAGE_LATEST="${ECR_FRONTEND_REPOSITORY_URI}:latest"

export API_IMAGE
export WORKER_IMAGE
export FRONTEND_IMAGE
export ECS_CPU_ARCH
export ECS_OS_FAMILY

docker_build() {
  local dockerfile=$1
  local image=$2
  local context=$3
  shift 3
  docker buildx build --platform "$DOCKER_PLATFORM" --load -f "$dockerfile" -t "$image" "$@" "$context"
}

pushd "$REPO_ROOT" >/dev/null

docker_build backend/Dockerfile.prod "$API_IMAGE" backend

docker_build backend/Dockerfile.celery.prod "$WORKER_IMAGE" backend

docker_build frontend/Dockerfile.prod "$FRONTEND_IMAGE" frontend

docker tag "$API_IMAGE" "$API_IMAGE_LATEST"
docker tag "$WORKER_IMAGE" "$WORKER_IMAGE_LATEST"
docker tag "$FRONTEND_IMAGE" "$FRONTEND_IMAGE_LATEST"

docker push "$API_IMAGE"
docker push "$WORKER_IMAGE"
docker push "$FRONTEND_IMAGE"
docker push "$API_IMAGE_LATEST"
docker push "$WORKER_IMAGE_LATEST"
docker push "$FRONTEND_IMAGE_LATEST"

popd >/dev/null

envsubst < "$REPO_ROOT/deploy/task-definitions/api.json.tmpl" > /tmp/api-task-def.json
envsubst < "$REPO_ROOT/deploy/task-definitions/worker.json.tmpl" > /tmp/worker-task-def.json
envsubst < "$REPO_ROOT/deploy/task-definitions/frontend.json.tmpl" > /tmp/frontend-task-def.json

API_TASK_DEF_ARN=$(aws --no-cli-pager ecs register-task-definition --cli-input-json file:///tmp/api-task-def.json --query 'taskDefinition.taskDefinitionArn' --output text)
WORKER_TASK_DEF_ARN=$(aws --no-cli-pager ecs register-task-definition --cli-input-json file:///tmp/worker-task-def.json --query 'taskDefinition.taskDefinitionArn' --output text)
FRONTEND_TASK_DEF_ARN=$(aws --no-cli-pager ecs register-task-definition --cli-input-json file:///tmp/frontend-task-def.json --query 'taskDefinition.taskDefinitionArn' --output text)

TASK_ARN=$(aws --no-cli-pager ecs run-task \
  --cluster "$ECS_CLUSTER" \
  --launch-type FARGATE \
  --task-definition "$API_TASK_DEF_ARN" \
  --network-configuration "awsvpcConfiguration={subnets=[$PRIVATE_SUBNET_IDS],securityGroups=[$ECS_SECURITY_GROUP],assignPublicIp=DISABLED}" \
  --overrides '{"containerOverrides":[{"name":"api","command":["python","manage.py","migrate","--noinput"]}]}' \
  --query 'tasks[0].taskArn' --output text)

aws --no-cli-pager ecs update-service --cluster "$ECS_CLUSTER" --service "$ECS_API_SERVICE" --task-definition "$API_TASK_DEF_ARN" --force-new-deployment
aws --no-cli-pager ecs update-service --cluster "$ECS_CLUSTER" --service "$ECS_WORKER_SERVICE" --task-definition "$WORKER_TASK_DEF_ARN" --force-new-deployment
aws --no-cli-pager ecs update-service --cluster "$ECS_CLUSTER" --service "$ECS_FRONTEND_SERVICE" --task-definition "$FRONTEND_TASK_DEF_ARN" --force-new-deployment

echo "Deployment submitted"
echo "Docker platform: $DOCKER_PLATFORM"
echo "ECS runtime platform: ${ECS_OS_FAMILY}/${ECS_CPU_ARCH}"
echo "API task definition: $API_TASK_DEF_ARN"
echo "Worker task definition: $WORKER_TASK_DEF_ARN"
echo "Frontend task definition: $FRONTEND_TASK_DEF_ARN"
echo "Migration task ARN: $TASK_ARN"
