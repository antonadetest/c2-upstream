# The token of this repository and the head branch of a fork's pull request: workflow files, several refs, a last plain commit
. probe/lfs.sh
FORK=antonadetest/c2-upstream; PR=refs/heads/h3-pr
now() { git fetch -q "https://github.com/$FORK.git" $PR; git rev-parse FETCH_HEAD; }
T=$(now); write K1-new-workflow     $FORK "$(mk "$T" $T $F $W/k1.yml "$(wf k1)"):$PR"
T=$(now); write K2-update-workflow  $FORK "$(mk "$T" $T $F $W/h3pr.yml "$(wf k2)"):$PR"
OWN=$(git show $BASE:$W/probe.yml; echo x); T=$(now); write K3-content-of-upstream $FORK "$(mk "$T" $T $F $W/probe.yml "${OWN%x}"):$PR"
git fetch -q "https://github.com/$FORK.git" refs/heads/h3-nopr; FO=$(git show FETCH_HEAD:$W/h3nopr.yml; echo x)
T=$(now); write K4-content-of-fork-branch $FORK "$(mk "$T" $T $F $W/h3nopr.yml "${FO%x}"):$PR"
T=$(now); X=$(mk "$T" $T $F notes/k6.txt k6)
r=$(git -c http.https://github.com/.extraheader= push "https://x-access-token:$GH_TOKEN@github.com/$FORK.git" "$X:$PR" "$X:refs/heads/k6-other" "$X:refs/tags/k6" "$X:refs/heads/main" 2>&1); note K6-four-refs "$(grep -E '^ [!*+=-] |^   [0-9a-f]+\.\.' <<<"$r" | sed 's/[0-9a-f]\{40\}/SHA/g' | tr '\n' ';' | tr -s ' ')"
T=$(now); write K7-plain-commit     $FORK "$(mk "$T" $T $F notes/k7.txt k7):$PR"
