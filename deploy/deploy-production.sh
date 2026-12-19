#!/usr/bin/env bash
set -euo pipefail

: "${PLUGIN_TOOLS_ROOT:?PLUGIN_TOOLS_ROOT is required}"
: "${CADDYFILE:?CADDYFILE is required}"
: "${CADDY_CONTAINER:?CADDY_CONTAINER is required}"
: "${PLUGIN_DOCKER_NETWORK:?PLUGIN_DOCKER_NETWORK is required}"
: "${CADDY_ANCHOR_LINE:?CADDY_ANCHOR_LINE is required}"
: "${PLUGIN_NAME_PREFIX:?PLUGIN_NAME_PREFIX is required}"
export CADDY_ANCHOR_LINE

RELEASE_SHA="${1:?release SHA required}"
SHORT_SHA="${RELEASE_SHA:0:12}"
DEPLOY_ID="${SHORT_SHA}-$$"
RELEASE_DIR="${PLUGIN_TOOLS_ROOT}/releases/${RELEASE_SHA}"
STATE_DIR="${PLUGIN_TOOLS_ROOT}"
PDF_STATE_FILE="${STATE_DIR}/current-pdf-container"
ARABIC_STATE_FILE="${STATE_DIR}/current-arabic-container"
AD_STATE_FILE="${STATE_DIR}/current-ad-creative-lab-container"
GROWTH_STATE_FILE="${STATE_DIR}/current-growth-container"
SOCIAL_PLANNER_STATE_FILE="${STATE_DIR}/current-social-planner-container"
CRAWLER_STATE_FILE="${STATE_DIR}/current-crawler-container"
DATA_STATE_FILE="${STATE_DIR}/current-data-container"
DIAGRAM_STATE_FILE="${STATE_DIR}/current-diagram-container"
BUY_LINK_STATE_FILE="${STATE_DIR}/current-verified-buy-link-container"
GROUNDED_STATE_FILE="${STATE_DIR}/current-grounded-container"
COLD_EMAIL_STATE_FILE="${STATE_DIR}/current-cold-email-container"
COMPARISON_PAGE_STATE_FILE="${STATE_DIR}/current-comparison-page-container"
SALES_COLLATERAL_STATE_FILE="${STATE_DIR}/current-sales-collateral-container"
PRICING_ADVISOR_STATE_FILE="${STATE_DIR}/current-pricing-advisor-container"
CONTENT_STRATEGY_STATE_FILE="${STATE_DIR}/current-content-strategy-container"
AB_TEST_STATE_FILE="${STATE_DIR}/current-ab-test-container"
RETENTION_STATE_FILE="${STATE_DIR}/current-retention-container"
LAUNCH_PLAN_STATE_FILE="${STATE_DIR}/current-launch-plan-container"
LANDING_COPY_STATE_FILE="${STATE_DIR}/current-landing-copy-container"
SCHEMA_MARKUP_STATE_FILE="${STATE_DIR}/current-schema-markup-container"
LEGACY_STATE_FILE="${STATE_DIR}/current-container"
ENV_FILE="${STATE_DIR}/openai.env"
BACKUP="${CADDYFILE}.plugin-tools.${DEPLOY_ID}.bak"
PDF_IMAGE="${PLUGIN_NAME_PREFIX}-pdf:${RELEASE_SHA}"
ARABIC_IMAGE="${PLUGIN_NAME_PREFIX}-arabic:${RELEASE_SHA}"
AD_IMAGE="${PLUGIN_NAME_PREFIX}-ad-creative-lab:${RELEASE_SHA}"
PDF_CONTAINER="${PLUGIN_NAME_PREFIX}-pdf-${DEPLOY_ID}"
ARABIC_CONTAINER="${PLUGIN_NAME_PREFIX}-arabic-${DEPLOY_ID}"
AD_CONTAINER="${PLUGIN_NAME_PREFIX}-ad-creative-lab-${DEPLOY_ID}"
CRAWLER_IMAGE="${PLUGIN_NAME_PREFIX}-crawler-auditor:${RELEASE_SHA}"
CRAWLER_CONTAINER="${PLUGIN_NAME_PREFIX}-crawler-auditor-${DEPLOY_ID}"
DATA_IMAGE="${PLUGIN_NAME_PREFIX}-data:${RELEASE_SHA}"
DATA_CONTAINER="${PLUGIN_NAME_PREFIX}-data-${DEPLOY_ID}"
DIAGRAM_IMAGE="${PLUGIN_NAME_PREFIX}-diagram:${RELEASE_SHA}"
DIAGRAM_CONTAINER="${PLUGIN_NAME_PREFIX}-diagram-${DEPLOY_ID}"
BUY_LINK_IMAGE="${PLUGIN_NAME_PREFIX}-verified-buy-link:${RELEASE_SHA}"
BUY_LINK_CONTAINER="${PLUGIN_NAME_PREFIX}-verified-buy-link-${DEPLOY_ID}"
GROUNDED_IMAGE="${PLUGIN_NAME_PREFIX}-grounded:${RELEASE_SHA}"
GROUNDED_CONTAINER="${PLUGIN_NAME_PREFIX}-grounded-${DEPLOY_ID}"
LAUNCH_PLAN_IMAGE="${PLUGIN_NAME_PREFIX}-launch-plan:${RELEASE_SHA}"
LAUNCH_PLAN_CONTAINER="${PLUGIN_NAME_PREFIX}-launch-plan-${DEPLOY_ID}"
LANDING_COPY_IMAGE="${PLUGIN_NAME_PREFIX}-landing-copy:${RELEASE_SHA}"
LANDING_COPY_CONTAINER="${PLUGIN_NAME_PREFIX}-landing-copy-${DEPLOY_ID}"
SCHEMA_MARKUP_IMAGE="${PLUGIN_NAME_PREFIX}-schema-markup:${RELEASE_SHA}"
SCHEMA_MARKUP_CONTAINER="${PLUGIN_NAME_PREFIX}-schema-markup-${DEPLOY_ID}"
COLD_EMAIL_IMAGE="${PLUGIN_NAME_PREFIX}-cold-email:${RELEASE_SHA}"
COLD_EMAIL_CONTAINER="${PLUGIN_NAME_PREFIX}-cold-email-${DEPLOY_ID}"
COMPARISON_PAGE_IMAGE="${PLUGIN_NAME_PREFIX}-comparison-page:${RELEASE_SHA}"
COMPARISON_PAGE_CONTAINER="${PLUGIN_NAME_PREFIX}-comparison-page-${DEPLOY_ID}"
SALES_COLLATERAL_IMAGE="${PLUGIN_NAME_PREFIX}-sales-collateral:${RELEASE_SHA}"
SALES_COLLATERAL_CONTAINER="${PLUGIN_NAME_PREFIX}-sales-collateral-${DEPLOY_ID}"
PRICING_ADVISOR_IMAGE="${PLUGIN_NAME_PREFIX}-pricing-advisor:${RELEASE_SHA}"
PRICING_ADVISOR_CONTAINER="${PLUGIN_NAME_PREFIX}-pricing-advisor-${DEPLOY_ID}"
CONTENT_STRATEGY_IMAGE="${PLUGIN_NAME_PREFIX}-content-strategy:${RELEASE_SHA}"
CONTENT_STRATEGY_CONTAINER="${PLUGIN_NAME_PREFIX}-content-strategy-${DEPLOY_ID}"
AB_TEST_IMAGE="${PLUGIN_NAME_PREFIX}-ab-test:${RELEASE_SHA}"
AB_TEST_CONTAINER="${PLUGIN_NAME_PREFIX}-ab-test-${DEPLOY_ID}"
RETENTION_IMAGE="${PLUGIN_NAME_PREFIX}-retention:${RELEASE_SHA}"
RETENTION_CONTAINER="${PLUGIN_NAME_PREFIX}-retention-${DEPLOY_ID}"
RENDERED_BLOCK="/tmp/${PLUGIN_NAME_PREFIX}-tools-${DEPLOY_ID}.caddy"
RENDERED_FIXTURES="/tmp/ai-crawler-fixtures-${DEPLOY_ID}.caddy"
PREVIOUS_PDF_CONTAINER=""
PREVIOUS_ARABIC_CONTAINER=""
PREVIOUS_AD_CONTAINER=""
GROWTH_IMAGE="${PLUGIN_NAME_PREFIX}-growth:${RELEASE_SHA}"
GROWTH_CONTAINER="${PLUGIN_NAME_PREFIX}-growth-${DEPLOY_ID}"
PREVIOUS_GROWTH_CONTAINER=""
SOCIAL_PLANNER_IMAGE="${PLUGIN_NAME_PREFIX}-social-planner:${RELEASE_SHA}"
SOCIAL_PLANNER_CONTAINER="${PLUGIN_NAME_PREFIX}-social-planner-${DEPLOY_ID}"
PREVIOUS_SOCIAL_PLANNER_CONTAINER=""
PREVIOUS_CRAWLER_CONTAINER=""
PREVIOUS_DATA_CONTAINER=""
PREVIOUS_DIAGRAM_CONTAINER=""
PREVIOUS_BUY_LINK_CONTAINER=""
PREVIOUS_GROUNDED_CONTAINER=""
PREVIOUS_LAUNCH_PLAN_CONTAINER=""
PREVIOUS_LANDING_COPY_CONTAINER=""
PREVIOUS_SCHEMA_MARKUP_CONTAINER=""
PREVIOUS_COLD_EMAIL_CONTAINER=""
PREVIOUS_COMPARISON_PAGE_CONTAINER=""
PREVIOUS_SALES_COLLATERAL_CONTAINER=""
PREVIOUS_PRICING_ADVISOR_CONTAINER=""
PREVIOUS_CONTENT_STRATEGY_CONTAINER=""
PREVIOUS_AB_TEST_CONTAINER=""
PREVIOUS_RETENTION_CONTAINER=""
CONFIG_MUTATED=0
SWITCHED=0
COMMITTED=0

