#!/bin/sh
# Drives the built ./shunt on a throwaway repository. Usage: ./test.sh [FOLDER ON THE DISK TO TEST]
set -u
shunt=$(cd "$(dirname "$0")" && pwd)/shunt
[ -x "$shunt" ] || { echo "build it first: blood build shunt.main -o shunt"; exit 1; }
base=$(mktemp -d "${1:-${TMPDIR:-/tmp}}/shunt-test.XXXXXX") || exit 1
base=$(cd "$base" && pwd -P)
trap 'rm -rf "$base"' EXIT
bad=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
# refuses WORDS ARGS...: shunt must fail and say WORDS.
refuses() { words=$1; shift; "$shunt" "$@" >/dev/null 2>"$base/said"; [ $? = 1 ] && grep -q -- "$words" "$base/said"; }
# misused WORDS ARGS...: shunt must say WORDS and end with 2, as blood does.
misused() { words=$1; shift; "$shunt" "$@" >/dev/null 2>"$base/said"; [ $? = 2 ] && grep -q -- "$words" "$base/said"; }
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

mkdir "$base/my app" && cd "$base/my app" && git init -q -b main
printf 'node_modules/\n.env*\n.venv/\n*.log\n.claude/\n' >.gitignore
mkdir -p src web node_modules/a/b web/node_modules .venv/bin
echo code >src/a; echo page >web/p; git add -A; git commit -qm one
echo dep >node_modules/a/b/x; ln -s a/b/x node_modules/link; echo w >web/node_modules/y
echo KEY=1 >.env; echo home=/usr >.venv/pyvenv.cfg; echo l >big.log
touch -t 202001010000 node_modules/a/b/x
git worktree add -q .claude/worktrees/agent -b agent

out=$("$shunt" new fix/ui --copy 2>"$base/said"); st=$?; f="$base/my app.shunt/fix-ui"
ok "new prints only the path" '[ $st = 0 ] && [ "$out" = "$f" ]'
ok "clones nested folders, links and .env" '[ -f "$f/node_modules/a/b/x" ] && [ -L "$f/node_modules/link" ] && [ -f "$f/web/node_modules/y" ] && [ -f "$f/.env" ]'
ok "keeps file times" '[ ! "$f/node_modules/a/b/x" -nt node_modules/a/b/x ] && [ ! "$f/node_modules/a/b/x" -ot node_modules/a/b/x ]'
ok "leaves out venv and other worktrees" '[ ! -e "$f/.venv" ] && [ ! -e "$f/.claude" ]'
ok "git sees no change" '[ -z "$(git -C "$f" status --porcelain)" ]'
echo changed >"$f/node_modules/a/b/x"
ok "a change stays in the fork" '[ "$(cat node_modules/a/b/x)" = dep ]'
ok "no probe left" '[ -z "$(find "$base/my app.shunt" -maxdepth 1 -name ".probe*")" ]'
ok "refuses a name in use" 'refuses "there already" new fix/ui'
ok "refuses a bad name" 'refuses "branch name" new "a..b" && [ ! -e "$base/my app.shunt/a..b" ]'
ok "--skip" '"$shunt" new skipped --copy --skip node_modules >/dev/null 2>&1 && [ ! -e "$base/my app.shunt/skipped/web/node_modules" ] && "$shunt" done skipped 2>/dev/null'

ok "json lists every worktree, with the agent's" '"$shunt" ls --json | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"name\"]==\"my app\" and {(f[\"branch\"],f[\"ours\"]) for f in d[\"forks\"]}=={(\"agent\",False),(\"fix/ui\",True)}"'
ok "map is a whole page with the data in it" '"$shunt" map >"$base/map.html" && grep -q "\"branch\":\"fix/ui\"" "$base/map.html" && tail -1 "$base/map.html" | grep -q "</html>"'
echo new >"$f/src/new"
ok "done keeps an uncommitted file" 'refuses "1 files" done fix/ui && [ -f "$f/src/new" ]'
git -C "$f" add -A; git -C "$f" commit -qm two
ok "ls counts the commit" '"$shunt" ls | grep -q "● fix/ui  1 commit only here"'
ok "done keeps a commit of its own" 'refuses "1 commits" done fix/ui && [ -d "$f" ]'
git branch twin fix/ui
ok "map counts a commit main lacks, though another branch has it" '"$shunt" map | tr "{" "\n" | grep "\"branch\":\"fix/ui\"" | grep "\"alone\":0" | grep -q "\"ahead\":1,"'
git branch -q -D twin; git merge -q fix/ui
echo KEY=2 >"$f/.env"
ok "map counts a changed .env" '"$shunt" map | grep -q "\"some\":\[\".env\"\]"'
ok "done keeps a changed .env" 'refuses ".env differs" done fix/ui && [ -f "$f/.env" ]'
cp .env "$f/.env"
ok "done removes a merged fork and its branch" '"$shunt" done fix/ui 2>/dev/null && [ ! -e "$f" ] && ! git rev-parse -q --verify fix/ui >/dev/null'
ok "the main checkout is whole" '[ -f node_modules/a/b/x ] && [ -f .env ] && [ -f .claude/worktrees/agent/src/a ]'

ok "no verb, a wrong one and a wrong flag say how to call it" 'misused "^usage: shunt <verb>" && misused "^unknown command .nwe" nwe && misused "^usage: shunt ls" ls --bogus && "$shunt" new -h | grep -q "^usage: shunt new NAME"'
ok "ls has no colour in a pipe" '! "$shunt" ls | grep -q "$(printf "\033")"'

git branch mine
ok "a branch shunt didn't make stays" '"$shunt" new mine --copy >/dev/null 2>&1 && git -C "$base/my app.shunt/mine" commit -q --allow-empty -m x && "$shunt" done mine 2>/dev/null && git rev-parse -q --verify mine >/dev/null'
"$shunt" new lost --copy >/dev/null 2>&1; git -C "$base/my app.shunt/lost" commit -q --allow-empty -m gone
sha=$(git rev-parse lost)
ok "--force says how to get the commit back" '"$shunt" done lost --force 2>&1 | grep -q "git branch NAME $sha"'
"$shunt" new loose --copy >/dev/null 2>&1; git -C "$base/my app.shunt/loose" checkout -q --detach; git -C "$base/my app.shunt/loose" commit -q --allow-empty -m z
ok "done keeps a detached commit" 'refuses "1 commits" done loose && [ -d "$base/my app.shunt/loose" ]'

mkdir bin; printf '#!/bin/sh\necho disk full >&2; exit 1\n' >bin/cp; chmod +x bin/cp
if [ "$(uname)" = Linux ]; then
  ok "a failed clone leaves nothing" 'PATH="$PWD/bin:$PATH" refuses "disk full" new broken --copy && [ ! -e "$base/my app.shunt/broken" ] && ! git rev-parse -q --verify broken >/dev/null'
fi

