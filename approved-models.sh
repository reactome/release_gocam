#!/usr/bin/env bash
# Lists the GO-CAM models curators have approved for publication: those of the
# pathways under an approved top-level pathway, one path per line relative to
# the release folder (gocam/R-HSA-….ttl), sorted.
#
#   approved-models.sh <release folder> <top-level pathway>...
#
# The release folder holds gocam/ and ReactomePathwaysRelation.txt (tab
# separated, parent then child, one line per link). A pathway is approved when
# it is an approved top-level pathway or descends from one by any path; a
# pathway without a model is skipped.
set -euo pipefail

if [ "$#" -lt 2 ]; then
    echo "usage: $0 <release folder> <top-level pathway>..." >&2
    exit 2
fi
folder=$1
shift
relation="$folder/ReactomePathwaysRelation.txt"
if [ ! -s "$relation" ]; then
    echo "$relation is missing or empty" >&2
    exit 1
fi

awk -F '\t' -v roots="$*" '
    { sub(/\r$/, "", $2); children[$1] = children[$1] " " $2 }
    END {
        n = split(roots, queue, " ")
        for (i = 1; i <= n; i++) seen[queue[i]] = 1
        for (head = 1; head <= n; head++) {
            m = split(children[queue[head]], kids, " ")
            for (j = 1; j <= m; j++)
                if (!(kids[j] in seen)) { seen[kids[j]] = 1; queue[++n] = kids[j] }
        }
        for (id in seen) print id
    }' "$relation" |
    sort |
    while read -r id; do
        if [ -f "$folder/gocam/$id.ttl" ]; then echo "gocam/$id.ttl"; fi
    done