mkdir -p "$STATE_DIR"
exec 9>"${STATE_DIR}/deploy.lock"
if ! flock -n 9; then
  echo "another plugin-tools deployment is already running" >&2
  exit 75
fi
if [ -s "$PDF_STATE_FILE" ]; then
  PREVIOUS_PDF_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$PDF_STATE_FILE")"
elif [ -s "$LEGACY_STATE_FILE" ]; then
  PREVIOUS_PDF_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$LEGACY_STATE_FILE")"
fi
if [ -s "$ARABIC_STATE_FILE" ]; then
  PREVIOUS_ARABIC_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$ARABIC_STATE_FILE")"
fi
if [ -s "$AD_STATE_FILE" ]; then
  PREVIOUS_AD_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$AD_STATE_FILE")"
fi
if [ -s "$GROWTH_STATE_FILE" ]; then
  PREVIOUS_GROWTH_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$GROWTH_STATE_FILE")"
fi
if [ -s "$SOCIAL_PLANNER_STATE_FILE" ]; then
  PREVIOUS_SOCIAL_PLANNER_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$SOCIAL_PLANNER_STATE_FILE")"
fi
if [ -s "$CRAWLER_STATE_FILE" ]; then
  PREVIOUS_CRAWLER_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$CRAWLER_STATE_FILE")"
fi
if [ -s "$DATA_STATE_FILE" ]; then
  PREVIOUS_DATA_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$DATA_STATE_FILE")"
fi
if [ -s "$DIAGRAM_STATE_FILE" ]; then
  PREVIOUS_DIAGRAM_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$DIAGRAM_STATE_FILE")"
fi
if [ -s "$BUY_LINK_STATE_FILE" ]; then
  PREVIOUS_BUY_LINK_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$BUY_LINK_STATE_FILE")"
fi
if [ -s "$GROUNDED_STATE_FILE" ]; then
  PREVIOUS_GROUNDED_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$GROUNDED_STATE_FILE")"
fi
if [ -s "$LAUNCH_PLAN_STATE_FILE" ]; then
  PREVIOUS_LAUNCH_PLAN_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$LAUNCH_PLAN_STATE_FILE")"
fi
if [ -s "$LANDING_COPY_STATE_FILE" ]; then
  PREVIOUS_LANDING_COPY_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$LANDING_COPY_STATE_FILE")"
fi
if [ -s "$SCHEMA_MARKUP_STATE_FILE" ]; then
  PREVIOUS_SCHEMA_MARKUP_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$SCHEMA_MARKUP_STATE_FILE")"
fi
if [ -s "$COLD_EMAIL_STATE_FILE" ]; then
  PREVIOUS_COLD_EMAIL_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$COLD_EMAIL_STATE_FILE")"
fi
if [ -s "$COMPARISON_PAGE_STATE_FILE" ]; then PREVIOUS_COMPARISON_PAGE_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$COMPARISON_PAGE_STATE_FILE")"; fi
if [ -s "$SALES_COLLATERAL_STATE_FILE" ]; then PREVIOUS_SALES_COLLATERAL_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$SALES_COLLATERAL_STATE_FILE")"; fi
if [ -s "$PRICING_ADVISOR_STATE_FILE" ]; then PREVIOUS_PRICING_ADVISOR_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$PRICING_ADVISOR_STATE_FILE")"; fi
if [ -s "$CONTENT_STRATEGY_STATE_FILE" ]; then PREVIOUS_CONTENT_STRATEGY_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$CONTENT_STRATEGY_STATE_FILE")"; fi
if [ -s "$AB_TEST_STATE_FILE" ]; then PREVIOUS_AB_TEST_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$AB_TEST_STATE_FILE")"; fi
if [ -s "$RETENTION_STATE_FILE" ]; then PREVIOUS_RETENTION_CONTAINER="$(tr -cd 'A-Za-z0-9_.-' < "$RETENTION_STATE_FILE")"; fi

write_state() {
  local path="$1"
  local value="$2"
  if [ -n "$value" ]; then
    printf '%s\n' "$value" > "${path}.tmp"
    mv "${path}.tmp" "$path"
  else
    rm -f "$path" "${path}.tmp"
  fi
}