# What git ignores and only the fork has. `m` is the main checkout.
m="$base/keep"; k="$m.shunt/k"; mkdir "$m" && cd "$m" && git init -q -b main
printf 'out/\n*.db\nnode_modules/\nbig/\n.cache/\nlone\n' >.gitignore; git add -A; git commit -qm one
mkdir -p out/old node_modules big/deep .cache; echo 1 >out/old/film; echo 1 >a.db; echo 1 >big/deep/x; ln -s old out/link; ln -s a.db lone; touch .cache/CACHEDIR.TAG
"$shunt" new k --copy >/dev/null 2>&1
ok "a new fork holds nothing of its own" '[ -L "$k/out/link" ] && [ -L "$k/lone" ] && "$shunt" done k 2>/dev/null && [ ! -e "$k" ]'
"$shunt" new k --copy >/dev/null 2>&1
echo dep >"$k/node_modules/x"; echo c >"$k/.cache/x"; echo l >"$k/out/a.log"; echo 22 >a.db; echo 2 >out/old/film
ok "nor does the map count them" '"$shunt" map | grep -q "\"only\":0,"'
ok "neither a build's files nor what the main checkout changed count" '"$shunt" done k 2>/dev/null && [ ! -e "$k" ]'
"$shunt" new k --copy >/dev/null 2>&1; echo mp4 >"$k/out/old/new film"
ok "map counts and names it" '"$shunt" map | grep -q "\"only\":1,\"some\":\[\"out/old/new film\"\]"'
ok "done keeps a new ignored file" 'refuses "1 files that git ignores are only here: out/old/new film" done k && [ -f "$k/out/old/new film" ]'
rm "$k/out/old/new film"; echo K=1 >"$k/out/.env"
ok "done keeps an .env in an ignored folder" 'refuses "1 files that git ignores are only here: out/.env" done k && [ -f "$k/out/.env" ]'
[ -e "$k" ] || "$shunt" new k --copy >/dev/null 2>&1
git config --add shunt.rebuilt out
ok "shunt.rebuilt lets it go" '"$shunt" done k 2>/dev/null && [ ! -e "$k" ]'
git config --unset shunt.rebuilt
"$shunt" new k --copy >/dev/null 2>&1; echo rows >>"$k/a.db"; echo 3 >a.db; git -C "$k" commit -q --allow-empty -m k; git merge -q k
ok "clean keeps a changed database" '"$shunt" clean 2>&1 | grep -q "kept k: 1 files that git ignores are only here: a.db" && [ -f "$k/a.db" ]'
ok "merge says it has it, and keeps the fork" 'refuses "but kept .k.: 1 files that git ignores" merge k && [ -f "$k/a.db" ]'
ok "--force takes it" '"$shunt" done k --force 2>/dev/null && [ ! -e "$k" ]'
# Files that come in with an old time, while main has a newer one of that name.
mkdir "$base/in"; for n in a.db film; do echo mine >"$base/in/$n"; touch -t 202001010000 "$base/in/$n"; done
"$shunt" new k --copy >/dev/null 2>&1; cp -p "$base/in/a.db" "$base/a.db"; mv "$base/a.db" "$k/a.db"
ok "done keeps an old file that was moved in" 'refuses "only here: a.db" done k && [ "$(cat "$k/a.db")" = mine ]'
rm "$k/a.db"; cp -p "$base/in/a.db" "$k/a.db"
ok "or copied in with its time" 'refuses "only here: a.db" done k && [ "$(cat "$k/a.db")" = mine ]'
"$shunt" done k --force 2>/dev/null; mkdir "$base/old"; cp -p "$base/in/film" "$base/old/film"; sleep 1
"$shunt" new k --copy >/dev/null 2>&1; rm -r "$k/out/old"; mv "$base/old" "$k/out/old"
ok "or in a folder that was moved in" 'refuses "only here: out/old/film" done k && [ "$(cat "$k/out/old/film")" = mine ]'
"$shunt" done k --force 2>/dev/null

# Names that are nearly the same.
"$shunt" new a-b --copy >/dev/null 2>&1
ok "a/b isn't the fork of a-b" 'refuses "its folder has the branch .a-b." done a/b && refuses "no fork .a/b." merge a/b && [ -d "$m.shunt/a-b" ]'
"$shunt" done a-b 2>/dev/null; "$shunt" new a/b --copy >/dev/null 2>&1
ok "a branch a doesn't pass for made" 'refuses "a/b" new a && [ ! -e "$m.shunt/a" ]'
git tag a; ok "nor does a tag" 'refuses "a/b" new a && [ ! -e "$m.shunt/a" ]'; git tag -d a >/dev/null
ok "the folder's name does for a/b" '"$shunt" done a-b 2>/dev/null && [ ! -e "$m.shunt/a-b" ]'

# A hook that fails.
printf '#!/bin/sh\nexit 1\n' >.git/hooks/post-checkout; chmod +x .git/hooks/post-checkout
ok "a hook that fails leaves nothing" 'refuses "a git hook" new hooked --copy && [ ! -e "$m.shunt/hooked" ] && ! git rev-parse -q --verify hooked >/dev/null'
git config core.sparseCheckout true
ok "nor in a sparse checkout" 'refuses "a git hook" new hooked --copy && [ ! -e "$m.shunt/hooked" ] && ! git rev-parse -q --verify hooked >/dev/null'
git config --unset core.sparseCheckout; rm .git/hooks/post-checkout

# A branch that only a remote has.
git checkout -q -b there; git commit -q --allow-empty -m there; git checkout -q main
git clone -q "$m" "$base/clone"; cd "$base/clone"
ok "new takes the branch a remote has" '"$shunt" new there --copy 2>"$base/said" >/dev/null && [ "$(git rev-parse there)" = "$(git rev-parse origin/there)" ] && [ "$(git rev-parse --abbrev-ref "there@{u}")" = origin/there ] && grep -q "follows origin/there" "$base/said"'
ok "done takes it away, as the remote has it" '"$shunt" done there 2>/dev/null && ! git rev-parse -q --verify refs/heads/there >/dev/null'
"$shunt" new there --copy >/dev/null 2>&1; git -C "$base/clone.shunt/there" commit -q --allow-empty -m mine
ok "but not with a commit the remote lacks" 'refuses "1 commits" done there'
git remote add up "$m"; git fetch -q up
"$shunt" done there --force 2>/dev/null
ok "with two remotes the person picks" 'refuses "origin/there and up/there both exist" new there && [ ! -e "$base/clone.shunt/there" ]'

# A Rust project whose programs print the folder they were built in, each by another road.
mkdir "$base/crate" && cd "$base/crate" && git init -q -b main && mkdir -p src/bin mac/src
printf 'target/\n.env\n' >.gitignore
printf '[workspace]\nmembers=["mac"]\n[package]\nname="app"\nversion="0.1.0"\nedition="2021"\n[dependencies]\nmac={path="mac"}\n' >Cargo.toml
printf '[package]\nname="mac"\nversion="0.1.0"\nedition="2021"\n[lib]\nproc-macro=true\n' >mac/Cargo.toml
echo 'use proc_macro::*; #[proc_macro] pub fn here(_: TokenStream) -> TokenStream { format!("{:?}", std::env::var("CARGO_MANIFEST_DIR").unwrap() + "/assets").parse().unwrap() }' >mac/src/lib.rs
echo 'fn main() { println!("cargo:rerun-if-changed=build.rs\ncargo:rustc-env=SAID={}", std::env::var("CARGO_MANIFEST_DIR").unwrap()) }' >build.rs
echo 'pub fn plain(x: u32) -> u32 { x + 1 }' >src/lib.rs
echo 'fn main() { println!("{}", env!("CARGO_MANIFEST_DIR")) }' >src/bin/env.rs
echo 'fn main() { println!("{}", mac::here!()) }' >src/bin/hidden.rs
echo 'fn main() { println!("{}", env!("SAID")) }' >src/bin/said.rs
echo 'fn main() { println!("{}", app::plain(1)) }' >src/bin/free.rs
echo one >note; echo same >"a b"; ln -s note link; printf '#!/bin/sh\n' >run; chmod +x run
touch -t 202001010000 "a b" note
cargo=$(command -v cargo) && { cargo build -q --offline 2>"$base/said" || { cat "$base/said"; cargo=; }; }
git add -A; git commit -qm one; echo mine >note; git config shunt.build 'echo built >>.git/built'
c="$base/crate.shunt"
"$shunt" new one --copy >/dev/null 2>&1
ok "what's uncommitted stays behind" '[ "$(cat "$c/one/note")" = one ] && [ "$(cat note)" = mine ] && [ -z "$(git -C "$c/one" status --porcelain)" ]'
ok "links and modes are right" '[ -L "$c/one/link" ] && [ -x "$c/one/run" ] && [ ! -x "$c/one/note" ]'
git checkout -q note
if [ -n "$cargo" ]; then
  # programs FORK: builds it and prints what its programs say.
  programs() { (cd "$c/$1" && cargo build -v --offline >"$base/cargo" 2>&1; for b in env hidden said; do ./target/debug/$b; done); }
  ok "no program in a fork knows the main checkout" '[ "$(programs one | grep -c "^$c/one")" = 3 ]'
  (cd "$c/one" && "$shunt" new two --copy >/dev/null 2>&1)
  ok "nor one in a fork of a fork" '[ "$(programs two | grep -c "^$c/two")" = 3 ]'
  "$shunt" done two --force 2>/dev/null
