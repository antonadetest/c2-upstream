#!/usr/bin/env bash
# Which pushes does this job's own token get through? One line per case, git's own answer.
set -u
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
BASE=$(git rev-parse origin/main); N=${GITHUB_RUN_ID:-0}; ROWS=''

wf() { printf 'name: %s\non: workflow_dispatch\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo %s\n' "$1" "$1-$N"; }

# mk "<parents>" <base commit or -> [<mode|del> <path> <content>]...   prints the new commit
mk() {
  local parents=$1 base=$2 args='' sha p; shift 2
  export GIT_INDEX_FILE; GIT_INDEX_FILE=$(mktemp -u)
  if [ "$base" = - ]; then git read-tree --empty; else git read-tree "$base"; fi
  while [ $# -gt 0 ]; do
    case $1 in
      del) git update-index --force-remove "$2" ;;
      160000) git update-index --add --replace --cacheinfo "160000,$BASE,$2" ;;
      many) sha=$(echo small | git hash-object -w --stdin); seq -f "100644 $sha	+/%06.0f.txt" 1 "$2" | git update-index --index-info ;;
      *) sha=$(printf '%s' "$3" | git hash-object -w --stdin); git update-index --add --replace --cacheinfo "$1,$sha,$2" ;;
    esac; shift 3
  done
  for p in $parents; do args="$args -p $p"; done
  echo "test commit" | git commit-tree "$(git write-tree)" $args
  unset GIT_INDEX_FILE
}
# push <case> <git push arguments>
push() {
  local name=$1 out rc; shift
  out=$(timeout 240 git push "$@" 2>&1); rc=$?
  out=$(grep -E '^ [!*+=-] |^   [0-9a-f]+\.\.|error:|fatal:' <<<"$out" | grep -v 'failed to push some refs' | tr '\n' ';' | tr -s ' ' | sed "s/[0-9a-f]\{40\}/SHA/g" | cut -c1-230)
  ROWS="$ROWS$name | $rc | $out"$'\n'
}
b() { echo "refs/heads/t/$N/$1"; }
F=100644; W=.github/workflows

for f in "${@:-/dev/null}"; do . "$f"; done
echo "$ROWS"
{ echo '```'; echo "$ROWS"; echo '```'; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
split -d -C 3500 <(echo "$ROWS") /tmp/rows.
for f in /tmp/rows.*; do m=$(sed 's/%/%25/g' "$f"); echo "::notice title=rows::${m//$'\n'/%0A}"; done
