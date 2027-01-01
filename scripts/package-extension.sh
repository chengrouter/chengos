#!/usr/bin/env bash
#
# package-extension.sh — build the ChengTranslate browser extension archive.
#
#   scripts/package-extension.sh [OUTPUT_DIR]
#
# By default this is the public package: page translation only, without the
# publishing code and without access to any social platform. For the internal
# package with publishing:
#
#   CHENG_EXTENSION_INCLUDE_PUBLISHING=1 scripts/package-extension.sh [OUTPUT_DIR]
#
# Writes <OUTPUT_DIR>/cheng-translate.zip plus a checksums.txt entry, and prints
# the SHA-256 to stdout. Defaults to deploy/ui/downloads/.
#
# The archive is deterministic: the same source produces a byte-identical zip.
# That is what makes the published SHA-256 meaningful — a user can verify the
# download matches the release, and a rebuild can be compared against what
# shipped. Reproducibility requires fixing both the file timestamps and the entry
# order, since zip records mtimes and directory traversal order is not stable
# across machines.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${REPO_ROOT}/chengapp/extensions/cheng-translate"
OUT_DIR="${1:-${REPO_ROOT}/deploy/ui/downloads}"
NAME="cheng-translate"
INCLUDE_PUBLISHING="${CHENG_EXTENSION_INCLUDE_PUBLISHING:-0}"
case "$INCLUDE_PUBLISHING" in
  0|1) ;;
  *) echo "error: CHENG_EXTENSION_INCLUDE_PUBLISHING must be 0 or 1" >&2; exit 1 ;;
esac

command -v zip >/dev/null 2>&1 || { echo "error: 'zip' is not installed" >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "error: 'node' is not installed" >&2; exit 1; }
[[ -d "$SRC" ]] || { echo "error: extension source not found at $SRC" >&2; exit 1; }
[[ -f "${SRC}/manifest.json" ]] || { echo "error: ${SRC}/manifest.json is missing" >&2; exit 1; }

VERSION="$(node -p "require('${SRC}/manifest.json').version" 2>/dev/null || echo "unknown")"

mkdir -p "$OUT_DIR"
ZIP_PATH="${OUT_DIR}/${NAME}.zip"

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
WORK="${STAGING}/${NAME}"
mkdir -p "$WORK"

# Copy only what the browser actually loads. Development files (tsconfig,
# package.json, notes) would otherwise ship to every user and appear in the
# extension's own source view.
for item in manifest.json src assets _locales README.md LICENSE NOTICE; do
  [[ -e "${SRC}/${item}" ]] && cp -a "${SRC}/${item}" "${WORK}/"
done

# Strip anything that is not part of the shipped extension. Tests in particular:
# they are dead weight in every user's install, and they appear in the
# extension's own source view as if they were product code.
find "$WORK" \( \
    -name '.DS_Store' -o -name '*.swp' -o -name 'node_modules' \
    -o -name '*.test.mjs' -o -name '*.test.js' -o -name '*.spec.js' \
    -o -name 'tsconfig.json' -o -name 'package.json' \
  \) -prune -exec rm -rf {} + 2>/dev/null || true

# Prepare the staged copy for its audience. Shared files mark their publish-only
# parts with lines containing `publish:begin` and `publish:end`. Anything
# unexpected fails the build: a public package must not ship half stripped.
node - "$WORK" "$INCLUDE_PUBLISHING" <<'NODE'
const fs = require("node:fs");
const path = require("node:path");
const [work, include] = process.argv.slice(2);
const at = (...parts) => path.join(work, ...parts);
const fail = (why) => { console.error(`error: ${why}`); process.exit(1); };
const readJson = (file) => JSON.parse(fs.readFileSync(file, "utf8"));
const writeJson = (file, value) => fs.writeFileSync(file, JSON.stringify(value, null, 2) + "\n");
const isPublic = include === "0";

const localeFiles = fs.readdirSync(at("_locales")).sort().map((l) => at("_locales", l, "messages.json"));
for (const file of localeFiles) {
  const messages = readJson(file);
  if (!messages.extDescriptionPublic) fail(`${file} has no extDescriptionPublic`);
  if (isPublic) messages.extDescription = messages.extDescriptionPublic;
  delete messages.extDescriptionPublic;
  writeJson(file, messages);
}
if (!isPublic) process.exit(0);

fs.rmSync(at("src/publish"), { recursive: true });
fs.rmSync(at("src/sidebar/publish-panel.js"));

for (const name of ["README.md", "src/lib/api.js", "src/lib/i18n.js", "src/sidebar/sidebar.html", "src/sidebar/sidebar.css"]) {
  let inside = false;
  let blocks = 0;
  const kept = fs.readFileSync(at(name), "utf8").split("\n").filter((line) => {
    if (line.includes("publish:begin")) {
      if (inside) fail(`${name}: publish:begin inside another`);
      inside = true;
      blocks++;
      return false;
    }
    if (line.includes("publish:end")) {
      if (!inside) fail(`${name}: publish:end without publish:begin`);
      inside = false;
      return false;
    }
    return !inside;
  });
  if (inside || !blocks) fail(`${name}: publish markers are missing or not closed`);
  fs.writeFileSync(at(name), kept.join("\n"));
}

const manifest = readJson(at("manifest.json"));
const isPublish = (resource) => resource.startsWith("src/publish/");
manifest.web_accessible_resources = manifest.web_accessible_resources.filter((entry) => !entry.resources.some(isPublish));
writeJson(at("manifest.json"), manifest);

const social = /youtube|bilibili|xiaohongshu|reddit|\bx\.com|weixin|publish/i;
const check = (dir) => {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const file = path.join(dir, entry.name);
    if (entry.isDirectory()) check(file);
    else if (/\.(js|html|css|json|md)$/.test(entry.name)) {
      const line = fs.readFileSync(file, "utf8").split("\n").findIndex((l) => social.test(l));
      if (line >= 0) fail(`${path.relative(work, file)}:${line + 1} still mentions publishing or a social platform`);
    }
  }
};
check(work);
NODE

# Fixed timestamp (the zip epoch: DOS timestamps cannot represent anything
# earlier) so the archive does not change just because it was rebuilt.
find "$WORK" -exec touch -t 198001010000.00 {} +

rm -f "$ZIP_PATH"
(
  cd "$STAGING"
  # -X drops extra attributes (uid/gid, host timestamps); sorted input fixes the
  # entry order. Both are required for byte-identical rebuilds.
  find "$NAME" -type f | LC_ALL=C sort | zip -q -X -9 "$ZIP_PATH" -@
)

SHA="$(sha256sum "$ZIP_PATH" | cut -d' ' -f1)"

# A checksums file next to the artifact, so the UI can show a verifiable hash.
CHECKSUMS="${OUT_DIR}/checksums.txt"
if [[ -f "$CHECKSUMS" ]]; then
  grep -v "  ${NAME}.zip\$" "$CHECKSUMS" > "${CHECKSUMS}.tmp" 2>/dev/null || true
  mv "${CHECKSUMS}.tmp" "$CHECKSUMS"
fi
echo "${SHA}  ${NAME}.zip" >> "$CHECKSUMS"

echo "Packaged ${NAME} v${VERSION} ($([[ "$INCLUDE_PUBLISHING" == 1 ]] && echo "with publishing" || echo "public"))"
echo "  path:   ${ZIP_PATH}"
echo "  size:   $(du -h "$ZIP_PATH" | cut -f1)"
echo "  sha256: ${SHA}"
