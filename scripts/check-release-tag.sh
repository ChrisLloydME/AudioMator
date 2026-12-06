#!/usr/bin/env bash
# Check an AudioMator release candidate without creating a tag or release.
set -euo pipefail

tag=${1:?Expected an AudioMator release tag}
if [[ ! "$tag" =~ ^V[0-9]+([.][0-9]+)+B[1-9][0-9]*$ ]]; then
    echo "Expected a release tag in V<version>B<build> format." >&2
    exit 1
fi

tags=$(gh api "repos/$GITHUB_REPOSITORY/git/matching-refs/tags/$tag" --jq '.[].ref')
releases=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq '.[].tag_name')
if grep -Fxq -- "refs/tags/$tag" <<< "$tags" || grep -Fxq -- "$tag" <<< "$releases"; then
    echo "A tag or release already exists for $tag." >&2
    exit 1
fi

latest=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest" --jq '.tag_name')
if [[ ! "$latest" =~ ^V[0-9]+([.][0-9]+)+B[0-9]+$ ]]; then
    echo "Cannot compare the build number of the latest stable release." >&2
    exit 1
fi

# Compare decimal build numbers without shell integer overflow or octal interpretation.
python3 - "${tag##*B}" "${latest##*B}" <<'PY'
import sys

if int(sys.argv[1]) <= int(sys.argv[2]):
    sys.exit("Candidate build must exceed the latest stable release build.")
PY
