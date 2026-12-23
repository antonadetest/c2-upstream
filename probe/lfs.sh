# LFS calls with the job's own token. Prints status, message and which actions are offered, never the signed links.
J='application/vnd.git-lfs+json'
note() { ROWS="$ROWS$1 | $2"$'\n'; }
call() { curl -s -m 60 -w '\n%{http_code}' -u "x-access-token:$GH_TOKEN" -H "Accept: $J" -H "Content-Type: $J" "$@"; }
# batch <row> <owner/repo> <upload|download> <oid> <size>      leaves the answer in $R
batch() {
  R=$(call -d "{\"operation\":\"$3\",\"transfers\":[\"basic\"],\"ref\":{\"name\":\"refs/heads/main\"},\"objects\":[{\"oid\":\"$4\",\"size\":$5}]}" "https://github.com/$2.git/info/lfs/objects/batch")
  C=${R##*$'\n'}; R=${R%$'\n'*}
  note "$1" "$3 $2 | $C | $(jq -r '[.message, .objects[0].error.code, .objects[0].error.message, ((.objects[0].actions // {})|keys|join(","))] | map(tostring) | join(" / ")' <<<"$R" 2>&1 | cut -c1-200)"
}
# get <row> <expected text>    follows the download action of the last batch
get() {
  local u; u=$(jq -r '.objects[0].actions.download.href // empty' <<<"$R" 2>/dev/null)
  [ -n "$u" ] && note "$1" "content matches: $([ "$(curl -s -m 60 "$u")" = "$2" ] && echo yes || echo no)" || note "$1" 'no download offered'
}
# put <row> <text>             follows the upload and verify actions of the last batch
put() {
  local a; a=$(jq -c '.objects[0].actions // {}' <<<"$R" 2>/dev/null)
  if [ "$(jq -r 'has("upload")' <<<"$a" 2>/dev/null)" != true ]; then note "$1" 'no upload offered'; return; fi
  mapfile -t H < <(jq -r '.upload.header // {} | to_entries[] | "-H\n\(.key): \(.value)"' <<<"$a")
  local c1 c2=-; c1=$(curl -s -m 60 -o /dev/null -w '%{http_code}' -X PUT "${H[@]}" --data-binary "$2" "$(jq -r .upload.href <<<"$a")")
  if [ "$(jq -r 'has("verify")' <<<"$a")" = true ]; then
    mapfile -t H < <(jq -r '.verify.header // {} | to_entries[] | "-H\n\(.key): \(.value)"' <<<"$a")
    c2=$(curl -s -m 60 -o /dev/null -w '%{http_code}' -X POST -H "Accept: $J" -H "Content-Type: $J" "${H[@]}" -d "{\"oid\":\"$(sha <<<"$2")\",\"size\":${#2}}" "$(jq -r .verify.href <<<"$a")")
  fi
  note "$1" "upload $c1 verify $c2"
}
sha() { local x; x=$(cat); printf '%s' "$x" | sha256sum | cut -d' ' -f1; }
# locks <row> <owner/repo>     list, create, and remove what was created
locks() {
  local r i
  r=$(call "https://github.com/$2.git/info/lfs/locks"); note "$1-list" "$2 | ${r##*$'\n'} | $(cut -c1-140 <<<"${r%$'\n'*}" | head -1)"
  r=$(call -d "{\"path\":\"data/$N-$1.bin\",\"ref\":{\"name\":\"refs/heads/main\"}}" "https://github.com/$2.git/info/lfs/locks"); i=$(jq -r '.lock.id // empty' <<<"${r%$'\n'*}" 2>/dev/null)
  note "$1-create" "$2 | ${r##*$'\n'} | $(cut -c1-200 <<<"${r%$'\n'*}" | head -1)"
  [ -n "$i" ] && { r=$(call -d '{"force":false}' "https://github.com/$2.git/info/lfs/locks/$i/unlock"); note "$1-unlock" "${r##*$'\n'}"; }
}
# see <row> <owner/repo>       can the token list refs, and which
see() { local r; r=$(git -c http.https://github.com/.extraheader= ls-remote "https://x-access-token:$GH_TOKEN@github.com/$2.git" 2>&1); note "$1" "$2 | $(grep -c refs/ <<<"$r") refs | $(grep -iE 'remote:|fatal' <<<"$r" | sed 's#//[^/]*@#//#' | tr '\n' ' ' | cut -c1-160)"; }
# write <row> <owner/repo> <refspec>
write() { local r; r=$(git -c http.https://github.com/.extraheader= push "https://x-access-token:$GH_TOKEN@github.com/$2.git" "$3" 2>&1); note "$1" "$2 | $? | $(grep -E '^ [!*+=-] |^   [0-9a-f]+\.\.|remote: [A-Z]|fatal:' <<<"$r" | sed -e 's#//[^/]*@#//#g' -e 's/[0-9a-f]\{40\}/SHA/g' | tr '\n' ' ' | tr -s ' ' | cut -c1-230)"; }