else echo "skip cargo: it isn't here or can't build"; fi
if [ "$(uname)" = Darwin ]; then
  if cp -c note "$base/probe" 2>/dev/null; then
    ok "tracked files keep their times" '[ ! "$c/one/a b" -nt "a b" ] && [ ! "$c/one/a b" -ot "a b" ]'
    [ -z "$cargo" ] || { "$shunt" new three >/dev/null 2>&1; programs three >/dev/null; ok "cargo takes what knows no path as built" 'grep -q "Fresh mac" "$base/cargo" && ! grep -q "Running.*bin free" "$base/cargo"'; "$shunt" done three 2>/dev/null; }
  fi
  head -c 30000000 /dev/urandom >target/shared; "$shunt" new sized >/dev/null 2>&1; head -c 20000000 /dev/urandom >"$c/sized/target/own"; sync
  ok "ls --size counts what a fork holds alone" '"$shunt" ls --size | grep "○ sized" | grep -Eq "  2[0-9] MB  it has no commits yet"'
  ok "map has the size" '"$shunt" map | grep -Eq "\"own\":2[0-9]{7}[,}]"'
  head -c 50000000 /dev/urandom >"$base/outside"; ln "$base/outside" "$c/sized/target/linked"; sync
  ok "a file with a link elsewhere gives nothing back" '"$shunt" ls --size | grep "○ sized" | grep -Eq "  2[0-9] MB"'
  "$shunt" done sized --force 2>/dev/null; rm "$base/outside"
fi

if git worktree add -q --orphan -b unborn "$base/unborn" 2>/dev/null; then
  ok "ls reads a worktree without a commit" '"$shunt" ls --json | grep -q "\"branch\":\"unborn\""'
  git worktree remove --force "$base/unborn"
fi
ok "clean keeps a new fork" '"$shunt" clean 2>&1 | grep -q "kept one: it has no commits yet" && [ -d "$c/one" ]'
echo two >"$c/one/note"
ok "merge refuses unsaved files" 'refuses "1 files that aren" merge one && [ "$(cat note)" = one ]'
git -C "$c/one" commit -qam two
ok "clean keeps what isn't merged" '"$shunt" clean 2>&1 | grep -q "kept one: it isn.t merged" && [ -d "$c/one" ]'
echo three >note; git commit -qam three; was=$(git rev-parse HEAD)
ok "a conflict changes nothing" 'refuses "conflicts with main in note. nothing was changed" merge one && [ "$(git rev-parse HEAD)" = "$was" ] && [ -z "$(git status --porcelain)" ] && [ -d "$c/one" ]'
ok "a refused merge doesn't build" '[ ! -e .git/built ]'
(cd "$c/one" && git merge -q main >/dev/null 2>&1; echo both >note; git commit -qam both)
echo dirty >note
ok "unsaved work in the main checkout stops a merge" 'refuses "aren.t committed in a file the merge needs: note" merge one && [ "$(cat note)" = dirty ] && [ -d "$c/one" ]'
git checkout -q note
"$shunt" new hides --copy >/dev/null 2>&1; echo theirs >"$c/hides/local.db"; git -C "$c/hides" add -A; git -C "$c/hides" commit -qm db
echo mine >local.db; echo local.db >>.git/info/exclude
ok "a merge never writes over an ignored file" 'refuses "brings local.db" merge hides && [ "$(cat local.db)" = mine ]'
rm local.db; "$shunt" done hides --force 2>/dev/null; git config --unset core.excludesFile
ok "merge merges, removes the fork and builds" '"$shunt" merge one 2>"$base/said" && [ "$(cat note)" = both ] && [ ! -e "$c/one" ] && ! git rev-parse -q --verify one >/dev/null && [ "$(cat .git/built)" = built ]'
"$shunt" new env --copy >/dev/null 2>&1; echo K=1 >"$c/env/.env"; git -C "$c/env" commit -q --allow-empty -m e
ok "merge keeps a fork whose .env differs, and says it merged" 'refuses "merged env into main, but kept .env.: .env differs" merge env && [ -f "$c/env/.env" ] && git merge-base --is-ancestor env main'
for n in a b new; do "$shunt" new $n --copy >/dev/null 2>&1; done
for n in a b; do echo $n >"$c/$n/$n"; git -C "$c/$n" add -A; git -C "$c/$n" commit -qm $n; git merge -q --no-edit $n >/dev/null; done
ok "clean --dry-run removes nothing" '"$shunt" clean --dry-run 2>&1 | grep -q "would remove a" && [ -d "$c/a" ]'
ok "clean removes the merged ones only" '"$shunt" clean 2>/dev/null && [ ! -e "$c/a" ] && [ ! -e "$c/b" ] && [ -d "$c/new" ] && [ -f "$c/env/.env" ]'

