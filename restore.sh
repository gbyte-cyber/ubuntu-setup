#!/usr/bin/env bash
# restore.sh — Linux equivalent of restore.ps1.
# Restores pair-coder onto a fresh Ubuntu machine from the bundle in this folder.
# Idempotent. Safe to re-run. Pass FORCE=1 to overwrite existing files.

set -euo pipefail

BUNDLE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_URL="https://github.com/gbyte-cyber/pair-coder.git"
BRANCH="feature/docs-polish"
OLD_SLUG="c--Users-Lenovo-Documents-jgonzalez-pair-coder"

DEFAULT_TARGET="${HOME}/projects/pair-coder"
TARGET_PATH="${1:-${DEFAULT_TARGET}}"
FORCE="${FORCE:-0}"

c_step=$'\e[1;36m'; c_ok=$'\e[1;32m'; c_warn=$'\e[1;33m'; c_err=$'\e[1;31m'; c_off=$'\e[0m'
step() { printf '%s==>%s %s\n' "$c_step" "$c_off" "$1"; }
ok()   { printf '    %sOK%s  %s\n' "$c_ok"   "$c_off" "$1"; }
warn() { printf '    %s!!%s  %s\n' "$c_warn" "$c_off" "$1"; }
fail() { printf '    %sXX%s  %s\n' "$c_err"  "$c_off" "$1"; exit 1; }

# -------------------------------------------------------------- 1. Prereqs
step "Checking prerequisites"
for cmd in git python3 unzip; do
  command -v "$cmd" >/dev/null || fail "Missing required command: $cmd"
done
ok "git: $(git --version | head -1)"
ok "python3: $(python3 --version)"

command -v claude >/dev/null || warn "claude CLI not on PATH. State will restore, but install Claude Code separately."
command -v uv     >/dev/null || warn "uv not on PATH. Falling back to python3 -m venv + pip."

for zip in project-state.zip claude-state.zip; do
  [[ -f "${BUNDLE_DIR}/${zip}" ]] || fail "Bundle missing: ${zip} (in ${BUNDLE_DIR})"
done
ok "Bundles present in ${BUNDLE_DIR}"

# -------------------------------------------------------------- 2. Clone
step "Cloning repo to ${TARGET_PATH}"
if [[ -d "${TARGET_PATH}/.git" ]]; then
  ok "Repo already exists; fetching"
  git -C "${TARGET_PATH}" fetch --all --prune
else
  mkdir -p "$(dirname "${TARGET_PATH}")"
  git clone "${REPO_URL}" "${TARGET_PATH}"
fi
git -C "${TARGET_PATH}" checkout "${BRANCH}"
ok "On ${BRANCH} at $(git -C "${TARGET_PATH}" rev-parse --short HEAD)"

# -------------------------------------------------------------- 3. Project state
step "Extracting project-state.zip over project root"
if [[ "${FORCE}" == "1" ]]; then
  unzip -o -q "${BUNDLE_DIR}/project-state.zip" -d "${TARGET_PATH}"
else
  unzip -n -q "${BUNDLE_DIR}/project-state.zip" -d "${TARGET_PATH}"
fi
ok "Restored .env, .claude/settings.local.json, docs/, logs/, state/, workspace/"

# -------------------------------------------------------------- 4. Claude state
CLAUDE_HOME="${HOME}/.claude"
step "Extracting claude-state.zip into ${CLAUDE_HOME}"
mkdir -p "${CLAUDE_HOME}"
if [[ "${FORCE}" == "1" ]]; then
  unzip -o -q "${BUNDLE_DIR}/claude-state.zip" -d "${CLAUDE_HOME}"
else
  unzip -n -q "${BUNDLE_DIR}/claude-state.zip" -d "${CLAUDE_HOME}"
fi
ok "${CLAUDE_HOME} populated"

