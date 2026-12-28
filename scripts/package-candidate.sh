#!/usr/bin/env bash
set -euo pipefail

out=${1:?output directory required}
[[ $GITHUB_REPOSITORY == CristianNichifor/administrative-reform-simulator && $GITHUB_REF == refs/heads/dev ]]
[[ $GITHUB_SHA =~ ^[0-9a-f]{40}$ && $GITHUB_SHA == "$(git rev-parse HEAD)" ]]
[[ $GITHUB_RUN_ID =~ ^[1-9][0-9]*$ && $GITHUB_RUN_ATTEMPT =~ ^[1-9][0-9]*$ ]]

# Only the explicit redirect pages belong in the static site.
root=redirect
pages=(index.html 404.html)
[[ ! -L $root ]]
for page in "${pages[@]}"; do
  [[ -f $root/$page && -s $root/$page && ! -L $root/$page ]]
  git show "HEAD:$root/$page" | cmp - "$root/$page"
done

mkdir -- "$out"
tar --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=0644 \
  -czf "$out/candidate.tar.gz" -C "$root" "${pages[@]}"
for page in "${pages[@]}"; do
  tar -xOzf "$out/candidate.tar.gz" "$page" | cmp - "$root/$page"
done
digest=$(sha256sum < "$out/candidate.tar.gz")
jq -n --arg hash "${digest%% *}" '{
  schema: 1, repository: env.GITHUB_REPOSITORY, source_ref: env.GITHUB_REF,
  commit: env.GITHUB_SHA, artifact_sha256: $hash, gate: "validation",
  run_id: env.GITHUB_RUN_ID, run_attempt: env.GITHUB_RUN_ATTEMPT
}' > "$out/candidate.json"
