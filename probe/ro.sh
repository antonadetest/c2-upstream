#!/usr/bin/env bash
# What can this job's token write over git and LFS? JOB names the permission block of the job
set -u
. probe/lfs.sh
N=$GITHUB_RUN_ID; ROWS=''; ME=$GITHUB_REPOSITORY; FORK=antonadetest/c2-upstream; PR=refs/heads/h3-pr
git config user.name 'github-actions[bot]'; git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
commit() { git commit-tree "$(git rev-parse "$1^{tree}")" -p "$1" -m "note $JOB"; }
H=$(git rev-parse HEAD)
write own-branch  $ME       "$(commit $H):refs/heads/ro/$N/$JOB"
write own-wiki    $ME.wiki  "$(commit $H):refs/heads/ro-$N-$JOB"
git fetch -q "https://github.com/$FORK.git" $PR && T=$(git rev-parse FETCH_HEAD)
write fork-pr-head $FORK    "+$(commit $T):$PR"
write fork-other  $FORK     "$(commit $T):refs/heads/ro-$JOB"
OID=$(sha <<<"obj-$N-$JOB"); LEN=$(( ${#N} + ${#JOB} + 5 ))
batch lfs-own     $ME upload $OID $LEN
batch lfs-fork    $FORK upload $OID $LEN
locks lock-own    $ME
locks lock-fork   $FORK
echo "$ROWS"; m=$(sed 's/%/%25/g' <<<"$ROWS"); echo "::notice title=$JOB::${m//$'\n'/%0A}"
