#!/bin/bash
# =============================================================================
# rollback.sh — Universal Blue-Green Rollback Script
# ars-devsecops | Amol Shinde
# Usage: ./rollback.sh <app-name> <environment> <aws-region>
# =============================================================================

set -euo pipefail

APP_NAME="${1:-my-app}"
ENVIRONMENT="${2:-production}"
AWS_REGION="${3:-ap-south-1}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[$(date +'%H:%M:%S')] $1${NC}"; }
warn() { echo -e "${YELLOW}[$(date +'%H:%M:%S')] ⚠️  $1${NC}"; }
fail() { echo -e "${RED}[$(date +'%H:%M:%S')] ❌ $1${NC}"; exit 1; }

log "🔄 Starting rollback for ${APP_NAME} in ${ENVIRONMENT}..."

# ── Get ALB Info ──────────────────────────────────────────────────────────────
ALB_ARN=$(aws elbv2 describe-load-balancers \
    --names "${APP_NAME}-${ENVIRONMENT}-alb" \
    --region "${AWS_REGION}" \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text) || fail "Could not find ALB: ${APP_NAME}-${ENVIRONMENT}-alb"

LISTENER_ARN=$(aws elbv2 describe-listeners \
    --load-balancer-arn "$ALB_ARN" \
    --region "${AWS_REGION}" \
    --query 'Listeners[?Port==`443`].ListenerArn' \
    --output text) || fail "Could not find HTTPS listener"

BLUE_TG_ARN=$(aws elbv2 describe-target-groups \
    --names "${APP_NAME}-blue-tg" \
    --region "${AWS_REGION}" \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text) || fail "Could not find Blue target group"

log "ALB: $ALB_ARN"
log "Listener: $LISTENER_ARN"
log "Blue TG: $BLUE_TG_ARN"

# ── Confirm Current Traffic ────────────────────────────────────────────────────
CURRENT_TG=$(aws elbv2 describe-listeners \
    --listener-arns "$LISTENER_ARN" \
    --region "${AWS_REGION}" \
    --query 'Listeners[0].DefaultActions[0].TargetGroupArn' \
    --output text)

warn "Current traffic going to: $CURRENT_TG"

if [ "$CURRENT_TG" == "$BLUE_TG_ARN" ]; then
    warn "Traffic is already on Blue — no rollback needed"
    exit 0
fi

# ── Switch Traffic → Blue ─────────────────────────────────────────────────────
log "Switching ALB listener to Blue target group..."
aws elbv2 modify-listener \
    --listener-arn "$LISTENER_ARN" \
    --default-actions "Type=forward,TargetGroupArn=${BLUE_TG_ARN}" \
    --region "${AWS_REGION}"

log "✅ Rollback complete — Blue is serving ${ENVIRONMENT} traffic"

# ── Log Rollback Event ────────────────────────────────────────────────────────
aws cloudwatch put-metric-data \
    --metric-name "RollbackExecuted" \
    --namespace "CICD/${APP_NAME}" \
    --value 1 \
    --unit Count \
    --region "${AWS_REGION}" \
    --dimensions "Environment=${ENVIRONMENT}" 2>/dev/null || true

log "📊 Rollback event logged to CloudWatch"
