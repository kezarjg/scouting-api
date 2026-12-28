#!/usr/bin/env bash

# Requests that need no login. Run on its own in CI (npm run openapi-test:public)
# and as the first part of api.scouting.org-command.sh.
#
# Optic reports success even when no request reached the API, so every request
# here states the status it expects and the script fails if any differs.

OPTIC_PROXY="${OPTIC_PROXY:-https://api.scouting.org}"
failures=0

# request <expected status> <path>
request() {
  local expected="$1" path="$2" response status
  response="$(http --ignore-stdin --timeout=60 --print=hb "${OPTIC_PROXY}${path}")"
  status="$(printf '%s\n' "$response" | awk 'NR == 1 { print $2 }')"

  # Bodies are useful when documenting an endpoint, but only noise in CI.
  if [ -z "${CI:-}" ]; then
    printf '%s\n' "$response"
  fi

  if [ "$status" = "$expected" ]; then
    echo "ok: ${status} ${path}" >&2
  else
    echo "FAILED: ${path} expected ${expected}, got ${status:-no response}" >&2
    failures=$((failures + 1))
  fi
}

# advancements/ranks
request 200 /advancements/ranks
## unknown parameters are ignored
request 200 "/advancements/ranks?foo"
request 200 /advancements/ranks/1/requirements

# advancement catalogs
request 200 /advancements/awards
request 200 /advancements/adventures
request 200 /advancements/meritBadges
request 200 /advancements/ssElectives

# advancements/v2/ranks. Rank 1 is Scout; the others cover fields it leaves
# empty: Tiger (8) has adventures, Ordinary (16) has electives.
for rank_id in 1 8 16; do
  request 200 "/advancements/v2/ranks/${rank_id}"
  request 200 "/advancements/v2/ranks/${rank_id}/requirements"
done
## unknown rank
request 404 /advancements/v2/ranks/99999

# data lookups
request 200 /lookups/address/countries

if [ "$failures" -gt 0 ]; then
  echo "${failures} public request(s) did not return the expected status." >&2
  exit 1
fi
