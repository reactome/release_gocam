#!/usr/bin/env bash
# Checks approved-models.sh against a small release folder: three models, one
# approved branch. Run from the repository's root.
set -euo pipefail

folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
mkdir "$folder/gocam"
# R-HSA-1 (approved) > R-HSA-2 > R-HSA-3; R-HSA-9 (not approved) > R-HSA-8,
# and R-HSA-9 > R-HSA-3 as well: a second parent does not make it unapproved.
# R-MMU-2 is another species' copy, under a top-level pathway of its own.
printf 'R-HSA-1\tR-HSA-2\nR-HSA-2\tR-HSA-3\nR-HSA-9\tR-HSA-8\nR-HSA-9\tR-HSA-3\nR-MMU-1\tR-MMU-2\n' \
    >"$folder/ReactomePathwaysRelation.txt"
for id in R-HSA-2 R-HSA-3 R-HSA-8; do touch "$folder/gocam/$id.ttl"; done

failed=0
check() {
    local name=$1 expected=$2 actual=$3
    if [ "$expected" = "$actual" ]; then
        echo "ok: $name"
    else
        echo "FAILED: $name"
        echo "  expected: $(echo "$expected" | tr '\n' ' ')"
        echo "  actual:   $(echo "$actual" | tr '\n' ' ')"
        failed=1
    fi
}

check "the approved branch's models, at every depth, and no others" \
    "$(printf 'gocam/R-HSA-2.ttl\ngocam/R-HSA-3.ttl')" \
    "$(./approved-models.sh "$folder" R-HSA-1)"

check "two approved top-level pathways" \
    "$(printf 'gocam/R-HSA-2.ttl\ngocam/R-HSA-3.ttl\ngocam/R-HSA-8.ttl')" \
    "$(./approved-models.sh "$folder" R-HSA-1 R-HSA-9)"

check "an approved pathway with no descendants and no model" \
    "" \
    "$(./approved-models.sh "$folder" R-HSA-404)"

# A cycle ends; an approved pathway's own model counts; Windows line endings
# read the same.
printf 'R-HSA-1\tR-HSA-2\r\nR-HSA-2\tR-HSA-3\r\nR-HSA-3\tR-HSA-2\r\n' \
    >"$folder/ReactomePathwaysRelation.txt"
touch "$folder/gocam/R-HSA-1.ttl"
check "a cycle, the approved pathway's own model and CRLF" \
    "$(printf 'gocam/R-HSA-1.ttl\ngocam/R-HSA-2.ttl\ngocam/R-HSA-3.ttl')" \
    "$(./approved-models.sh "$folder" R-HSA-1)"

rm "$folder/ReactomePathwaysRelation.txt"
if ./approved-models.sh "$folder" R-HSA-1 >/dev/null 2>&1; then
    echo "FAILED: a missing relation file is an error"
    failed=1
else
    echo "ok: a missing relation file is an error"
fi

exit $failed