rollback() {
  trap - EXIT INT TERM HUP
  local rollback_ok=1
  if [ "$CONFIG_MUTATED" -eq 1 ] && [ -f "$BACKUP" ]; then
    # Write into the existing file: the Caddy container bind-mounts this path and follows the inode, so a rename would leave it reading the old content.
    if ! cp "$BACKUP" "$CADDYFILE"; then
      rollback_ok=0
    elif ! docker exec "$CADDY_CONTAINER" caddy validate --config /etc/caddy/Caddyfile; then
      rollback_ok=0
    elif [ "$SWITCHED" -eq 1 ] && ! docker exec "$CADDY_CONTAINER" caddy reload --config /etc/caddy/Caddyfile; then
      rollback_ok=0
    fi
  fi
  if [ "$rollback_ok" -eq 1 ]; then
    write_state "$PDF_STATE_FILE" "$PREVIOUS_PDF_CONTAINER"
    write_state "$ARABIC_STATE_FILE" "$PREVIOUS_ARABIC_CONTAINER"
    write_state "$AD_STATE_FILE" "$PREVIOUS_AD_CONTAINER"
    write_state "$GROWTH_STATE_FILE" "$PREVIOUS_GROWTH_CONTAINER"
    write_state "$SOCIAL_PLANNER_STATE_FILE" "$PREVIOUS_SOCIAL_PLANNER_CONTAINER"
    write_state "$CRAWLER_STATE_FILE" "$PREVIOUS_CRAWLER_CONTAINER"
    write_state "$DATA_STATE_FILE" "$PREVIOUS_DATA_CONTAINER"
    write_state "$DIAGRAM_STATE_FILE" "$PREVIOUS_DIAGRAM_CONTAINER"
    write_state "$BUY_LINK_STATE_FILE" "$PREVIOUS_BUY_LINK_CONTAINER"
    write_state "$GROUNDED_STATE_FILE" "$PREVIOUS_GROUNDED_CONTAINER"
    write_state "$LAUNCH_PLAN_STATE_FILE" "$PREVIOUS_LAUNCH_PLAN_CONTAINER"; write_state "$LANDING_COPY_STATE_FILE" "$PREVIOUS_LANDING_COPY_CONTAINER"; write_state "$SCHEMA_MARKUP_STATE_FILE" "$PREVIOUS_SCHEMA_MARKUP_CONTAINER"
    write_state "$COLD_EMAIL_STATE_FILE" "$PREVIOUS_COLD_EMAIL_CONTAINER"
    write_state "$COMPARISON_PAGE_STATE_FILE" "$PREVIOUS_COMPARISON_PAGE_CONTAINER"
    write_state "$SALES_COLLATERAL_STATE_FILE" "$PREVIOUS_SALES_COLLATERAL_CONTAINER"
    write_state "$PRICING_ADVISOR_STATE_FILE" "$PREVIOUS_PRICING_ADVISOR_CONTAINER"
    write_state "$CONTENT_STRATEGY_STATE_FILE" "$PREVIOUS_CONTENT_STRATEGY_CONTAINER"
    write_state "$AB_TEST_STATE_FILE" "$PREVIOUS_AB_TEST_CONTAINER"
    write_state "$RETENTION_STATE_FILE" "$PREVIOUS_RETENTION_CONTAINER"
    docker rm -f "$PDF_CONTAINER" "$ARABIC_CONTAINER" "$AD_CONTAINER" "$GROWTH_CONTAINER" "$SOCIAL_PLANNER_CONTAINER" "$CRAWLER_CONTAINER" "$DATA_CONTAINER" "$DIAGRAM_CONTAINER" "$BUY_LINK_CONTAINER" "$GROUNDED_CONTAINER" "$LAUNCH_PLAN_CONTAINER" "$LANDING_COPY_CONTAINER" "$SCHEMA_MARKUP_CONTAINER" "$COLD_EMAIL_CONTAINER" "$COMPARISON_PAGE_CONTAINER" "$SALES_COLLATERAL_CONTAINER" "$PRICING_ADVISOR_CONTAINER" "$CONTENT_STRATEGY_CONTAINER" "$AB_TEST_CONTAINER" "$RETENTION_CONTAINER" >/dev/null 2>&1 || true
  else
    write_state "$PDF_STATE_FILE" "$PDF_CONTAINER"
    write_state "$ARABIC_STATE_FILE" "$ARABIC_CONTAINER"
    write_state "$AD_STATE_FILE" "$AD_CONTAINER"
    write_state "$GROWTH_STATE_FILE" "$GROWTH_CONTAINER"
    write_state "$SOCIAL_PLANNER_STATE_FILE" "$SOCIAL_PLANNER_CONTAINER"
    write_state "$CRAWLER_STATE_FILE" "$CRAWLER_CONTAINER"
    write_state "$DATA_STATE_FILE" "$DATA_CONTAINER"
    write_state "$DIAGRAM_STATE_FILE" "$DIAGRAM_CONTAINER"
    write_state "$BUY_LINK_STATE_FILE" "$BUY_LINK_CONTAINER"
    write_state "$GROUNDED_STATE_FILE" "$GROUNDED_CONTAINER"
    write_state "$LAUNCH_PLAN_STATE_FILE" "$LAUNCH_PLAN_CONTAINER"
    write_state "$LANDING_COPY_STATE_FILE" "$LANDING_COPY_CONTAINER"
    write_state "$SCHEMA_MARKUP_STATE_FILE" "$SCHEMA_MARKUP_CONTAINER"
    write_state "$COLD_EMAIL_STATE_FILE" "$COLD_EMAIL_CONTAINER"
    write_state "$COMPARISON_PAGE_STATE_FILE" "$COMPARISON_PAGE_CONTAINER"
    write_state "$SALES_COLLATERAL_STATE_FILE" "$SALES_COLLATERAL_CONTAINER"
    write_state "$PRICING_ADVISOR_STATE_FILE" "$PRICING_ADVISOR_CONTAINER"
    write_state "$CONTENT_STRATEGY_STATE_FILE" "$CONTENT_STRATEGY_CONTAINER"
    write_state "$AB_TEST_STATE_FILE" "$AB_TEST_CONTAINER"
    write_state "$RETENTION_STATE_FILE" "$RETENTION_CONTAINER"
    echo "rollback failed; candidate containers were kept running for recovery" >&2
  fi
  rm -f "${PDF_STATE_FILE}.tmp" "${ARABIC_STATE_FILE}.tmp" "${AD_STATE_FILE}.tmp" "${GROWTH_STATE_FILE}.tmp" "${SOCIAL_PLANNER_STATE_FILE}.tmp" "${CRAWLER_STATE_FILE}.tmp" "${DATA_STATE_FILE}.tmp" "${DIAGRAM_STATE_FILE}.tmp" "${BUY_LINK_STATE_FILE}.tmp" "${GROUNDED_STATE_FILE}.tmp" "${LAUNCH_PLAN_STATE_FILE}.tmp" "${LANDING_COPY_STATE_FILE}.tmp" "${SCHEMA_MARKUP_STATE_FILE}.tmp" "${COLD_EMAIL_STATE_FILE}.tmp" "${COMPARISON_PAGE_STATE_FILE}.tmp" "${SALES_COLLATERAL_STATE_FILE}.tmp" "${PRICING_ADVISOR_STATE_FILE}.tmp" "${CONTENT_STRATEGY_STATE_FILE}.tmp" "${AB_TEST_STATE_FILE}.tmp" "${RETENTION_STATE_FILE}.tmp" "${CADDYFILE}.rollback-${DEPLOY_ID}"
  return $((1 - rollback_ok))
}