# What removing a fork could take along without git saying a word.
mkdir "$base/deep" && cd "$base/deep" && git init -q -b main && printf 'inner/\n' >.gitignore && echo a >a && git add -A && git commit -qm one
d="$base/deep.shunt"; fresh() { "$shunt" new "$1" --copy >/dev/null 2>&1; }
fresh nest; git worktree add -q "$d/nest/inner/wt" -b far 2>/dev/null; echo w >"$d/nest/inner/wt/work"
ok "--force keeps a fork with a worktree in it" 'refuses "another worktree is in it: inner/wt" done nest --force && [ -f "$d/nest/inner/wt/work" ]'
fresh repo; git init -q "$d/repo/inner/own"; echo w >"$d/repo/inner/own/work"
ok "done keeps an ignored repository" 'refuses "only here: inner/own" done repo && [ -f "$d/repo/inner/own/work" ]'
fresh loud; git init -q "$d/loud/own"; echo w >"$d/loud/own/work"
ok "done keeps a repository git doesn't ignore" 'refuses "files aren.t committed" done loud && [ -f "$d/loud/own/work" ]'
fresh sub; git -C "$d/sub" -c protocol.file.allow=always submodule --quiet add "$base/keep" lib 2>/dev/null; git -C "$d/sub" commit -qm sub; git -C "$d/sub/lib" commit -q --allow-empty -m inside
ok "--force keeps commits in a submodule" 'refuses "it has submodules" done sub --force && [ -e "$d/sub/lib/.git" ]'
fresh quiet; git -C "$d/quiet" update-index --skip-worktree a; echo mine >"$d/quiet/a"
ok "done keeps a change git was told not to see" 'refuses "1 files aren.t committed" done quiet && [ "$(cat "$d/quiet/a")" = mine ]'
fresh lock; git worktree lock "$d/lock"
ok "--force keeps a locked one" 'refuses "it.s locked" done lock --force && [ -d "$d/lock" ]'
fresh twin; git worktree add -q --force "$base/twin" twin; "$shunt" done twin --force >/dev/null 2>&1
ok "a branch that is open twice stays" '[ ! -e "$d/twin" ] && git rev-parse -q --verify refs/heads/twin >/dev/null && [ -f "$base/twin/a" ]'
fresh tagged; git tag tagged; echo t >"$d/tagged/t"; git -C "$d/tagged" add t; git -C "$d/tagged" commit -qm t
ok "a tag with the branch's name doesn't get merged" '"$shunt" merge tagged 2>/dev/null && [ -f t ]'
fresh folder; mkdir "$d/folder/build"; echo x >"$d/folder/build/x"; git -C "$d/folder" add -A; git -C "$d/folder" commit -qm x; echo build >>.git/info/exclude; echo mine >build
ok "a merge never puts a folder where an ignored file is" 'refuses "brings build" merge folder && [ "$(cat build)" = mine ]'
mkdir data; echo k >data/keep; git add data; git commit -qm data
fresh turned; echo y >"$d/turned/data/y"; git -C "$d/turned" add -A; git -C "$d/turned" commit -qm y; echo /data >>.git/info/exclude; rm data/keep; rmdir data; echo mine >data
ok "a merge keeps an ignored file that took the place of a folder" 'refuses "data" merge turned && [ "$(cat data)" = mine ]'
rm data; git checkout -q data
fresh again; mkdir "$d/.going-again"; echo w >"$d/.going-again/w"
ok "what an earlier removal left is in nobody's way" '"$shunt" done again 2>/dev/null && [ ! -e "$d/again" ] && [ "$(cat "$d/.going-again/w")" = w ]'
rm "$d/.going-again/w"; rmdir "$d/.going-again"
ok "nothing is left aside" '[ -z "$(find "$d" -maxdepth 1 -name ".going-*")" ]'

# Programs, including one that starts after clean has looked.
m="$base/é ầ '\" app"; mkdir "$m" && cd "$m" && git init -q -b main
echo start >note; git add note; git commit -qm start
d="$m.shunt"
finish() { fresh "$1"; git -C "$d/$1" commit -q --allow-empty -m "$1"; git merge -q "$1"; }
stop_program() { kill "$1"; wait "$1" 2>/dev/null || :; }
finish a; finish a2; fresh new
fork="$d/a/sub folder"; mkdir "$fork"
(cd "$fork" && exec sleep 60) & pid=$!
ok "clean sees a program below a quoted path without LANG, but a2 goes" '(unset LANG LC_ALL; "$shunt" clean 2>&1) | grep -Fq "kept a: sleep ($pid) is running in it" && [ -d "$d/a" ] && [ ! -e "$d/a2" ]'
ok "done names the program" 'refuses "sleep ($pid) is running in it" done a'
ok "ls keeps pale drops out of the sum" '"$shunt" ls --size >"$base/list" && grep "○ a " "$base/list" | grep -Fq "sleep ($pid)" && grep "○ new " "$base/list" | grep -q "it has no commits yet" && grep -q "2 forks, none can go$" "$base/list"'
ok "json names the program and why a new fork stays" '"$shunt" ls --json | python3 -c "import json,sys; f={t[\"branch\"]:t[\"kept\"] for t in json.load(sys.stdin)[\"forks\"]}; assert f=={\"a\":\"sleep ($pid) is running in it\",\"new\":\"it has no commits yet\"}"'
ok "map gives the same reason to a pale drop" '"$shunt" map >"$base/map" && grep -Fq "\"kept\":\"sleep ($pid) is running in it\"" "$base/map" && grep -q "f.kept ||" "$base/map"'
more=""
for n in 1 2 3 4; do (cd "$fork" && exec sleep 60) & more="$more $!"; done
ok "names three and counts the rest" 'refuses "sleep ([0-9]*), sleep ([0-9]*), sleep ([0-9]*) and 2 more are running in it" done a'
for p in $more; do stop_program "$p"; done
ok "force leaves the program running" '"$shunt" done a --force 2>/dev/null && [ ! -e "$d/a" ] && kill -0 "$pid"'
stop_program "$pid"
fork="$d/new"; echo added >"$fork/note"; git -C "$fork" commit -qam added
(cd "$fork" && exec sleep 60) & pid=$!
ok "merge lands before refusing removal" 'refuses "merged new into main, but kept .new.: sleep ($pid)" merge new && [ "$(cat note)" = added ] && [ -d "$fork" ]'
stop_program "$pid"
ok "ls and clean count the calling shell" '(cd "$fork" && "$shunt" ls && "$shunt" clean 2>&1 && :) >"$base/list" && [ "$(grep -c "running in it" "$base/list")" = 2 ] && [ -d "$fork" ]'
ok "done allows the calling shell and ancestors" '(cd "$fork" && sh -c "\"\$1\" done new && :" sh "$shunt" 2>/dev/null && :) && [ ! -e "$fork" ]'
finish inside
ok "merge allows the calling shell" '(cd "$d/inside" && "$shunt" merge inside 2>/dev/null && :) && [ ! -e "$d/inside" ]'

finish first; finish second
mkdir "$base/bin"; export realgit=$(command -v git) trace="$base/trace"
cat >"$base/bin/git" <<'END'
#!/bin/sh
echo "$*" >>"$trace"
case "$*" in
  *"status --porcelain"*) if [ -n "${calls:-}" ]; then touch "$calls.git"; fi;;
esac
exec "$realgit" "$@"
END
chmod +x "$base/bin/git"
ok "ordinary merges need no patch search" 'PATH="$base/bin:$PATH" "$shunt" ls | grep -q "2 can go" && ! grep -E "merge-tree|cherry|patch-id|merge-base " "$trace"'
if [ "$(uname)" = Darwin ]; then
  export reallsof=$(command -v lsof) calls="$base/calls"
  cat >"$base/bin/lsof" <<'END'
#!/bin/sh
echo scan >>"$calls"
i=0
while [ ! -e "$calls.git" ] && [ "$i" -lt 100 ]; do sleep .02; i=$((i+1)); done
[ -e "$calls.git" ] || exit 1
"$reallsof" "$@"
exit 1
END
  chmod +x "$base/bin/lsof"
  ok "one scan alongside git even when lsof exits 1" 'PATH="$base/bin:$PATH" "$shunt" ls | grep -q "2 can go" && [ "$(grep -c scan "$calls")" = 1 ]'
  printf '#!/bin/sh\nprintf "p1\\nR0\\ncother\\nn/\\n"\n' >"$base/bin/lsof"
  ok "a list without shunt keeps both forks" 'PATH="$base/bin:$PATH" "$shunt" clean 2>&1 | grep -q "read running programs" && [ -d "$d/first" ] && [ -d "$d/second" ] && PATH="$base/bin:$PATH" refuses "read running programs" done first'
  ok "force works without a list" 'PATH="$base/bin:$PATH" "$shunt" done first --force 2>/dev/null && [ ! -e "$d/first" ]'
  fresh first; git -C "$d/first" commit -q --allow-empty -m again; git merge -q first
  rm "$base/bin/lsof"
