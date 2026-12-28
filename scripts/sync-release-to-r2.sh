#!/usr/bin/env bash
# Mirror the latest published GitHub release into Cloudflare R2, and publish the
# `releases/latest.json` manifest that the marketing site reads.
#
# Safe to run repeatedly: it compares GitHub with what R2 already holds and only
# transfers the difference. That matters because release assets are uploaded by
# hand, often hours after the release is published, and GitHub sends no event
# when an asset is added.
#
# It always follows GitHub's "latest" release, never the release that triggered
# it, so editing the notes of an old release cannot roll the site back.
#
# Uses the S3 API rather than `wrangler r2 object put`, which refuses files over
# 300 MiB (the ChengFlow .msi is larger).
#
# Required env: R2_ENDPOINT, R2_BUCKET, R2_PUBLIC_BASE_URL (no trailing slash,
#   ends in /releases), AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, GH_TOKEN
# Optional env: RELEASE_REPO, DRY_RUN=1
set -euo pipefail

REPO="${RELEASE_REPO:-chengrouter/chengos}"
: "${R2_ENDPOINT:?}" "${R2_BUCKET:?}" "${R2_PUBLIC_BASE_URL:?}"
BASE_URL="${R2_PUBLIC_BASE_URL%/}"
if [[ ! "$BASE_URL" =~ ^https://.+/releases$ ]]; then
    echo "R2_PUBLIC_BASE_URL must look like https://host/releases, got: $BASE_URL" >&2
    exit 1
fi

export AWS_DEFAULT_REGION=auto
# R2 does not implement the newer default checksums of the AWS CLI everywhere.
export AWS_REQUEST_CHECKSUM_CALCULATION=when_required
export AWS_RESPONSE_CHECKSUM_VALIDATION=when_required

log() { echo "[r2-sync] $*"; }
r2() { aws --endpoint-url "$R2_ENDPOINT" "$@"; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# --- Desired state, from GitHub -------------------------------------------------
# Ids, groups and patterns mirror SUPPORTED_ASSETS in the site's
# lib/config/release-manifest.ts. Keep the two in step.
gh api "repos/${REPO}/releases/latest" > "$work/release.json"
jq --arg base "$BASE_URL" '
  . as $r | ($r.tag_name | ltrimstr("v")) as $v |
  [
    {id:"windows-app",      group:"windows", product:"ChengApp",  names:["ChengApp_\($v)_x64_en-US.msi","ChengApp_\($v)_x64-setup.exe"]},
    {id:"windows-engine",   group:"windows", product:"ChengFlow", names:["ChengFlow_\($v)_x64_en-US.msi"]},
    {id:"linux-amd64",      group:"linux",   product:"ChengOS",   names:["chengos-full-linux-amd64-v\($v).tar.gz"]},
    {id:"linux-app-deb",    group:"linux",   product:"ChengApp",  names:["ChengApp_\($v)_amd64.deb"]},
    {id:"linux-engine-deb", group:"linux",   product:"ChengFlow", names:["ChengFlow_\($v)_amd64.deb"]},
    {id:"android-arm64",    group:"android", product:"ChengApp",  names:["ChengApp_\($v)_android.apk"]}
  ] as $defs |
  {
    version: $r.tag_name,
    releasedAt: $r.published_at,
    releaseNotesUrl: $r.html_url,
    openwrtInstallerUrl: null,
    platforms: [
      $defs[] as $d
      | first($d.names[] as $n | $r.assets[] | select(.name == $n and .state == "uploaded")) as $a
      | {
          id: $d.id, group: $d.group, product: $d.product,
          assetName: $a.name,
          url: $a.browser_download_url,
          mirrorUrl: "\($base)/\($r.tag_name)/\($a.name)",
          available: true,
          sizeBytes: $a.size,
          sha256: (($a.digest // "") | if startswith("sha256:") then ltrimstr("sha256:")
                   else error("GitHub reports no SHA-256 for \($a.name)") end),
          minimumOs: null
        }
    ],
    roadmapOnly: ["macos","ios"]
  }' "$work/release.json" > "$work/latest.json"

version="$(jq -r .version "$work/latest.json")"
if [[ "$(jq '.platforms | length' "$work/latest.json")" == 0 ]]; then
    log "$version has no downloadable assets yet; leaving the mirror as it is."
    exit 0
fi

# --- Current state, from R2 -----------------------------------------------------
# Read through the S3 API, not the public URL, which may be cached. A listing
# failure (bad credentials, wrong bucket) aborts here instead of looking empty.
r2 s3api list-objects-v2 --bucket "$R2_BUCKET" --prefix releases/ --output json > "$work/list.json"
jq -r '.Contents[]?.Key' "$work/list.json" > "$work/keys"
echo '{}' > "$work/current.json"
if grep -qxF releases/latest.json "$work/keys"; then
    r2 s3 cp "s3://$R2_BUCKET/releases/latest.json" "$work/current.json" --only-show-errors
fi
previous="$(jq -r '.version // ""' "$work/current.json")"

# --- Upload what is missing or changed ------------------------------------------
changed=0
while IFS=$'\t' read -r name sha; do
    key="releases/$version/$name"
    mirrored="$(jq -r --arg v "$version" --arg n "$name" '
        select(.version == $v) | .platforms[]? | select(.assetName == $n) | .sha256' "$work/current.json")"
    if [[ "$mirrored" == "$sha" ]] && grep -qxF "$key" "$work/keys"; then
        continue
    fi
    changed=1
    if [[ -n "${DRY_RUN:-}" ]]; then
        log "[dry-run] would upload $key"
        continue
    fi
    log "Copying $name"
    gh release download "$version" --repo "$REPO" --pattern "$name" --dir "$work"
    echo "$sha  $work/$name" | sha256sum --check --quiet
    # Assets are sometimes replaced under the same name, so no `immutable`.
    r2 s3 cp "$work/$name" "s3://$R2_BUCKET/$key" --only-show-errors \
        --content-type application/octet-stream --cache-control 'public, max-age=3600'
    rm -f "$work/$name"
    # Never point the site at a URL the public cannot fetch.
    if ! curl -fsSI --retry 5 --retry-all-errors --max-time 30 "$BASE_URL/$version/$name" > /dev/null; then
        echo "Uploaded, but $BASE_URL/$version/$name is not publicly reachable. Check the bucket's custom domain." >&2
        exit 1
    fi
done < <(jq -r '.platforms[] | [.assetName, .sha256] | @tsv' "$work/latest.json")

if [[ $changed == 0 ]] && jq -e --slurpfile c "$work/current.json" '. == $c[0]' "$work/latest.json" > /dev/null; then
    log "$version is already fully mirrored."
    exit 0
fi
if [[ -n "${DRY_RUN:-}" ]]; then
    log "[dry-run] would publish this releases/latest.json:"
    cat "$work/latest.json"
    exit 0
fi

# --- Switch over, then prune ----------------------------------------------------
r2 s3 cp "$work/latest.json" "s3://$R2_BUCKET/releases/latest.json" --only-show-errors \
    --content-type 'application/json; charset=utf-8' --cache-control 'public, max-age=60'
log "Published $version with $(jq '.platforms | length' "$work/latest.json") download(s)."

# Keep the new and the previous version, so pages still open on the old one keep
# working. Only on a version change: otherwise "previous" is the current version.
if [[ -n "$previous" && "$previous" != "$version" ]]; then
    { grep -E '^releases/v[^/]+/' "$work/keys" || true; } | cut -d/ -f2 | sort -u |
    while read -r old; do
        [[ "$old" == "$version" || "$old" == "$previous" ]] && continue
        log "Pruning $old"
        r2 s3 rm "s3://$R2_BUCKET/releases/$old/" --recursive --only-show-errors
    done
fi