cleanup() {
  local status=$?
  if [ "$COMMITTED" -ne 1 ]; then
    rollback || status=1
  fi
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

cd "$RELEASE_DIR"
docker build --pull -t "$PDF_IMAGE" pdf-table-to-excel
docker build --pull -t "$ARABIC_IMAGE" gcc-arabic-writer
docker build --pull -t "$AD_IMAGE" ad-creative-lab
docker build --pull -t "$GROWTH_IMAGE" growth-marketing-planner
docker build --pull -t "$SOCIAL_PLANNER_IMAGE" social-content-planner
docker build --pull -t "$CRAWLER_IMAGE" ai-crawler-readiness-auditor
docker build --pull -t "$DATA_IMAGE" open-data-fetcher
docker build --pull -t "$DIAGRAM_IMAGE" editable-diagram-builder
docker build --pull -t "$BUY_LINK_IMAGE" verified-buy-link
docker build --pull -t "$GROUNDED_IMAGE" grounded-citations
docker build --pull -t "$LAUNCH_PLAN_IMAGE" launch-plan-builder
docker build --pull -t "$LANDING_COPY_IMAGE" landing-page-copy-check
docker build --pull -t "$SCHEMA_MARKUP_IMAGE" schema-markup-generator
docker build --pull -t "$COLD_EMAIL_IMAGE" cold-email-writer
docker build --pull -t "$COMPARISON_PAGE_IMAGE" competitor-comparison-builder
docker build --pull -t "$SALES_COLLATERAL_IMAGE" sales-collateral-builder
docker build --pull -t "$PRICING_ADVISOR_IMAGE" pricing-packaging-advisor
docker build --pull -t "$CONTENT_STRATEGY_IMAGE" content-strategy-planner
docker build --pull -t "$AB_TEST_IMAGE" ab-test-planner
docker build --pull -t "$RETENTION_IMAGE" retention-playbook

ENV_FILE_ARGS=()
if [ -s "$ENV_FILE" ]; then
  ENV_FILE_ARGS=(--env-file "$ENV_FILE")
fi
EXPECTED_OPENAI_CHALLENGE="$(python3 - "$ENV_FILE" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
value = ""
if path.is_file():
    for line in path.read_text().splitlines():
        if line.startswith("OPENAI_APPS_CHALLENGE="):
            value = line.split("=", 1)[1]
            break
if not value or value == "configure-before-production":
    raise SystemExit("OPENAI_APPS_CHALLENGE must be configured before deployment")
print(value)
PY
)"
if ! grep -Eq '^CHECKPOINT_SECRET=.{32,}$' "$ENV_FILE" 2>/dev/null; then
  echo "CHECKPOINT_SECRET with at least 32 bytes is required in ${ENV_FILE}" >&2
  exit 78
fi
if ! grep -Eq '^APPROVAL_HMAC_KEY=.{32,}$' "$ENV_FILE" 2>/dev/null; then
  echo "APPROVAL_HMAC_KEY with at least 32 bytes is required in ${ENV_FILE} (Ad Creative Lab approval receipts)" >&2
  exit 78
fi
BUY_LINK_ARGS=()
if [ -s "${STATE_DIR}/verified-buy-link-source-rights.json" ]; then
  BUY_LINK_ARGS=(-v "${STATE_DIR}/verified-buy-link-source-rights.json:/run/config/source-rights.json:ro" -e SOURCE_RIGHTS_FILE=/run/config/source-rights.json)
fi

run_container() {
  local name="$1"
  local image="$2"
  local port="$3"
  local log_driver="$4"
  shift 4
  local log_args=(--log-driver local --log-opt max-size=1m --log-opt max-file=2)
  if [ "$log_driver" = "none" ]; then
    log_args=(--log-driver none)
  fi
  docker run -d \
    --name "$name" \
    --restart unless-stopped \
    --network "$PLUGIN_DOCKER_NETWORK" \
    --memory 512m \
    --memory-swap 512m \
    --cpus 1.0 \
    --pids-limit 64 \
    --read-only \
    --tmpfs /tmp:rw,noexec,nosuid,size=64m \
    --cap-drop ALL \
    --security-opt no-new-privileges \
    "${log_args[@]}" \
    "${ENV_FILE_ARGS[@]}" \
    -e ALLOWED_HOSTS=www.astudio.agency,astudio.agency,127.0.0.1,localhost \
    -e PORT="$port" \
    "$@" \
    "$image"
}

run_container "$PDF_CONTAINER" "$PDF_IMAGE" 8788 local \
  -e PYTHONDONTWRITEBYTECODE=1 \
  -e PUBLIC_BASE_URL=https://www.astudio.agency/openai-plugins/pdf-table-to-excel
run_container "$ARABIC_CONTAINER" "$ARABIC_IMAGE" 8789 local
run_container "$AD_CONTAINER" "$AD_IMAGE" 8790 local
run_container "$GROWTH_CONTAINER" "$GROWTH_IMAGE" 8790 none
run_container "$SOCIAL_PLANNER_CONTAINER" "$SOCIAL_PLANNER_IMAGE" 8790 local
run_container "$CRAWLER_CONTAINER" "$CRAWLER_IMAGE" 8790 local \
  -e MAX_CONCURRENT_AUDITS=4 \
  -e ALLOWED_HOSTS=www.astudio.agency,astudio.agency,127.0.0.1,localhost,fixtures.astudio.agency,fixtures-ready.astudio.agency,fixtures-robots-blocked.astudio.agency,fixtures-llms-html.astudio.agency,fixtures-invalid-jsonld.astudio.agency,fixtures-sitemap-timeout.astudio.agency
run_container "$DATA_CONTAINER" "$DATA_IMAGE" 8791 local \
  -e PUBLIC_BASE_URL=https://www.astudio.agency/openai-plugins/open-data-fetcher \
  -e APP_ORIGIN=https://www.astudio.agency
run_container "$DIAGRAM_CONTAINER" "$DIAGRAM_IMAGE" 8790 local \
  -e TRUST_PROXY_HEADER=true
run_container "$BUY_LINK_CONTAINER" "$BUY_LINK_IMAGE" 8790 local "${BUY_LINK_ARGS[@]}"
run_container "$GROUNDED_CONTAINER" "$GROUNDED_IMAGE" 8790 local \
  -e PERSISTENCE_BACKEND=memory
run_container "$LAUNCH_PLAN_CONTAINER" "$LAUNCH_PLAN_IMAGE" 8790 local
run_container "$LANDING_COPY_CONTAINER" "$LANDING_COPY_IMAGE" 8790 local
run_container "$SCHEMA_MARKUP_CONTAINER" "$SCHEMA_MARKUP_IMAGE" 8790 local
run_container "$COLD_EMAIL_CONTAINER" "$COLD_EMAIL_IMAGE" 8790 none
run_container "$COMPARISON_PAGE_CONTAINER" "$COMPARISON_PAGE_IMAGE" 8790 none
run_container "$SALES_COLLATERAL_CONTAINER" "$SALES_COLLATERAL_IMAGE" 8790 none
run_container "$PRICING_ADVISOR_CONTAINER" "$PRICING_ADVISOR_IMAGE" 8790 none
run_container "$CONTENT_STRATEGY_CONTAINER" "$CONTENT_STRATEGY_IMAGE" 8790 none
run_container "$AB_TEST_CONTAINER" "$AB_TEST_IMAGE" 8790 none
run_container "$RETENTION_CONTAINER" "$RETENTION_IMAGE" 8790 none

wait_healthy() {
  local container="$1"
  for attempt in 1 2 3 4 5 6; do
    if docker inspect "$container" --format '{{.State.Health.Status}}' | grep -Fx healthy >/dev/null; then
      return 0
    fi
    if [ "$attempt" -eq 6 ]; then
      docker logs "$container"
      return 1
    fi
    sleep 5
  done
}
wait_healthy "$PDF_CONTAINER"
wait_healthy "$ARABIC_CONTAINER"
wait_healthy "$AD_CONTAINER"
wait_healthy "$GROWTH_CONTAINER"
wait_healthy "$SOCIAL_PLANNER_CONTAINER"
wait_healthy "$CRAWLER_CONTAINER"
wait_healthy "$DATA_CONTAINER"
wait_healthy "$DIAGRAM_CONTAINER"
wait_healthy "$BUY_LINK_CONTAINER"
wait_healthy "$GROUNDED_CONTAINER"
wait_healthy "$LAUNCH_PLAN_CONTAINER"
wait_healthy "$LANDING_COPY_CONTAINER"
wait_healthy "$SCHEMA_MARKUP_CONTAINER"
wait_healthy "$COLD_EMAIL_CONTAINER"
wait_healthy "$COMPARISON_PAGE_CONTAINER"
wait_healthy "$SALES_COLLATERAL_CONTAINER"
wait_healthy "$PRICING_ADVISOR_CONTAINER"
wait_healthy "$CONTENT_STRATEGY_CONTAINER"
wait_healthy "$AB_TEST_CONTAINER"
wait_healthy "$RETENTION_CONTAINER"