fi
# With nothing ignored, bars runs at the first look, in losses and finally in take_away.
export marker="$base/marker"
cat >"$base/bin/git" <<'END'
#!/bin/sh
case "$*" in
  *".shunt/first rev-parse --absolute-git-dir"*)
    echo check >>"$marker"
    if [ "$(grep -c check "$marker")" = 3 ]; then
      touch "$marker.ready"
      while [ ! -e "$marker.go" ]; do sleep .02; done
    fi
    ;;
esac
exec "$realgit" "$@"
END
PATH="$base/bin:$PATH" "$shunt" clean >"$base/late" 2>&1 & cleaner=$!
i=0
while [ ! -e "$marker.ready" ] && [ "$i" -lt 200 ] && kill -0 "$cleaner" 2>/dev/null; do sleep .05; i=$((i+1)); done
fork="$d/first"
(cd "$fork" && exec sleep 60) & pid=$!
touch "$marker.go"; wait "$cleaner"; st=$?
ok "a late program keeps first and clean still removes second" '[ "$st" = 0 ] && grep -Fq "kept first: sleep ($pid)" "$base/late" && [ -d "$fork" ] && [ ! -e "$d/second" ]'
stop_program "$pid"


# A program that enters the worktree while git moves it must come back with it.
finish moving
export moved="$base/moved"
cat >"$base/bin/git" <<'END'
#!/bin/sh
case "$*" in
  *"worktree move "*".shunt/.going-moving")
    "$realgit" "$@" || exit 1
    touch "$moved"
    while [ ! -e "$moved.go" ]; do sleep .02; done
    exit 0;;
esac
exec "$realgit" "$@"
END
PATH="$base/bin:$PATH" "$shunt" done moving >"$base/after" 2>&1 & mover=$!
i=0
while [ ! -e "$moved" ] && [ "$i" -lt 200 ] && kill -0 "$mover" 2>/dev/null; do sleep .05; i=$((i+1)); done
fork="$d/.going-moving"
(cd "$fork" && exec sleep 60) & pid=$!
touch "$moved.go"; wait "$mover"; st=$?
ok "the check after the move puts the fork back" '[ "$st" = 1 ] && grep -Fq "sleep ($pid)" "$base/after" && [ -f "$d/moving/note" ] && [ ! -e "$fork" ] && git -C "$d/moving" status --porcelain >/dev/null'
stop_program "$pid"
rm "$base/bin/git"

if [ "$(uname)" = Darwin ]; then
  # Keep a clean filter alive until lsof has seen the process tree.
  export filter="$base/filter"
  cat >"$filter" <<'END'
#!/bin/sh
touch "$filter.ready"
i=0
while [ ! -e "$filter.done" ] && [ "$i" -lt 200 ]; do sleep .02; i=$((i+1)); done
cat
END
  cat >"$base/bin/lsof" <<'END'
#!/bin/sh
i=0
while [ ! -e "$filter.ready" ] && [ "$i" -lt 100 ]; do sleep .02; i=$((i+1)); done
"$reallsof" "$@"
touch "$filter.done"
END
  chmod +x "$filter" "$base/bin/lsof"
  echo 'note filter=slow' >.gitattributes; git add .gitattributes; git commit -qm filter
  finish filtering; git config filter.slow.clean '"$filter"'
  touch -t 202001010000 "$d/filtering/note"
  ok "git status and its filter are not users of the fork" 'PATH="$base/bin:$PATH" "$shunt" clean --dry-run 2>&1 | grep -q "would remove filtering" && [ -e "$filter.ready" ] && [ -e "$filter.done" ]'
  rm "$base/bin/lsof"
  m="$base/$(printf 'ru\314\201')"; mkdir "$m" && cd "$m" && git init -q -b main
  echo y >note; git add note; git commit -qm start; d="$m.shunt"; finish unicode
  fork="$d/unicode"
  (cd "$fork" && exec sleep 60) & pid=$!
  ok "a decomposed folder is still ours and in use" '"$shunt" clean --dry-run 2>&1 | grep -Fq "kept unicode: sleep ($pid)" && refuses "sleep ($pid)" done unicode'
  stop_program "$pid"
fi

# Changes accepted under other commit names.
mkdir "$base/land" && cd "$base/land" && git init -q -b main
echo start >note; git add note; git commit -qm start
d="$PWD.shunt"
change() { echo "$2" >"$d/$1/note"; git -C "$d/$1" commit -qam "$2"; }
squash() { fresh "$1"; change "$1" "$1-one"; change "$1" "$1-two"; git merge -q --squash "$1" >/dev/null; git commit -qm squash; }
squash landed; sha=$(git rev-parse landed)
ok "a squash can go with no commits at risk" '"$shunt" ls --json | python3 -c "import json,sys; f=json.load(sys.stdin)[\"forks\"][0]; assert f[\"alone\"]==0 and f[\"kept\"]==\"\"" && "$shunt" ls | grep -q "○ landed  can go"'
echo other >other; git add other; git commit -qm other
ok "main moved on in another file" '"$shunt" clean --dry-run 2>&1 | grep -q "would remove landed"'
echo later >note; git commit -qam later
fork="$d/landed"
(cd "$fork" && exec sleep 60) & pid=$!
ok "a program keeps a squash" '"$shunt" clean 2>&1 | grep -Fq "kept landed: sleep ($pid)" && [ -d "$fork" ]'
stop_program "$pid"
ok "after a later edit clean gives the way back" '"$shunt" clean 2>&1 | grep -Fq "git branch NAME $sha" && [ ! -e "$fork" ] && [ "$(cat note)" = later ]'
squash take; sha=$(git rev-parse take)
ok "done accepts a squash and gives the way back" '"$shunt" done take 2>&1 | grep -Fq "git branch NAME $sha" && [ ! -e "$d/take" ]'
fresh replay; change replay first; change replay next; sha=$(git rev-parse replay)
echo more >>other; git commit -qam other; git cherry-pick replay~1 replay >/dev/null
echo newest >note; git commit -qam newest
# The changes landed before, but merge now conflicts. Only done may discard the original commits.
ok "merge refuses a conflicting replay and points to shunt done replay" 'refuses "shunt done replay" merge replay && [ -d "$d/replay" ] && [ "$(cat note)" = newest ]'
ok "done recognises replayed commits without undoing later work" '"$shunt" done replay 2>&1 | grep -Fq "git branch NAME $sha" && [ ! -e "$d/replay" ] && [ "$(cat note)" = newest ]'
squash extra; change extra missing
fresh partial; change partial part; git cherry-pick partial >/dev/null; change partial rest
fresh cancel; change cancel different; change cancel part
fresh never; change never absent
for n in extra partial cancel never; do
  ok "$n stays" 'refuses "commits are on no other branch" done "$n" && [ -d "$d/$n" ]'
done
ok "none can go" '"$shunt" clean 2>&1 | grep -q "nothing to remove" && "$shunt" ls | grep -q "4 forks, none can go"'

