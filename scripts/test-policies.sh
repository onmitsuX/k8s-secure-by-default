#!/usr/bin/env bash
# Installs every policy into the current cluster, then checks each test manifest
# with a server-side dry run:
#   <policy>/tests/deny/*.yaml   must be rejected by that policy's constraint
#   <policy>/tests/allow/*.yaml  must be admitted with all policies active
# Expects Gatekeeper to already be running (see .github/workflows/policy-tests.yml).
set -euo pipefail
cd "$(dirname "$0")/.."

POLICIES=(
  deny-privileged-containers
  disallow-latest-image
  enforce-tls-service
  require-non-root
  require-resource-limits
)

# Retry a command for up to ~90s. Gatekeeper needs a few seconds to create
# constraint CRDs and start enforcing new constraints.
retry() {
  local tries=0
  until "$@"; do
    tries=$((tries + 1))
    if [ "$tries" -ge 45 ]; then
      return 1
    fi
    sleep 2
  done
}

constraint_name() {
  awk '/^metadata:/ {m=1; next} m && /^  name:/ {print $2; exit}' "$1/constraint.yaml"
}

expect_denied() {
  local file=$1 constraint=$2 out
  if out=$(kubectl apply --dry-run=server -f "$file" 2>&1); then
    return 1
  fi
  grep -q "\[$constraint\]" <<<"$out"
}

echo "== Installing constraint templates"
for p in "${POLICIES[@]}"; do
  kubectl apply -f "$p/template.yaml"
done

echo "== Installing constraints"
for p in "${POLICIES[@]}"; do
  if ! retry kubectl apply -f "$p/constraint.yaml" >/dev/null 2>&1; then
    echo "FAIL  constraint for $p never became available. Template status:"
    kubectl get constrainttemplate -o jsonpath='{range .items[*]}{.metadata.name}{": "}{.status}{"\n"}{end}'
    exit 1
  fi
  echo "constraint/$(constraint_name "$p") applied"
done

failed=0

echo "== Manifests that should be denied"
for p in "${POLICIES[@]}"; do
  name=$(constraint_name "$p")
  for f in "$p"/tests/deny/*.yaml; do
    if retry expect_denied "$f" "$name"; then
      echo "PASS  denied by $name: $f"
    else
      echo "FAIL  expected $name to deny: $f"
      kubectl apply --dry-run=server -f "$f" 2>&1 | sed 's/^/      /' || true
      failed=1
    fi
  done
done

echo "== Manifests that should be allowed"
for p in "${POLICIES[@]}"; do
  for f in "$p"/tests/allow/*.yaml; do
    if out=$(kubectl apply --dry-run=server -f "$f" 2>&1); then
      echo "PASS  allowed: $f"
    else
      echo "FAIL  expected to be allowed: $f"
      sed 's/^/      /' <<<"$out"
      failed=1
    fi
  done
done

exit "$failed"