python3 - "$PDF_CONTAINER" "$ARABIC_CONTAINER" "$AD_CONTAINER" "$GROWTH_CONTAINER" "$SOCIAL_PLANNER_CONTAINER" "$CRAWLER_CONTAINER" "$DATA_CONTAINER" "$DIAGRAM_CONTAINER" "$BUY_LINK_CONTAINER" "$GROUNDED_CONTAINER" "$LAUNCH_PLAN_CONTAINER" "$LANDING_COPY_CONTAINER" "$SCHEMA_MARKUP_CONTAINER" "$COLD_EMAIL_CONTAINER" "$COMPARISON_PAGE_CONTAINER" "$SALES_COLLATERAL_CONTAINER" "$PRICING_ADVISOR_CONTAINER" "$CONTENT_STRATEGY_CONTAINER" "$AB_TEST_CONTAINER" "$RETENTION_CONTAINER" deploy/tools.astudio.agency.caddy "$RENDERED_BLOCK" <<'PY'
import sys
from pathlib import Path
pdf, arabic, ad, growth, social_planner, crawler, data, diagram, buy_link, grounded, launch_plan, landing_copy, schema_markup, cold_email, comparison_page, sales_collateral, pricing_advisor, content_strategy, ab_test, retention, source, target = sys.argv[1:]
text = Path(source).read_text()
text = text.replace("__PDF_PLUGIN_UPSTREAM__", pdf).replace("__ARABIC_PLUGIN_UPSTREAM__", arabic).replace("__AD_CREATIVE_LAB_UPSTREAM__", ad).replace("__GROWTH_PLUGIN_UPSTREAM__", growth).replace("__SOCIAL_PLANNER_UPSTREAM__", social_planner).replace("__CRAWLER_PLUGIN_UPSTREAM__", crawler).replace("__DATA_PLUGIN_UPSTREAM__", data).replace("__DIAGRAM_PLUGIN_UPSTREAM__", diagram).replace("__VERIFIED_BUY_LINK_UPSTREAM__", buy_link).replace("__GROUNDED_PLUGIN_UPSTREAM__", grounded).replace("__LAUNCH_PLAN_UPSTREAM__", launch_plan).replace("__LANDING_COPY_UPSTREAM__", landing_copy).replace("__SCHEMA_MARKUP_UPSTREAM__", schema_markup).replace("__COLD_EMAIL_UPSTREAM__", cold_email).replace("__COMPARISON_PAGE_UPSTREAM__", comparison_page).replace("__SALES_COLLATERAL_UPSTREAM__", sales_collateral).replace("__PRICING_ADVISOR_UPSTREAM__", pricing_advisor).replace("__CONTENT_STRATEGY_UPSTREAM__", content_strategy).replace("__AB_TEST_UPSTREAM__", ab_test).replace("__RETENTION_UPSTREAM__", retention)
if "__" in text:
    raise SystemExit("unresolved upstream placeholder")
Path(target).write_text(text)
PY
python3 - "$CRAWLER_CONTAINER" deploy/fixtures.astudio.agency.caddy "$RENDERED_FIXTURES" <<'PY'
import sys
from pathlib import Path
crawler, source, target = sys.argv[1:]
text = Path(source).read_text().replace("__CRAWLER_PLUGIN_UPSTREAM__", crawler)
if "__CRAWLER_PLUGIN_UPSTREAM__" in text:
    raise SystemExit("unresolved fixture upstream placeholder")
Path(target).write_text(text)
PY

cp "$CADDYFILE" "$BACKUP"
python3 deploy/update-caddy.py "$CADDYFILE" "$RENDERED_BLOCK"
python3 deploy/update-fixture-caddy.py "$CADDYFILE" "$RENDERED_FIXTURES"
CONFIG_MUTATED=1
if ! docker exec "$CADDY_CONTAINER" caddy validate --config /etc/caddy/Caddyfile; then
  exit 1
fi
SWITCHED=1
docker exec "$CADDY_CONTAINER" caddy reload --config /etc/caddy/Caddyfile

check_health() {
  local url="$1"
  local service="$2"
  local retry_delay="${3:-2}"
  curl --fail --silent --show-error --retry 5 --retry-delay "$retry_delay" "$url" \
    | python3 -c "import json,sys; data=json.load(sys.stdin); assert data['status'] == 'ok' and data['service'] == '$service'"
}
check_mcp() {
  local url="$1"
  local service="$2"
  local expected_tools="$3"
  curl --fail --silent --show-error \
    -H 'Content-Type: application/json' \
    -H 'Accept: application/json, text/event-stream' \
    --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"deploy-check","version":"1"}}}' \
    "$url" \
    | python3 -c "import json,sys; data=json.load(sys.stdin); assert data['result']['serverInfo']['name'] == '$service'"
  curl --fail --silent --show-error \
    -H 'Content-Type: application/json' \
    -H 'Accept: application/json, text/event-stream' \
    --data '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
    "$url" \
    | python3 -c "import json,sys; data=json.load(sys.stdin); tools=data['result']['tools']; actual={tool['name'] for tool in tools}; expected=set('$expected_tools'.split(',')); assert actual == expected, (actual, expected); assert all(isinstance(tool.get('inputSchema'), dict) and tool['inputSchema'].get('type') == 'object' for tool in tools); assert all(isinstance(tool.get('outputSchema'), dict) and tool['outputSchema'].get('type') == 'object' for tool in tools)"
}

check_resources() {
  local url="$1"
  local expected_resources="$2"
  python3 - "$url" "$expected_resources" <<'PY'
import json
import sys
import urllib.request

url, expected_csv = sys.argv[1:]
headers = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream", "User-Agent": "astudio-plugin-tools-deploy-check/1.0"}

def post(payload):
    request = urllib.request.Request(url, data=json.dumps(payload).encode(), headers=headers, method="POST")
    with urllib.request.urlopen(request, timeout=20) as response:
        return json.load(response)

listed = post({"jsonrpc": "2.0", "id": 10, "method": "resources/list"})["result"]["resources"]
expected = set(expected_csv.split(","))
actual = {resource["uri"] for resource in listed}
assert actual == expected, (actual, expected)
closed_csp = {"connectDomains": [], "resourceDomains": [], "frameDomains": [], "baseUriDomains": []}
for index, resource in enumerate(listed, start=11):
    assert resource["mimeType"] == "text/html;profile=mcp-app"
    assert resource["_meta"]["ui"]["csp"] == closed_csp
    content = post({"jsonrpc": "2.0", "id": index, "method": "resources/read", "params": {"uri": resource["uri"]}})["result"]["contents"][0]
    assert content["uri"] == resource["uri"]
    assert content["mimeType"] == "text/html;profile=mcp-app"
    assert content["_meta"]["ui"]["csp"] == closed_csp
    assert content["text"].strip()
    assert "globalThis.ExtApps=" in content["text"]
    assert "/*__EXT_APPS_BUNDLE__*/" not in content["text"]
PY
}

