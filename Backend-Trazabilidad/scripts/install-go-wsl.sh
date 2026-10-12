#!/usr/bin/env bash
set -euo pipefail
# Verified official Go distribution. Installs only into the user's tool directory.
task_version=go1.27.1
task_file=go1.27.1.linux-amd64.tar.gz
task_hash=63d339f0da5ab53635a56f2490a7984dfe12dfcff22ad749f63edaf590168445
task_dir="$HOME/.local/share/ascencio-tools/$task_version"
if [[ -x "$task_dir/go/bin/go" ]]; then
  "$task_dir/go/bin/go" version
  exit 0
fi
if [[ -e "$task_dir/go" ]]; then
  echo 'Existe una instalación incompleta. No se sobrescribe.' >&2
  exit 1
fi
mkdir -p "$task_dir"
curl --fail --location --retry 2 --max-time 180 "https://go.dev/dl/$task_file" --output "$task_dir/$task_file"
printf '%s  %s\n' "$task_hash" "$task_dir/$task_file" | sha256sum --check -
tar -C "$task_dir" -xzf "$task_dir/$task_file"
"$task_dir/go/bin/go" version
