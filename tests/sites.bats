#!/usr/bin/env bats
# Smoke tests: fetch every site from tests/sites.txt with default options.
# Binary under test: $SNITCHMD (default dist/snitchmd). Needs network.

bats_require_minimum_version 1.5.0

root="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
snitchmd="${SNITCHMD:-$root/dist/snitchmd}"

fingerprint() {
  run "$snitchmd" --no-cache --dump html https://tls.peet.ws/api/all
  [ "$status" -eq 0 ]
  [[ "$output" =~ \"ja4\":\ *\"t13d2013h2_a09f3c656075_7f0f34a4126d\" ]]
  [[ "$output" =~ \"akamai_fingerprint_hash\":\ *\"c52879e43202aeb92740be6e8c86ea96\" ]]
}

fetch_site() {
  run --separate-stderr "$snitchmd" --no-cache "$1"
  # On failure bats prints this: snitchmd's last log lines name the error.
  echo "$stderr" | tail -n 3
  [ "$status" -eq 0 ]
}

bats_test_function --description "tls fingerprint matches Safari 27" -- fingerprint

while read -r url; do
  [[ -z "$url" || "$url" == \#* ]] && continue
  bats_test_function --description "$url" -- fetch_site "$url"
done <"$BATS_TEST_DIRNAME/sites.txt"