check_health https://www.astudio.agency/tools/health pdf-table-to-excel
check_health https://www.astudio.agency/openai-plugins/pdf-table-to-excel/ready pdf-table-to-excel
check_mcp https://www.astudio.agency/openai-plugins/pdf-table-to-excel/mcp pdf-table-to-excel convert_pdf_tables_to_excel
check_resources https://www.astudio.agency/openai-plugins/pdf-table-to-excel/mcp ui://pdf-table-to-excel/result-preview.html
check_health https://www.astudio.agency/openai-plugins/gcc-arabic-writer/health gcc-arabic-writer
check_health https://www.astudio.agency/openai-plugins/gcc-arabic-writer/ready gcc-arabic-writer
check_mcp https://www.astudio.agency/openai-plugins/gcc-arabic-writer/mcp gcc-arabic-writer prepare_gcc_arabic_brief,check_arabic_factual_fidelity,lint_gcc_arabic_copy
check_resources https://www.astudio.agency/openai-plugins/gcc-arabic-writer/mcp ui://gcc-arabic-writer/brief-builder.html,ui://gcc-arabic-writer/copy-review.html
check_health https://www.astudio.agency/openai-plugins/ad-creative-lab/health ad-creative-lab
check_mcp https://www.astudio.agency/openai-plugins/ad-creative-lab/mcp ad-creative-lab prepare_campaign_brief,review_campaign_brief,approve_campaign_brief,present_concept_options,submit_concept_decision,validate_platform_copy,export_creative_package
check_health https://www.astudio.agency/openai-plugins/growth-marketing-planner/health growth-marketing-planner
check_health https://www.astudio.agency/openai-plugins/growth-marketing-planner/ready growth-marketing-planner
check_mcp https://www.astudio.agency/openai-plugins/growth-marketing-planner/mcp growth-marketing-planner open_growth_brief,review_growth_brief,compare_growth_strategies,finalize_growth_plan,export_growth_plan
check_health https://www.astudio.agency/openai-plugins/social-content-planner/health social-content-planner
check_health https://www.astudio.agency/openai-plugins/social-content-planner/ready social-content-planner
check_mcp https://www.astudio.agency/openai-plugins/social-content-planner/mcp social-content-planner open_social_brief,review_social_brief,approve_social_brief,draft_content_calendar,request_calendar_revision,export_content_calendar
check_resources https://www.astudio.agency/openai-plugins/social-content-planner/mcp ui://social-content-planner/brief-builder.html,ui://social-content-planner/brief-review.html,ui://social-content-planner/calendar-preview.html,ui://social-content-planner/export-panel.html
check_health https://www.astudio.agency/openai-plugins/cold-email-writer/health cold-email-writer
check_health https://www.astudio.agency/openai-plugins/cold-email-writer/ready cold-email-writer
check_mcp https://www.astudio.agency/openai-plugins/cold-email-writer/mcp cold-email-writer open_cold_email_brief,review_cold_email_brief,approve_cold_email_brief,draft_cold_email_sequence,submit_variant_selection,export_cold_email_sequence
check_health https://www.astudio.agency/openai-plugins/competitor-comparison-builder/health competitor-comparison-builder
check_health https://www.astudio.agency/openai-plugins/competitor-comparison-builder/ready competitor-comparison-builder
check_mcp https://www.astudio.agency/openai-plugins/competitor-comparison-builder/mcp competitor-comparison-builder open_comparison_brief,review_comparison_brief,approve_comparison_brief,validate_comparison_page,request_page_revision,export_comparison_page
check_resources https://www.astudio.agency/openai-plugins/competitor-comparison-builder/mcp ui://competitor-comparison-builder/brief-builder.html,ui://competitor-comparison-builder/brief-review.html,ui://competitor-comparison-builder/copy-comparison.html,ui://competitor-comparison-builder/export-panel.html
check_health https://www.astudio.agency/openai-plugins/sales-collateral-builder/health sales-collateral-builder
check_health https://www.astudio.agency/openai-plugins/sales-collateral-builder/ready sales-collateral-builder
check_mcp https://www.astudio.agency/openai-plugins/sales-collateral-builder/mcp sales-collateral-builder open_collateral_brief,review_collateral_brief,approve_collateral_brief,check_collateral,request_collateral_revision,export_collateral
check_resources https://www.astudio.agency/openai-plugins/sales-collateral-builder/mcp ui://sales-collateral-builder/brief-builder.html,ui://sales-collateral-builder/brief-review.html,ui://sales-collateral-builder/collateral-preview.html,ui://sales-collateral-builder/export-panel.html
check_health https://www.astudio.agency/openai-plugins/pricing-packaging-advisor/health pricing-packaging-advisor
check_health https://www.astudio.agency/openai-plugins/pricing-packaging-advisor/ready pricing-packaging-advisor
check_mcp https://www.astudio.agency/openai-plugins/pricing-packaging-advisor/mcp pricing-packaging-advisor open_pricing_brief,review_pricing_brief,approve_pricing_brief,compare_pricing_options,select_pricing_option,export_pricing_plan
check_resources https://www.astudio.agency/openai-plugins/pricing-packaging-advisor/mcp ui://pricing-packaging-advisor/brief-builder.html,ui://pricing-packaging-advisor/brief-review.html,ui://pricing-packaging-advisor/options.html,ui://pricing-packaging-advisor/export-panel.html
check_health https://www.astudio.agency/openai-plugins/content-strategy-planner/health content-strategy-planner
check_health https://www.astudio.agency/openai-plugins/content-strategy-planner/ready content-strategy-planner
check_mcp https://www.astudio.agency/openai-plugins/content-strategy-planner/mcp content-strategy-planner open_content_brief,review_content_brief,approve_content_brief,check_content_strategy,request_strategy_revision,export_content_strategy
check_resources https://www.astudio.agency/openai-plugins/content-strategy-planner/mcp ui://content-strategy-planner/brief-builder.html,ui://content-strategy-planner/brief-review.html,ui://content-strategy-planner/strategy-preview.html,ui://content-strategy-planner/export-panel.html
check_health https://www.astudio.agency/openai-plugins/ab-test-planner/health ab-test-planner
check_health https://www.astudio.agency/openai-plugins/ab-test-planner/ready ab-test-planner
check_mcp https://www.astudio.agency/openai-plugins/ab-test-planner/mcp ab-test-planner open_test_brief,review_test_brief,approve_test_brief,plan_ab_test,request_test_revision,export_test_plan
check_resources https://www.astudio.agency/openai-plugins/ab-test-planner/mcp ui://ab-test-planner/brief-builder.html,ui://ab-test-planner/brief-review.html,ui://ab-test-planner/plan-options.html,ui://ab-test-planner/export-panel.html
check_health https://www.astudio.agency/openai-plugins/retention-playbook/health retention-playbook
check_health https://www.astudio.agency/openai-plugins/retention-playbook/ready retention-playbook
check_mcp https://www.astudio.agency/openai-plugins/retention-playbook/mcp retention-playbook open_retention_brief,review_retention_brief,approve_retention_brief,check_retention_playbook,request_playbook_revision,export_retention_playbook
check_resources https://www.astudio.agency/openai-plugins/retention-playbook/mcp ui://retention-playbook/brief-builder.html,ui://retention-playbook/brief-review.html,ui://retention-playbook/playbook-preview.html,ui://retention-playbook/export-panel.html
ACTUAL_OPENAI_CHALLENGE="$(curl --fail --silent --show-error https://www.astudio.agency/.well-known/openai-apps-challenge)"
if [ "$ACTUAL_OPENAI_CHALLENGE" != "$EXPECTED_OPENAI_CHALLENGE" ]; then
  echo "OpenAI Apps challenge response mismatch" >&2
  exit 1
