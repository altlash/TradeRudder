#!/usr/bin/env bash
# .claude/hooks/lib/detect-package-manager.sh
# Shared helpers for the TypeScript hook set. Source this file; don't run it.

# Echoes pnpm | yarn | bun | npm | unknown.
# The packageManager field (Corepack) wins over lockfiles because it's explicit.
# No field and no lockfile -> "unknown", never a guess.
detect_package_manager() {
  local root="${1:-$CLAUDE_PROJECT_DIR}" field=""
  if [[ -f "$root/package.json" ]]; then
    field=$(jq -r '.packageManager // empty' "$root/package.json" 2>/dev/null)
    field="${field%%@*}"
  fi
  case "$field" in pnpm|yarn|bun|npm) echo "$field"; return ;; esac
  if   [[ -f "$root/pnpm-lock.yaml" ]]; then echo pnpm
  elif [[ -f "$root/yarn.lock" ]]; then echo yarn
  elif [[ -f "$root/bun.lock" || -f "$root/bun.lockb" ]]; then echo bun
  elif [[ -f "$root/package-lock.json" ]]; then echo npm
  else echo unknown
  fi
}

# Echoes berry | classic. Only meaningful when the package manager is yarn.
yarn_flavor() {
  local root="${1:-$CLAUDE_PROJECT_DIR}" field
  field=$(jq -r '.packageManager // empty' "$root/package.json" 2>/dev/null)
  # An explicit packageManager version wins over the presence of .yarnrc.yml.
  if [[ "$field" =~ ^yarn@1\. ]]; then echo classic
  elif [[ "$field" =~ ^yarn@[0-9] || -f "$root/.yarnrc.yml" ]]; then echo berry
  else echo classic; fi
}

# Space-separated list of lockfiles present at the root.
list_lockfiles() {
  local root="${1:-$CLAUDE_PROJECT_DIR}" f out=()
  for f in pnpm-lock.yaml yarn.lock bun.lock bun.lockb package-lock.json; do
    [[ -f "$root/$f" ]] && out+=("$f")
  done
  echo "${out[*]:-}"
}

# Canonical (symlink-resolved, no trailing slash) project root. Every upward walk
# compares against this, so a CLAUDE_PROJECT_DIR given as /tmp/x/ or via a symlink
# (macOS: /tmp -> /private/tmp) can't let the walk escape into a parent directory.
project_root() { (cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null && pwd -P); }

# Absolute, symlink-resolved path of the nearest existing directory containing path $1
# (the file itself may not exist yet — e.g. a Write that creates it).
existing_dir() {
  local dir; dir="$(dirname "$1")"
  while [[ ! -d "$dir" && "$dir" != "/" && "$dir" != "." ]]; do dir="$(dirname "$dir")"; done
  (cd "$dir" 2>/dev/null && pwd -P)
}

# Canonical absolute path of an existing file (symlinks in its directory resolved), so
# it can be compared with project_root and the paths find_up / find_package_root return.
abs_path() { local d; d=$(existing_dir "$1") && echo "$d/$(basename "$1")"; }