# Only the exact change counts, whatever git is configured to show.
mkdir "$base/exact" && cd "$base/exact" && git init -q -b main
d="$PWD.shunt"
printf 'if x:\n    work\n' >note; echo base >mode
printf 'image diff=picture\nours merge=ours\n' >.gitattributes
echo base >ours; git add -A; git commit -qm base
git config diff.picture.textconv 'echo same; :'
git config merge.ours.driver true
fresh spaces; printf 'if x:\n  work\n' >"$d/spaces/note"; git -C "$d/spaces" commit -qam spaces
printf 'if x:\n work\n' >note; git commit -qam indent
fresh driver; echo fork >"$d/driver/ours"; git -C "$d/driver" commit -qam fork
echo main >ours; git commit -qam main
fresh image; printf 'x\000two' >"$d/image/image"; git -C "$d/image" add image; git -C "$d/image" commit -qm image
printf 'x\000six' >image; git add image; git commit -qm other
fresh mode; chmod +x "$d/mode/mode"; echo added >>"$d/mode/mode"; git -C "$d/mode" commit -qam executable
echo added >>mode; git commit -qam plain
fresh empty; touch "$d/empty/new"; echo edit >>"$d/empty/mode"; git -C "$d/empty" add -A; git -C "$d/empty" commit -qm empty
echo edit >>mode; git commit -qam edit
squash reverted; git revert --no-edit HEAD >/dev/null
"$shunt" clean --dry-run >"$base/exact-list" 2>&1
for n in spaces driver image mode empty reverted; do
  ok "$n differs from main" 'grep -q "kept $n: it isn.t merged" "$base/exact-list" && refuses "commits are on no other branch" done "$n" && [ -d "$d/$n" ]'
done
ok "merge restores a reverted squash before removing" '"$shunt" merge reverted 2>"$base/said" && [ "$(cat note)" = reverted-two ] && [ ! -e "$d/reverted" ] && grep -q "merged reverted into main" "$base/said"'
squash shared; git branch backup shared
ok "another branch keeps the original commits" '"$shunt" done shared 2>"$base/said" && [ ! -e "$d/shared" ] && ! grep -q "git branch NAME" "$base/said" && git rev-parse --verify backup >/dev/null'
squash configured; echo newer >note; git commit -qam newer
git config color.ui always; git config diff.external /usr/bin/true
git config diff.noprefix true; git config diff.context 0
ok "a squash survives git display settings and later edits" '"$shunt" clean --dry-run 2>&1 | grep -q "would remove configured" && "$shunt" done configured 2>/dev/null && [ ! -e "$d/configured" ]'

# An earlier tree counts only while there is no sign that main undid it.
tree_repo() {
  mkdir "$base/$1" && cd "$base/$1" && git init -qb main
  d="$PWD.shunt"; f="$d/q"
  seq 1 60 >lines; echo a >a; echo b >b; git add -A; git commit -qm base
}
keep_q() {
  "$shunt" clean --dry-run 2>&1 | grep -q "kept q: it isn.t merged" &&
    refuses "commits are on no other branch" done q && [ -d "$f" ]
}
take_q() {
  "$shunt" clean 2>&1 | grep -q "removed q" && [ ! -e "$f" ]
}
pick_two() {
  fresh q
  echo first >>"$f/a"; git -C "$f" commit -qam first
  echo second >>"$f/b"; git -C "$f" commit -qam second
  echo other >other; git add other; git commit -qm other
  git cherry-pick q~1 q >/dev/null
}
squash_q() { git merge -q --squash q >/dev/null && git commit -qm squash; }
tree_repo undo-two; pick_two
git revert -n HEAD HEAD~1; git commit -qm "ReVeRt both"
ok "one revert undoes two rebased commits" 'keep_q'

tree_repo undo-near; fresh q
sed -i.bak 's/^10$/ten/' "$f/lines"; rm "$f/lines.bak"; git -C "$f" commit -qam ten; squash_q
sed -i.bak 's/^12$/twelve/' lines; rm lines.bak; git commit -qam nearby
git revert --no-edit HEAD~1 >/dev/null
ok "git revert after a nearby edit keeps the squash" 'keep_q'

tree_repo undo-more; fresh q
echo new >>"$f/a"; git -C "$f" commit -qam new; squash_q
git revert -n HEAD; echo why >note; git add note; git commit -qm "put it back and explain"
ok "a return to the base with another file keeps the squash" 'keep_q'

tree_repo position
for i in 1 2 3; do printf 'service:\napp\nreplicas\nfalse\nport\nproto\nend\n'; done >blocks
git add blocks; git commit -qm blocks; fresh q
sed '4s/false/true/' blocks >"$f/blocks"; git -C "$f" commit -qam first
sed -i.bak '18s/false/true/' blocks; rm blocks.bak; git commit -qam third
ok "the same edit in another of three equal blocks stays" 'keep_q'

tree_repo bytes; fresh q
printf 'caf\351\n' >"$f/a"; git -C "$f" commit -qam fork
printf 'caf\350\n' >a; git commit -qam main
ok "distinct bytes outside UTF-8 stay distinct" 'keep_q'

git init -q "$base/lib"; git -C "$base/lib" commit -q --allow-empty -m one
git -C "$base/lib" commit -q --allow-empty -m two
one=$(git -C "$base/lib" rev-parse HEAD~1); two=$(git -C "$base/lib" rev-parse HEAD)
for how in gitmodules config; do
  tree_repo "hidden-$how"
  printf '[submodule "lib"]\n path = lib\n url = x\n' >.gitmodules
  if [ "$how" = gitmodules ]; then echo ' ignore = all' >>.gitmodules; else git config diff.ignoreSubmodules all; fi
  git add .gitmodules; git update-index --add --cacheinfo 160000,"$one",lib; git commit -qm submodule
  mkdir lib; fresh q; echo new >>"$f/a"; git -C "$f" add a
  git -C "$f" update-index --cacheinfo 160000,"$two",lib; git -C "$f" commit -qm bump
  echo new >>a; git add a; git commit -qm partial
  ok "a submodule bump hidden by $how stays" 'keep_q'
done

tree_repo nearby; fresh q
sed 's/^10$/ten/' lines >"$f/lines"; git -C "$f" commit -qam ten
sed -i.bak 's/^12$/twelve/' lines; rm lines.bak; git commit -qam twelve; squash_q
echo later >>lines; git commit -qam later
ok "squash after main changed another part of the same file" 'take_q'

tree_repo replay-two; pick_two
sed 's/^first$/later/' a >"$base/a"; cat "$base/a" >a; git commit -qam later
ok "two commits rebased after main moved on" 'take_q'

tree_repo again-squash; fresh q
echo new >>"$f/a"; git -C "$f" commit -qam new; squash_q
git revert --no-edit HEAD >/dev/null; squash_q; sed 's/^new$/later/' a >"$base/a"; cat "$base/a" >a; git commit -qam later
ok "squash after a revert counts again" 'take_q'

# A squash that main's own line never took, and a revert that followed a moved file.
mkdir "$base/side" && cd "$base/side" && git init -q -b main && seq 1 30 >s && git add s && git commit -qm one && git branch release
d="$base/side.shunt"; fresh fix; sed 's/^9$/WORK/' s >"$d/fix/s"; git -C "$d/fix" commit -qam fix
git checkout -q release; git merge -q --squash fix >/dev/null; git commit -qm "land fix"; git checkout -q main; git merge -q -s ours -m "keep ours" release
ok "a squash that a merge dropped stays" 'refuses "commits are on no other branch" done fix && "$shunt" clean 2>&1 | grep -q "kept fix: it isn.t merged" && [ -d "$d/fix" ]'
fresh far; sed 's/^20$/FAR/' s >"$d/far/s"; git -C "$d/far" commit -qam far
git merge -q --squash far >/dev/null; git commit -qm "land far"; took=$(git rev-parse HEAD); git mv s moved; git commit -qm move
ok "a squash counts after its file moved" '"$shunt" clean --dry-run 2>&1 | grep -q "would remove far"'
git revert --no-edit "$took" >/dev/null 2>&1
ok "a revert after the file moved stays" '! grep -q FAR moved && refuses "commits are on no other branch" done far && "$shunt" clean 2>&1 | grep -q "kept far: it isn.t merged" && [ -d "$d/far" ]'