fi
curl --fail --silent --show-error \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"open_growth_brief","arguments":{}}}' \
  https://www.astudio.agency/openai-plugins/growth-marketing-planner/mcp \
  | python3 -c 'import json,sys; data=json.load(sys.stdin); result=data["result"]; assert not result.get("isError"); structured=result["structuredContent"]; assert structured["formVersion"] == "1.0.0" and structured["requiredFields"]'
check_health https://www.astudio.agency/openai-plugins/ai-crawler-readiness-auditor/health ai-crawler-readiness-auditor 15
check_health https://www.astudio.agency/openai-plugins/ai-crawler-readiness-auditor/ready ai-crawler-readiness-auditor 15
check_mcp https://www.astudio.agency/openai-plugins/ai-crawler-readiness-auditor/mcp ai-crawler-readiness-auditor validate_audit_target,run_readiness_audit
python3 deploy/check-crawler-public.py https://www.astudio.agency/openai-plugins/ai-crawler-readiness-auditor/mcp
check_health https://www.astudio.agency/openai-plugins/open-data-fetcher/health open-data-fetcher
check_health https://www.astudio.agency/openai-plugins/open-data-fetcher/ready open-data-fetcher
check_mcp https://www.astudio.agency/openai-plugins/open-data-fetcher/mcp open-data-fetcher search_open_data,discover_datasets,inspect_open_dataset,preview_open_dataset,prepare_open_data_export
check_health https://www.astudio.agency/openai-plugins/editable-diagram-builder/health editable-diagram-builder
check_health https://www.astudio.agency/openai-plugins/editable-diagram-builder/ready editable-diagram-builder
check_mcp https://www.astudio.agency/openai-plugins/editable-diagram-builder/mcp editable-diagram-builder open_diagram_brief,confirm_diagram_brief,render_diagram_preview,apply_diagram_edits,export_excalidraw
check_health https://www.astudio.agency/openai-plugins/verified-buy-link/health verified-buy-link
check_health https://www.astudio.agency/openai-plugins/verified-buy-link/ready verified-buy-link
check_mcp https://www.astudio.agency/openai-plugins/verified-buy-link/mcp verified-buy-link open_verified_buy_link,verify_buy_options,render_buy_comparison,inspect_buy_option,refresh_buy_options
check_health https://www.astudio.agency/openai-plugins/grounded-citations/health grounded-citations
check_health https://www.astudio.agency/openai-plugins/grounded-citations/ready grounded-citations
check_mcp https://www.astudio.agency/openai-plugins/grounded-citations/mcp grounded-citations prepare_scope,confirm_scope,verify_quote,preview_evidence,verify_draft,render_citations,end_session
check_health https://www.astudio.agency/openai-plugins/launch-plan-builder/health launch-plan-builder
check_health https://www.astudio.agency/openai-plugins/launch-plan-builder/ready launch-plan-builder
check_mcp https://www.astudio.agency/openai-plugins/launch-plan-builder/mcp launch-plan-builder open_launch_brief,review_launch_brief,approve_launch_brief,draft_launch_plan,request_plan_revision,export_launch_plan
check_health https://www.astudio.agency/openai-plugins/schema-markup-generator/health schema-markup-generator
check_health https://www.astudio.agency/openai-plugins/schema-markup-generator/ready schema-markup-generator
check_mcp https://www.astudio.agency/openai-plugins/schema-markup-generator/mcp schema-markup-generator open_schema_brief,review_schema_brief,approve_schema_brief,generate_schema_markup,check_schema_markup,export_schema_markup
check_health https://www.astudio.agency/openai-plugins/landing-page-copy-check/health landing-page-copy-check
check_health https://www.astudio.agency/openai-plugins/landing-page-copy-check/ready landing-page-copy-check
check_mcp https://www.astudio.agency/openai-plugins/landing-page-copy-check/mcp landing-page-copy-check open_page_brief,review_page_brief,approve_page_brief,draft_page_copy,check_page_conversion,select_page_copy_variant,export_page_copy
curl --fail --silent --show-error \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"prepare_gcc_arabic_brief","arguments":{"task":"tagline","market":"pan-arab","mandatory_facts":[],"protected_literals":[],"constraints":[]}}}' \
  https://www.astudio.agency/openai-plugins/gcc-arabic-writer/mcp \
  | python3 -c 'import json,sys; data=json.load(sys.stdin); result=data["result"]; assert not result.get("isError"); assert result["structuredContent"]["language_policy"] == "Modern Standard Arabic"'

PDF_CHECK_JSON="/tmp/pdf-plugin-check-${DEPLOY_ID}.json"
PDF_CHECK_XLSX="/tmp/pdf-plugin-check-${DEPLOY_ID}.xlsx"
curl --fail --silent --show-error \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"convert_pdf_tables_to_excel","arguments":{"file":{"download_url":"https://www.astudio.agency/tools/review/sample-invoice.pdf","file_id":"deploy-review-sample","file_name":"sample-invoice.pdf","mime_type":"application/pdf"},"output_filename":"deploy-check.xlsx"}}}' \
  https://www.astudio.agency/openai-plugins/pdf-table-to-excel/mcp > "$PDF_CHECK_JSON"
PDF_CHECK_URL="$(python3 -c 'import json,sys; data=json.load(open(sys.argv[1])); result=data["result"]; assert not result.get("isError"); structured=result["structuredContent"]; assert structured["tables"] >= 1 and structured["pages"] >= 1; print(structured["download_url"])' "$PDF_CHECK_JSON")"
curl --fail --silent --show-error "$PDF_CHECK_URL" -o "$PDF_CHECK_XLSX"
python3 -c 'import sys,zipfile; assert zipfile.is_zipfile(sys.argv[1]); archive=zipfile.ZipFile(sys.argv[1]); names=set(archive.namelist()); assert "[Content_Types].xml" in names and "xl/workbook.xml" in names' "$PDF_CHECK_XLSX"
rm -f "$PDF_CHECK_JSON" "$PDF_CHECK_XLSX"

