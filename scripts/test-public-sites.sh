#!/usr/bin/env bash
set -uo pipefail

if test "$#" -ne 1; then
  echo "Usage: $0 CT_LOG_LIST_CNF" >&2
  exit 2
fi

ct_log_list=$1
if ! test -r "$ct_log_list"; then
  echo "CT log list is not readable: $ct_log_list" >&2
  exit 2
fi

readonly timeout_seconds=${CT_SITE_TIMEOUT_SECONDS:-20}
readonly attempts=${CT_SITE_ATTEMPTS:-2}
readonly -a hosts=(
  www.cloudflare.com
  github.com
  www.apple.com
  www.google.com
  www.microsoft.com
  login.microsoftonline.com
  azure.microsoft.com
  aws.amazon.com
  www.amazon.com
  www.youtube.com
  www.facebook.com
  www.wikipedia.org
  www.linkedin.com
  www.reddit.com
  www.netflix.com
  www.dropbox.com
  www.paypal.com
  open.spotify.com
)

work_dir=$(mktemp -d "${TMPDIR:-/tmp}/ctlog-public-sites.XXXXXX")
trap 'rm -rf "$work_dir"' EXIT

failure_count=0

for host in "${hosts[@]}"; do
  passed=false
  last_log=

  for ((attempt = 1; attempt <= attempts; ++attempt)); do
    last_log="$work_dir/${host}.${attempt}.log"
    handshake_ok=false

    if timeout "$timeout_seconds" openssl s_client \
        -connect "$host:443" \
        -servername "$host" \
        -verify_return_error \
        -ct \
        -ctlogfile "$ct_log_list" \
        </dev/null >"$last_log" 2>&1; then
      handshake_ok=true
    fi

    valid_sct_count=$(grep -c 'SCT validation status: valid' "$last_log" || true)
    certificate_verified=$(grep -c '^Verification: OK$' "$last_log" || true)
    return_code_ok=$(grep -c '^Verify return code: 0 (ok)$' "$last_log" || true)

    has_valid_sct=false
    certificate_ok=false
    if test "$valid_sct_count" -gt 0; then
      has_valid_sct=true
    fi
    if test "$certificate_verified" -gt 0 && test "$return_code_ok" -gt 0; then
      certificate_ok=true
    fi

    if $handshake_ok && $has_valid_sct && $certificate_ok; then
      printf 'PASS  %-30s %s valid SCT(s)\n' "$host" "$valid_sct_count"
      passed=true
      break
    fi

    if test "$attempt" -lt "$attempts"; then
      printf 'RETRY %-30s attempt %s/%s failed\n' "$host" "$attempt" "$attempts" >&2
    fi
  done

  if ! $passed; then
    printf 'FAIL  %-30s no verified valid SCT after %s attempt(s)\n' \
      "$host" "$attempts" >&2
    grep -E 'SCT validation status|Verification:|Verify return code|verify error' \
      "$last_log" >&2 || true
    failure_count=$((failure_count + 1))
  fi
done

if test "$failure_count" -ne 0; then
  printf '%s public TLS site check(s) failed\n' "$failure_count" >&2
  exit 1
fi

printf 'All %s public TLS sites passed CT verification\n' "${#hosts[@]}"