# Undone by hand, without the word revert. `put FILE OLD NEW` changes one whole line.
put() { sed "s/^$2\$/$3/" "$1" >"$base/put" && cat "$base/put" >"$1"; }
two_lines() { tree_repo "$1"; fresh q; put "$f/lines" 5 five; put "$f/lines" 30 thirty; git -C "$f" commit -qam work; }
two_lines hand-all; squash_q; put lines five 5; put lines thirty 30; git commit -qam tidy
ok "work undone by hand stays" 'keep_q'
two_lines hand-part; squash_q; put lines five 5; echo more >>lines; git commit -qam tidy
ok "one of two places undone by hand stays" 'keep_q'
two_lines hand-moved; squash_q; git mv lines rows; git commit -qm move; put rows five 5; git commit -qam tidy
ok "work undone by hand after a move stays" 'keep_q'
two_lines hand-again; squash_q; put lines five 5; git commit -qam tidy; put lines 5 cinq; git commit -qam other
ok "work undone by hand and then written otherwise stays" 'keep_q'
two_lines never; put lines 5 other; put lines 30 other; git commit -qam other
ok "work that only ever conflicted stays" 'keep_q'
two_lines mixed; git merge -q --squash q >/dev/null; put lines 40 forty; echo more >more; git add -A; git commit -qm squash
put lines five FIVE; git commit -qam later
ok "a squash with other edits in it counts" 'take_q'
two_lines far; squash_q; i=0
while [ $i -lt 60 ]; do i=$((i+1)); echo "line $i" >>lines; git commit -qam "$i"; done
put lines five FIVE; git commit -qam "new words

we may revert them"
ok "a squash 60 commits back in the same file counts" 'take_q'
two_lines side-merge; git checkout -q -b dev; squash_q; git checkout -q main; echo k >k; git add k; git commit -qm k
git merge -q --no-edit dev; put lines five FIVE; git commit -qam later
ok "a squash that came in with a merge counts" 'take_q'
two_lines word; squash_q; put lines five FIVE; git commit -qam "Revert the wording of something else"
ok "a revert of something else doesn't keep it" 'take_q'

# What a merge can't show: main changed the same place and took work back in it.
tree_repo middle; fresh q; printf 'one\ntwo\nthree\n' >>"$f/a"; git -C "$f" commit -qam work; squash_q
sed '/^two$/d' a >"$base/put"; cat "$base/put" >a; git commit -qam tidy
ok "one added line of three taken out stays" 'keep_q'
tree_repo fewer; fresh q; echo new >>"$f/a"; git -C "$f" commit -qam new; squash_q; echo later >a; git commit -qam later
ok "one line where there were two may be an undo, so it stays" 'keep_q'
tree_repo back; fresh q; git -C "$f" rm -q lines; git -C "$f" commit -qm work; cp lines "$base/put"; squash_q
cat "$base/put" >lines; echo extra >>lines; git add lines; git commit -qm tidy
ok "a deleted file that came back with one more line stays" 'keep_q'
tree_repo bit; fresh q; echo run >"$f/job"; chmod +x "$f/job"; git -C "$f" add job; git -C "$f" commit -qm work; squash_q
chmod -x job; git commit -qam tidy
ok "a program that lost its mode stays" 'keep_q'
two_lines moves; squash_q; git mv lines rows; git commit -qm move; put rows five 5; put rows thirty 30; git commit -qam tidy
put rows 5 other; put rows 30 other; git commit -qam other; git mv rows cols; git commit -qm move
ok "work undone under a name in between stays" 'keep_q'
tree_repo blank; printf 'x\n\nlast\n' >a; git commit -qam base; fresh q; printf 'x\nFIX\nlast\n' >"$f/a"; git -C "$f" commit -qam work; squash_q
printf 'x\n\nlast\n' >a; git commit -qam tidy; printf 'x\nOTHER\nlast\n' >a; git commit -qam other
ok "a blank line put back stays" 'keep_q'
tree_repo lost-name; seq 1 100 >s; git add s; git commit -qm s; fresh q
awk 'NR<36{print "work " $0; next} {print}' s >"$f/s"; echo mark >>"$f/a"; git -C "$f" commit -qam work
git mv s u; git commit -qm move; squash_q; seq 1 100 >u; echo other >>a; git commit -qam tidy
awk 'NR>34&&NR<71{print "other " $0; next} {print}' u >"$base/put"; cat "$base/put" >u; git commit -qam other
ok "work undone in a file that git can't match by name any more stays" 'keep_q'
tree_repo wrong-twin; printf 'name=app\ntls=false\nlog=on\n# old\n' >prod; printf 'name=app\ntls=false\nlog=on\n' >dev; git add -A; git commit -qm ini
fresh q; sed 's/tls=false/tls=true/' prod >"$f/prod"; git -C "$f" commit -qam work
mkdir config; git mv prod config/production; git commit -qm one; git mv dev config/development; git commit -qm two
sed '/old/d' config/production >"$base/put"; cat "$base/put" >config/production; git commit -qam three
put config/development tls=false tls=true; git commit -qam four
ok "the same change in a file that only looks like it stays" 'keep_q'
tree_repo sample; printf 'name=app\ntls=false\nwait=5\nlog=on\n' >prod; git add prod; git commit -qm ini
fresh q; put "$f/prod" tls=false tls=true; git -C "$f" commit -qam work
mkdir settings; git mv prod settings/production; git commit -qm move; git merge -q --squash q >/dev/null 2>&1; git commit -qm squash; took=$(git rev-parse HEAD)
cp settings/production example; git add example; git commit -qm sample; git revert --no-edit "$took" >/dev/null 2>&1
put settings/production wait=5 wait=9; git commit -qam wait
ok "a copy that still has the work doesn't hide its revert" 'keep_q'
tree_repo delete-moved; fresh q; git -C "$f" rm -q lines; git -C "$f" commit -qm delete; git mv lines kept; git commit -qm move
ok "a file the branch deleted and main only moved stays" 'keep_q'
put kept 5 five; git commit -qa --amend -m "move and edit"
ok "nor if main edited it on the way" 'keep_q'
tree_repo own-text; fresh q; put "$f/lines" 5 sixty; git -C "$f" commit -qam slow
put lines 5 twenty; git commit -qam twenty; git merge -q --squash q >/dev/null 2>&1; seq 1 60 | sed 's/^5$/sixty/' >lines; git commit -qam land; took=$(git rev-parse HEAD)
echo tail >>lines; git commit -qam tail; git revert --no-edit "$took" >/dev/null 2>&1
ok "a revert to what main had, after another commit there, stays" 'grep -q twenty lines && keep_q'
tree_repo own-title; fresh q; put "$f/lines" 5 sixty; git -C "$f" commit -qam slow
put lines 5 twenty; git commit -qam twenty; git merge -q --squash q >/dev/null 2>&1; seq 1 60 | sed 's/^5$/sixty/' >lines; git commit -qam "slow (#1)"
git checkout -q HEAD~1 -- lines; git commit -qm 'Revert "slow (#1)" (#2)'
ok "a revert that only gives the title stays" 'keep_q'
tree_repo part; fresh q; put "$f/lines" 5 five; git -C "$f" commit -qam one; put "$f/lines" 30 thirty; git -C "$f" commit -qam two
echo more >>a; git commit -qam more; git cherry-pick q~1 q >/dev/null; took=$(git rev-parse HEAD~1); echo tail >>lines; git commit -qam tail
git revert --no-edit "$took" >/dev/null 2>&1
ok "one of two rebased commits reverted stays" 'keep_q'
tree_repo swap; fresh q; swap() { awk '$0=="'$1'"{next} {print} $0=="'$2'"{print "'$1'"}' "$3" >"$base/put"; cat "$base/put" >"$3"; }
swap 5 6 "$f/lines"; git -C "$f" commit -qam swap; squash_q; swap 6 5 lines; git commit -qam "the other way"; git mv lines rows; git commit -qm move
ok "two lines swapped and swapped back stay" '[ "$(sed -n 5p rows)" = 5 ] && keep_q'
tree_repo own-deleted; fresh q; sed 5d lines >"$f/lines"; git -C "$f" commit -qam drop; echo more >>"$f/a"; git -C "$f" commit -qam more
put lines 5 twenty; git commit -qam twenty; sed '/twenty/d' lines >"$base/put"; cat "$base/put" >lines; git commit -qam drop; echo more >>a; git commit -qam more
seq 1 60 | sed 's/^5$/twenty/' >lines; git commit -qam "needed after all"
ok "main's own line back by hand after a rebase stays" 'keep_q'
tree_repo own-order; fresh q; put "$f/lines" 5 "5\\
new"; git -C "$f" commit -qam after
put lines 5 "new\\
5"; git commit -qam before; cp "$f/lines" lines; git commit -qam land; git checkout -q HEAD~1 -- lines; git commit -qm "must be first"; git mv lines rows; git commit -qm move
ok "main's own order back stays" '[ "$(sed -n 5p rows)" = new ] && keep_q'
tree_repo far-revert; fresh q; put "$f/lines" 5 sixty; git -C "$f" commit -qam slow
put lines 5 twenty; git commit -qam twenty; cp "$f/lines" lines; git commit -qam land; took=$(git rev-parse HEAD)
{ i=0; while [ $i -lt 203 ]; do i=$((i+1)); printf 'commit refs/heads/main\ncommitter t <t@t> %s +0000\ndata 1\nx\n' $((1800000000+i)); [ $i = 1 ] && echo "from $took"
  { cat lines; echo "end $i"; } >"$base/put"; printf 'M 100644 inline lines\ndata %s\n' "$(wc -c <"$base/put")"; cat "$base/put"; echo; done; } | git fast-import --quiet