printf '%s\n' "$PDF_CONTAINER" > "${PDF_STATE_FILE}.tmp"
printf '%s\n' "$ARABIC_CONTAINER" > "${ARABIC_STATE_FILE}.tmp"
printf '%s\n' "$AD_CONTAINER" > "${AD_STATE_FILE}.tmp"
printf '%s\n' "$GROWTH_CONTAINER" > "${GROWTH_STATE_FILE}.tmp"
printf '%s\n' "$SOCIAL_PLANNER_CONTAINER" > "${SOCIAL_PLANNER_STATE_FILE}.tmp"
printf '%s\n' "$CRAWLER_CONTAINER" > "${CRAWLER_STATE_FILE}.tmp"
printf '%s\n' "$DATA_CONTAINER" > "${DATA_STATE_FILE}.tmp"
printf '%s\n' "$DIAGRAM_CONTAINER" > "${DIAGRAM_STATE_FILE}.tmp"
printf '%s\n' "$BUY_LINK_CONTAINER" > "${BUY_LINK_STATE_FILE}.tmp"
printf '%s\n' "$GROUNDED_CONTAINER" > "${GROUNDED_STATE_FILE}.tmp"
printf '%s\n' "$LAUNCH_PLAN_CONTAINER" > "${LAUNCH_PLAN_STATE_FILE}.tmp"
printf '%s\n' "$LANDING_COPY_CONTAINER" > "${LANDING_COPY_STATE_FILE}.tmp"
printf '%s\n' "$SCHEMA_MARKUP_CONTAINER" > "${SCHEMA_MARKUP_STATE_FILE}.tmp"
printf '%s\n' "$COLD_EMAIL_CONTAINER" > "${COLD_EMAIL_STATE_FILE}.tmp"
printf '%s\n' "$COMPARISON_PAGE_CONTAINER" > "${COMPARISON_PAGE_STATE_FILE}.tmp"
printf '%s\n' "$SALES_COLLATERAL_CONTAINER" > "${SALES_COLLATERAL_STATE_FILE}.tmp"
printf '%s\n' "$PRICING_ADVISOR_CONTAINER" > "${PRICING_ADVISOR_STATE_FILE}.tmp"
printf '%s\n' "$CONTENT_STRATEGY_CONTAINER" > "${CONTENT_STRATEGY_STATE_FILE}.tmp"
printf '%s\n' "$AB_TEST_CONTAINER" > "${AB_TEST_STATE_FILE}.tmp"
printf '%s\n' "$RETENTION_CONTAINER" > "${RETENTION_STATE_FILE}.tmp"
mv "${PDF_STATE_FILE}.tmp" "$PDF_STATE_FILE"
mv "${ARABIC_STATE_FILE}.tmp" "$ARABIC_STATE_FILE"
mv "${AD_STATE_FILE}.tmp" "$AD_STATE_FILE"
mv "${GROWTH_STATE_FILE}.tmp" "$GROWTH_STATE_FILE"
mv "${SOCIAL_PLANNER_STATE_FILE}.tmp" "$SOCIAL_PLANNER_STATE_FILE"
mv "${CRAWLER_STATE_FILE}.tmp" "$CRAWLER_STATE_FILE"
mv "${DATA_STATE_FILE}.tmp" "$DATA_STATE_FILE"
mv "${DIAGRAM_STATE_FILE}.tmp" "$DIAGRAM_STATE_FILE"
mv "${BUY_LINK_STATE_FILE}.tmp" "$BUY_LINK_STATE_FILE"
mv "${GROUNDED_STATE_FILE}.tmp" "$GROUNDED_STATE_FILE"
mv "${LAUNCH_PLAN_STATE_FILE}.tmp" "$LAUNCH_PLAN_STATE_FILE"
mv "${LANDING_COPY_STATE_FILE}.tmp" "$LANDING_COPY_STATE_FILE"
mv "${SCHEMA_MARKUP_STATE_FILE}.tmp" "$SCHEMA_MARKUP_STATE_FILE"
mv "${COLD_EMAIL_STATE_FILE}.tmp" "$COLD_EMAIL_STATE_FILE"
mv "${COMPARISON_PAGE_STATE_FILE}.tmp" "$COMPARISON_PAGE_STATE_FILE"
mv "${SALES_COLLATERAL_STATE_FILE}.tmp" "$SALES_COLLATERAL_STATE_FILE"
mv "${PRICING_ADVISOR_STATE_FILE}.tmp" "$PRICING_ADVISOR_STATE_FILE"
mv "${CONTENT_STRATEGY_STATE_FILE}.tmp" "$CONTENT_STRATEGY_STATE_FILE"
mv "${AB_TEST_STATE_FILE}.tmp" "$AB_TEST_STATE_FILE"
mv "${RETENTION_STATE_FILE}.tmp" "$RETENTION_STATE_FILE"
COMMITTED=1
rm -f "$LEGACY_STATE_FILE"
for previous in "$PREVIOUS_PDF_CONTAINER" "$PREVIOUS_ARABIC_CONTAINER" "$PREVIOUS_AD_CONTAINER" "$PREVIOUS_GROWTH_CONTAINER" "$PREVIOUS_SOCIAL_PLANNER_CONTAINER" "$PREVIOUS_CRAWLER_CONTAINER" "$PREVIOUS_DATA_CONTAINER" "$PREVIOUS_DIAGRAM_CONTAINER" "$PREVIOUS_BUY_LINK_CONTAINER" "$PREVIOUS_GROUNDED_CONTAINER" "$PREVIOUS_LAUNCH_PLAN_CONTAINER" "$PREVIOUS_LANDING_COPY_CONTAINER" "$PREVIOUS_SCHEMA_MARKUP_CONTAINER" "$PREVIOUS_COLD_EMAIL_CONTAINER" "$PREVIOUS_COMPARISON_PAGE_CONTAINER" "$PREVIOUS_SALES_COLLATERAL_CONTAINER" "$PREVIOUS_PRICING_ADVISOR_CONTAINER" "$PREVIOUS_CONTENT_STRATEGY_CONTAINER" "$PREVIOUS_AB_TEST_CONTAINER" "$PREVIOUS_RETENTION_CONTAINER"; do
  if [ -n "$previous" ] && [ "$previous" != "$PDF_CONTAINER" ] && [ "$previous" != "$ARABIC_CONTAINER" ] && [ "$previous" != "$AD_CONTAINER" ] && [ "$previous" != "$GROWTH_CONTAINER" ] && [ "$previous" != "$SOCIAL_PLANNER_CONTAINER" ] && [ "$previous" != "$CRAWLER_CONTAINER" ] && [ "$previous" != "$DATA_CONTAINER" ] && [ "$previous" != "$DIAGRAM_CONTAINER" ] && [ "$previous" != "$BUY_LINK_CONTAINER" ] && [ "$previous" != "$GROUNDED_CONTAINER" ] && [ "$previous" != "$LAUNCH_PLAN_CONTAINER" ] && [ "$previous" != "$LANDING_COPY_CONTAINER" ] && [ "$previous" != "$SCHEMA_MARKUP_CONTAINER" ] && [ "$previous" != "$COLD_EMAIL_CONTAINER" ] && [ "$previous" != "$COMPARISON_PAGE_CONTAINER" ] && [ "$previous" != "$SALES_COLLATERAL_CONTAINER" ] && [ "$previous" != "$PRICING_ADVISOR_CONTAINER" ] && [ "$previous" != "$CONTENT_STRATEGY_CONTAINER" ] && [ "$previous" != "$AB_TEST_CONTAINER" ] && [ "$previous" != "$RETENTION_CONTAINER" ]; then
    docker rm -f "$previous" >/dev/null 2>&1 || true
  fi
done
rm -f "$BACKUP" "$RENDERED_BLOCK" "$RENDERED_FIXTURES"

echo "deployed ${RELEASE_SHA} as ${PDF_CONTAINER}, ${ARABIC_CONTAINER}, ${AD_CONTAINER}, ${GROWTH_CONTAINER}, ${SOCIAL_PLANNER_CONTAINER}, ${CRAWLER_CONTAINER}, ${DATA_CONTAINER}, ${DIAGRAM_CONTAINER}, ${BUY_LINK_CONTAINER}, ${GROUNDED_CONTAINER}, ${LAUNCH_PLAN_CONTAINER}, ${LANDING_COPY_CONTAINER}, ${SCHEMA_MARKUP_CONTAINER}, ${COLD_EMAIL_CONTAINER}, ${COMPARISON_PAGE_CONTAINER}, ${SALES_COLLATERAL_CONTAINER}, ${PRICING_ADVISOR_CONTAINER}, ${CONTENT_STRATEGY_CONTAINER}, ${AB_TEST_CONTAINER} and ${RETENTION_CONTAINER}"
