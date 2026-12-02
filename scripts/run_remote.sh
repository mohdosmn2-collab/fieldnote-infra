#!/usr/bin/env bash
# Trigger collect_logs.sh on the EC2 host via SSM, wait, and show the result.
# Usage: ./scripts/run_remote.sh
set -euo pipefail
cd "$(dirname "$0")/../terraform"

REGION="${REGION:-us-east-1}"
ID="$(terraform output -raw instance_id)"
BUCKET="$(terraform output -raw bucket)"

CMD_ID="$(aws ssm send-command --region "$REGION" --instance-ids "$ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["/opt/ops/collect_logs.sh"]' \
  --query Command.CommandId --output text)"
echo "Sent command $CMD_ID to $ID"

inv() { aws ssm get-command-invocation --region "$REGION" --command-id "$CMD_ID" \
  --instance-id "$ID" --query "$1" --output text; }

STATUS=Pending
for _ in $(seq 1 30); do
  STATUS="$(inv Status 2>/dev/null || echo Pending)"
  case "$STATUS" in Success|Failed|Cancelled|TimedOut) break ;; esac
  sleep 3
done

echo "Status: $STATUS"
inv StandardOutputContent
inv StandardErrorContent
[ "$STATUS" = "Success" ] || exit 1

echo "Latest archives in s3://$BUCKET/logs/:"
aws s3 ls "s3://$BUCKET/logs/" --recursive | tail -5