git reset -q --hard; git revert --no-edit "$took" >/dev/null 2>&1
ok "a revert after 200 commits on the file stays" 'grep -q twenty lines && keep_q'
tree_repo swap-edited; fresh q; swap 5 6 "$f/lines"; git -C "$f" commit -qam swap; squash_q; put lines 6 six; git commit -qam edit
swap six 5 lines; git commit -qam "the other way"
ok "a swap undone after one of its lines was edited stays" '[ "$(sed -n 5p lines)" = 5 ] && keep_q'
tree_repo swap-edited-2; fresh q; swap 5 6 "$f/lines"; git -C "$f" commit -qam swap; squash_q; put lines 5 five; git commit -qam edit
swap 6 five lines; git commit -qam "the other way"
ok "nor if it was the other line" '[ "$(sed -n 5p lines)" = five ] && keep_q'
tree_repo brackets; printf 'a {\n  b\n}\n1\n2\n' >code; git add code; git commit -qm code
fresh q; printf 'a {\n  c\n1\n2\n' >"$f/code"; git -C "$f" commit -qam work; squash_q; put code '  c' '  d'; printf 'e {\n  f\n}\n' >>code; git commit -qam more
ok "a bracket in new text isn't an undo" 'take_q'
tree_repo line-moved; fresh q; put "$f/lines" 5 "limit 60"; put "$f/a" a A; git -C "$f" commit -qam limit; squash_q
put lines "limit 60" "see a"; echo "limit 60" >>a; git commit -qam move; echo A >a; git commit -qam "no limit any more"
ok "a line that main moved to another file and then dropped stays" 'keep_q'
tree_repo elsewhere; fresh q; git -C "$f" rm -q lines; git -C "$f" commit -qm drop; squash_q; mkdir old; seq 1 60 >old/lines; git add old; git commit -qm again
ok "a deleted file back in another folder stays" 'keep_q'
tree_repo rename-undone; fresh q; git -C "$f" mv lines rows; put "$f/rows" 5 five; git -C "$f" commit -qam rename
squash_q; git mv rows lines; git commit -qm back
ok "a rename undone stays" 'keep_q'
tree_repo driver; git config merge.text.driver true; fresh q; echo ours >"$f/a"; git -C "$f" commit -qam work
echo theirs >a; git commit -qam other
ok "a merge driver called text can't throw work away" 'keep_q'
git config --unset merge.text.driver

two_lines tidy-disk; i=0
while [ $i -lt 30 ]; do i=$((i+1)); sed "s/\$/ $i/" lines >"$base/put"; cat "$base/put" >lines; git commit -qam "$i"; done
before=$(git count-objects | cut -d" " -f1); "$shunt" ls >/dev/null; after=$(git count-objects | cut -d" " -f1)
ok "looking at a fork that conflicts leaves almost nothing in git" '[ $((after - before)) -lt 10 ]'

# Programs elsewhere that only have something open here.
tree_repo open; fresh q
tail -f "$f/lines" >/dev/null & pid=$!; sleep 0.3
ok "a program elsewhere with a file open here keeps the fork" '"$shunt" ls | grep -Fq "tail ($pid) is running in it" && refuses "tail ($pid) is running in it" done q'
stop_program "$pid"
# What VS Code has open is the state of its window. The file next to that says which folder it shows.
w="$base/Code/User/workspaceStorage/1a"; mkdir -p "$w"; : >"$w/state.vscdb"
printf '{\n  "folder": "file://%s"\n}' "$(printf %s "$f" | sed 's/ /%20/g')" >"$w/workspace.json"
tail -f "$w/state.vscdb" >/dev/null & pid=$!; sleep 0.3
ok "an editor window on the fork keeps it" 'refuses "tail ($pid) is running in it" done q'
ln -s "$f" "$base/link"; printf '{"folders": [{"path": "../../link"}]}' >"$base/Code/User/two.code-workspace"
printf '{"workspace": "file://%s"}' "$(printf %s "$base/Code/User/two.code-workspace" | sed 's/ /%20/g')" >"$w/workspace.json"
ok "so does a window with several folders, through a link" 'refuses "tail ($pid) is running in it" done q'
rm "$w/workspace.json"; mkfifo "$w/workspace.json"
ok "a pipe in that place doesn't hang shunt" '"$shunt" ls | grep -q "○ q"'
stop_program "$pid"
# On Linux it has no file of the fork open, so there it never kept one.
if [ "$(uname)" = Darwin ] && git -C "$f" fsmonitor--daemon start >/dev/null 2>&1; then
  watcher=$(lsof -a -c git +D "$f" -t 2>/dev/null | head -n 1)
  ok "git's file watcher doesn't keep it" '[ -n "$watcher" ] && ! "$shunt" ls | grep -q "($watcher)"'
  (cd "$f" && exec sleep 60) & pid=$!; sleep 0.3
  ok "another program beside it does" 'refuses "q.: sleep ($pid) is running in it" done q'
  stop_program "$pid"
else echo "skip file watcher: only a Mac's git opens the fork for it"; fi
ok "it goes once they end" '"$shunt" done q 2>/dev/null && [ ! -e "$f" ]'
if [ -n "${watcher:-}" ]; then
  i=0; while kill -0 "$watcher" 2>/dev/null && [ "$i" -lt 100 ]; do sleep .1; i=$((i+1)); done
  ok "the watcher ends with it" '! kill -0 "$watcher" 2>/dev/null'
  kill "$watcher" 2>/dev/null || :
fi
exit $bad