# True if path $1 is inside the project. Hooks skip files outside it.
in_project() {
  local dir root; root=$(project_root) || return 1
  dir=$(existing_dir "$1") || return 1
  [[ "$dir" == "$root" || "$dir" == "$root"/* ]]
}

# Nearest directory at or above $1 containing a package.json, stopping at the project
# root. Fails for a path outside the project.
find_package_root() {
  local dir root; root=$(project_root) || return 1
  dir=$(existing_dir "$1") || return 1
  [[ "$dir" == "$root" || "$dir" == "$root"/* ]] || return 1
  while :; do
    [[ -f "$dir/package.json" ]] && { echo "$dir"; return 0; }
    [[ "$dir" == "$root" || "$dir" == "/" ]] && return 1
    dir="$(dirname "$dir")"
  done
}

# Nearest file named $2 at or above the directory of $1, stopping at the project root.
find_up() {
  local dir root name="$2"; root=$(project_root) || return 1
  dir=$(existing_dir "$1") || return 1
  [[ "$dir" == "$root" || "$dir" == "$root"/* ]] || return 1
  while :; do
    [[ -f "$dir/$name" ]] && { echo "$dir/$name"; return 0; }
    [[ "$dir" == "$root" || "$dir" == "/" ]] && return 1
    dir="$(dirname "$dir")"
  done
}

# Path to a locally installed CLI in node_modules/.bin, walking up from directory $1
# to the project root. Empty (and status 1) if it isn't installed.
find_bin() {
  local dir bin="$2" root; root=$(project_root) || return 1
  dir=$(cd "$1" 2>/dev/null && pwd -P) || return 1
  [[ "$dir" == "$root" || "$dir" == "$root"/* ]] || return 1
  while :; do
    [[ -x "$dir/node_modules/.bin/$bin" ]] && { echo "$dir/node_modules/.bin/$bin"; return 0; }
    [[ "$dir" == "$root" || "$dir" == "/" ]] && return 1
    dir="$(dirname "$dir")"
  done
}

# Run a locally installed CLI (tsc, jest, vitest, ...) with directory $1 as cwd.
# Prefers node_modules/.bin (via find_bin) so it never touches a global install or
# the network; falls back to the package manager for Yarn PnP (no node_modules).
pm_exec() {
  local from="$1" bin="$2" path; shift 2
  if path=$(find_bin "$from" "$bin"); then
    (cd "$from" && "$path" "$@"); return
  fi
  case "$(detect_package_manager "${CLAUDE_PROJECT_DIR:-.}")" in
    pnpm) (cd "$from" && pnpm exec "$bin" "$@") ;;
    yarn) (cd "$from" && yarn "$bin" "$@") ;;   # PnP; note: a script with the same name wins
    bun)  (cd "$from" && bun x "$bin" "$@") ;;
    *)    (cd "$from" && npx --no -- "$bin" "$@") ;;
  esac
}

# Echoes turbo | nx | pnpm | yarn-berry | yarn-classic | bun | npm | single
# — how to run a script across changed workspaces. Task runners win over the package manager.
detect_task_runner() {
  local root="${1:-$CLAUDE_PROJECT_DIR}" pm
  [[ -f "$root/turbo.json" ]] && { echo turbo; return; }
  [[ -f "$root/nx.json" ]] && { echo nx; return; }
  pm=$(detect_package_manager "$root")
  if [[ "$pm" == pnpm && -f "$root/pnpm-workspace.yaml" ]]; then echo pnpm; return; fi
  if jq -e '.workspaces' "$root/package.json" >/dev/null 2>&1; then
    case "$pm" in
      yarn) echo "yarn-$(yarn_flavor "$root")" ;;
      bun)  echo bun ;;
      *)    echo npm ;;
    esac
    return
  fi
  echo single
}

# Workspace directories (relative to root), one per line. Empty for a single-package repo.
list_workspaces() {
  local root="${1:-$CLAUDE_PROJECT_DIR}" globs g d
  if [[ -f "$root/pnpm-workspace.yaml" ]]; then
    # Only the list under the top-level "packages:" key (pnpm 10 keeps other lists in
    # this file, e.g. onlyBuiltDependencies), with quotes and trailing # comments removed.
    globs=$(awk '
      /^[^[:space:]#]/ { inpk = ($0 ~ /^packages:/); next }
      inpk && /^[[:space:]]*-/ {
        l = $0; sub(/[[:space:]]#.*$/, "", l); sub(/^[[:space:]]*-[[:space:]]*/, "", l)
        gsub(/["\047]/, "", l); sub(/[[:space:]]+$/, "", l); if (l != "") print l
      }' "$root/pnpm-workspace.yaml")
  else
    globs=$(jq -r '(.workspaces | if type=="object" then .packages else . end) // [] | .[]' "$root/package.json" 2>/dev/null)
  fi
  (
    cd "$root" || exit 0
    shopt -s nullglob; shopt -s globstar 2>/dev/null   # globstar needs bash 4+; macOS ships 3.2
    while IFS= read -r g; do
      [[ -z "$g" || "$g" == !* ]] && continue
      for d in $g; do [[ -f "$d/package.json" && "$d" != *node_modules* ]] && echo "${d%/}"; done
    done <<< "$globs"
  ) | sort -u
}

# Short label for what a package is, from its dependencies.
classify_package() {
  local pkg_json="$1" deps
  deps=$(jq -r '[(.dependencies // {}), (.devDependencies // {})] | add | keys[]' "$pkg_json" 2>/dev/null)
  if grep -qx 'react-native' <<< "$deps"; then
    grep -qx 'expo' <<< "$deps" && echo "React Native, Expo" || echo "React Native, bare"
  elif grep -qxE '@apollo/server|graphql-yoga|mercurius|@nestjs/graphql|graphql-http' <<< "$deps"; then
    echo "Node GraphQL API"
  elif grep -qxE 'express|fastify|koa|hono|@nestjs/core' <<< "$deps"; then
    echo "Node API"
  else
    echo "package"
  fi
}