# -------------------------------------------------------------- 5. Rename slug
step "Renaming Claude project-state directory for the new path"
# Linux slug convention: absolute path with each '/' replaced by '-'.
# /home/jgonzalez/projects/pair-coder -> -home-jgonzalez-projects-pair-coder
ABS_TARGET="$(cd "${TARGET_PATH}" && pwd)"
NEW_SLUG="${ABS_TARGET//\//-}"

PROJECTS_DIR="${CLAUDE_HOME}/projects"
OLD_DIR="${PROJECTS_DIR}/${OLD_SLUG}"
NEW_DIR="${PROJECTS_DIR}/${NEW_SLUG}"

if [[ "${OLD_SLUG}" == "${NEW_SLUG}" ]]; then
  ok "Slug unchanged: ${NEW_SLUG}"
elif [[ ! -d "${OLD_DIR}" ]]; then
  warn "Old slug dir not found at ${OLD_DIR} (already renamed?). Skipping."
elif [[ -d "${NEW_DIR}" ]]; then
  warn "Target slug dir exists at ${NEW_DIR}. Merging from old (existing items in new are kept)."
  shopt -s dotglob nullglob
  for item in "${OLD_DIR}"/*; do
    name="$(basename "${item}")"
    [[ -e "${NEW_DIR}/${name}" ]] || mv "${item}" "${NEW_DIR}/${name}"
  done
  shopt -u dotglob nullglob
  rmdir "${OLD_DIR}" 2>/dev/null || true
  ok "Merged into ${NEW_SLUG}"
else
  mv "${OLD_DIR}" "${NEW_DIR}"
  ok "Renamed -> ${NEW_SLUG}"
fi

# -------------------------------------------------------------- 6. Starter settings.json
SETTINGS_STARTER="${BUNDLE_DIR}/.claude-settings-starter.json"
SETTINGS_LIVE="${CLAUDE_HOME}/settings.json"
if [[ -f "${SETTINGS_STARTER}" && ! -f "${SETTINGS_LIVE}" ]]; then
  step "Installing starter ~/.claude/settings.json (least-privilege allowlist)"
  cp "${SETTINGS_STARTER}" "${SETTINGS_LIVE}"
  ok "Wrote ${SETTINGS_LIVE} — review and tune to taste"
elif [[ -f "${SETTINGS_LIVE}" ]]; then
  step "Existing ~/.claude/settings.json found"
  warn "Not overwriting. Diff against .claude-settings-starter.json if you want to adopt its allowlist."
fi

# -------------------------------------------------------------- 7. Venv + deps
step "Creating venv and installing requirements"
cd "${TARGET_PATH}"
if command -v uv >/dev/null; then
  [[ -d .venv ]] || uv venv .venv
  uv pip install --python .venv/bin/python -r requirements.txt
else
  [[ -d .venv ]] || python3 -m venv .venv
  .venv/bin/python -m pip install --upgrade pip --quiet
  .venv/bin/python -m pip install -r requirements.txt --quiet
fi
ok "Dependencies installed"

# -------------------------------------------------------------- 8. Smoke test
step "Running pytest smoke test"
if .venv/bin/python -m pytest -q; then
  ok "pytest passed"
else
  warn "pytest exited non-zero. Inspect output above."
fi

# -------------------------------------------------------------- 9. Done
cat <<EOF

${c_ok}=================================================================
 Restore complete.${c_off}
   Project:     ${TARGET_PATH}
   Claude slug: ${NEW_SLUG}

 Next steps:
   1. cd ${TARGET_PATH}
   2. code .        # open in VS Code
   3. claude        # first run will likely require re-auth — credentials
                    #   are machine-bound. Memory, transcripts, settings,
                    #   plans all carry over.
   4. Verify memory recall: ask Claude "what do you remember about
      this project?" — it should cite the items in MEMORY.md.
   5. Once verified, delete this bundle (contains secrets):
        rm -rf "${BUNDLE_DIR}"
=================================================================
EOF
