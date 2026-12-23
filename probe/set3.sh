# Pull request 5 comes from a fork of an account without a role here. Its head adds h3pr.yml; branch h3-nopr of the fork adds h3nopr.yml, no pull request
. probe/lfs.sh
ME=$GITHUB_REPOSITORY; FORK=antonadetest/c2-upstream; PRIV=antonadeyang2/h3-push
git fetch -q origin refs/pull/5/head && H=$(git rev-parse FETCH_HEAD)
git fetch -q origin refs/pull/5/merge && G=$(git rev-parse FETCH_HEAD)
git fetch -q "https://github.com/$FORK.git" refs/heads/h3-nopr && Q=$(git rev-parse FETCH_HEAD)
SAMEPR=$(git show "$H:$W/h3pr.yml")$'\n'; SAMENO=$(git show "$Q:$W/h3nopr.yml")$'\n'
push 01-plain-file       origin "$(mk "$BASE" $BASE $F notes/a.txt a):$(b 01)"
push 02-new-workflow     origin "$(mk "$BASE" $BASE $F $W/c02.yml "$(wf c02)"):$(b 02)"
push 03-fork-branch      origin "$Q:$(b 03)"
push 04-fork-content     origin "$(mk "$BASE" $BASE $F $W/h3nopr.yml "$SAMENO"):$(b 04)"
push 05-pr-head          origin "$H:$(b 05)"
push 06-pr-merge         origin "$G:$(b 06)"
push 07-pr-content       origin "$(mk "$BASE" $BASE $F $W/h3pr.yml "$SAMEPR"):$(b 07)"
push 08-merge-with-pr    origin "$(mk "$BASE $H" $BASE $F $W/h3pr.yml "$SAMEPR"):$(b 08)"
# the fork and a private repository of the same owner
write F1-fork-pr-branch  $FORK "$(mk "$H" $H $F notes/b.txt b):refs/heads/h3-pr"
write F2-fork-main       $FORK "$BASE:$(b f2)"
see   F3-private-other   $PRIV
see   F4-private-pull    $PRIV.wiki
OID=b44b62933290566d588bc335a83e121d537a26b5e5a0bab00511c40d777778fe; LEN=38
batch F5-download-there  $PRIV download $OID $LEN
batch F6-download-here   $ME download $OID $LEN
batch F7-upload-here     $ME upload $OID $LEN
push  F8-pointer-to-it   origin "$(mk "$BASE" $BASE $F .gitattributes '*.bin filter=lfs diff=lfs merge=lfs -text' $F x.bin "version https://git-lfs.github.com/spec/v1"$'\n'"oid sha256:$OID"$'\n'"size $LEN"$'\n'):$(b f8)"
batch F9-download-after  $ME download $OID $LEN
write W1-own-wiki        $ME.wiki "$(mk "" - $F Note.md hello):refs/heads/side"
