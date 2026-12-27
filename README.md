<div align="center">

<img src="docs/logo.svg" width="112" alt="shunt">

<img src="docs/map.gif" width="960" alt="The map shunt draws, with made-up branches. The main checkout is a beating heart. Vessels run from it to a drop for each worktree: red ones hold commits or files that are nowhere else, grey ones hold none.">

[**try it in the browser**](https://shunt.nineheavens.online) · [install](#install) · [use it](#use-it) · [the app](#the-app) · [the map](#the-map) · [what it won't delete](#what-it-wont-delete) · [what it can't do](#what-it-cant-do)

</div>

a new git worktree has your code and nothing else: no `node_modules`, no `target`, no `.env`. **shunt makes one with all of it already in.**

**no second copy.** heavy files are shared on the disk. one takes space only once it changes.<br>
**no second build.** on macOS files keep their times, so cargo and make take what's built as built.<br>
**nothing lost.** it refuses to remove a worktree that holds work you have nowhere else.<br>
**a map.** which ones hold work, which can go, and what you get back.

**it needs a disk that can share files:**

| disk | heavy folders in a new worktree |
|---|---|
| APFS (macOS) | shared |
| btrfs, XFS (Linux) | shared |
| ext4 (most Linux, WSL2 by default) | left out. `--copy` copies them in full, or [add a disk that shares](#on-ext4-and-wsl2) |

**early.** written in [Blood](https://blood-lang.org) 0.0.21, which is pre-alpha. tried on one Mac. also tested on Ubuntu 24.04 for arm64, on ext4, btrfs and XFS.

## install

```sh
git clone https://github.com/baenv/shunt && cd shunt
blood pkg fetch && blood build shunt.main -o shunt
mkdir -p ~/.local/bin && ln -s "$PWD/shunt" ~/.local/bin/shunt
```

needs [Blood](https://blood-lang.org), git 2.38 or newer (2.43 to see squashes), and `~/.local/bin` on your `PATH`.

## on ext4 and WSL2

ext4 has no way to share files between folders. an XFS disk in a file does, and WSL2's kernel has XFS built in. you need `xfsprogs`.

```sh
# takes space only as you fill it
[ -e ~/forks.img ] || { truncate -s 100G ~/forks.new && mkfs.xfs ~/forks.new && mv ~/forks.new ~/forks.img; }
mkdir -p ~/forks
grep -qF "$HOME/forks.img " /etc/fstab || echo "$HOME/forks.img $HOME/forks xfs loop,discard,nofail 0 0" | sudo tee -a /etc/fstab
mountpoint -q ~/forks || sudo mount ~/forks && sudo chown "$USER" ~/forks
```

a second run changes nothing. clone your repo into `~/forks` and build it there. its forks land beside it, on the same disk, and start built. pick a size below your free space. tried on Ubuntu 24.04, not yet on WSL2 itself.

## use it

```sh
cd "$(shunt new fix-login)"   # ../app.shunt/fix-login, on branch fix-login
shunt ls --size               # what each holds, and what you get back
shunt merge fix-login         # into the main checkout, then the fork goes
```

```
♥ app  main  forks in ../app.shunt
┣━━● new-search    340 MB  14 unsaved, 9 commits only here, 1 behind
┣━━● launch-film   212 MB  3 ignored files only here
┣━━● fix-login      96 MB  2 commits only here, 1 behind
┊┄┄○ docs-typo       4 MB  can go
┊┄┄○ upgrade-deps  188 MB  node (4211) is running in it, 1 behind
ok: 5 forks, 1 can go, 4 MB back
```

**new.** takes what git ignores from the checkout you stand in, but not its uncommitted changes. if only a remote has the branch, it takes that one and follows it. it doesn't fetch. `--skip NAME` leaves something out.<br>
**ls.** the map in text. `--size` adds what each gives back, `--json` gives a program all of it.<br>
**merge.** works out conflicts first, and changes nothing if there are any.<br>
**done.** removes one fork, and its branch if shunt made it. `--force` takes unsaved work too.<br>
**clean.** removes the forks marked `can go`. `--dry-run` only says which.

**keep the main checkout built**, and each fork starts built. say once what to run after a merge:

```sh
git config shunt.build "cargo build --release --workspace"
```

## the app

every repo on the Mac is a heart, in one window. red drops hold work, pale ones don't. click a heart to go in, then click a drop to open, merge or remove that worktree.

```sh
./install-app.sh        # builds ~/Applications/Shunt.app
```

it keeps the rules of the command. before it deletes work it names it, and it refuses if any of it changed while you read. it also shows worktrees shunt didn't make.

when a merge is refused, press **resolve**. it finds out what's in the way. files in the main checkout that aren't committed are offered as a commit, just those. a conflict is settled by Claude in a scratch copy, and the fork gets the result only when no conflict is left. you can undo it, and main isn't touched until you press merge.

the box at the foot asks Claude about the repo that's open, or on the first page about all of them, in any language. it reads, and has no shell. ask it to clean up and you get one list over every repo, with a line on what each fork would lose. what loses nothing is ticked, you tick the rest, and one press does them all. a merge, a commit or a removal it suggests is a button that you press. it needs [Claude Code](https://claude.com/claude-code). your question goes to Claude with the names of your forks and the files in them, the code it reads and changes that aren't committed, never what's in an `.env`. without it the rest works the same.

macOS asks before an app reads Desktop, Documents or Downloads. it looks there last. other disks and network folders are skipped. it doesn't run `shunt.build` after a merge.

`out/shunt-app --text` prints the same list. [why it's shunt, why it's Blood, and why not something else](docs/why.md).

## the map

```sh
shunt map > map.html && open map.html
```

**red.** holds commits or files that are nowhere else. bigger is more.<br>
**grey.** holds none. it says `can go` or why it stays, just like `clean --dry-run`.<br>
**click one.** its path, the files you would lose, and the commands to copy.

one file, no network. it shows the moment it was made, and can't run commands itself.

## what it won't delete

`done`, `merge` and `clean` leave a fork alone while it has:

- files that aren't committed
- commits on no other branch whose changes haven't landed in the main checkout
- a program working in it, with a file of it open, or showing it in a VS Code window, or no way to read the running programs
- a changed `.env`
- files git ignores that you made or changed there, such as a local database or a rendered video

`done NAME` and `merge NAME` let you stand in the fork. they skip the calling shell and its parents. `clean` and `ls` count them. `merge` can finish and still leave the fork. `done --force` removes it without stopping the programs.

`clean` leaves new forks and branches shunt can't tell are finished. it recognises squashes and rebases against the local main checkout, also with other edits in them and after later ones, and sees when main undid them. pull first. if the original commits go, shunt prints how to bring them back.

what a build makes again doesn't count: `target`, `node_modules`, `dist`, `*.log`, any folder with a `CACHEDIR.TAG`, and a few more. name your own, one at a time:

```sh
git config --add shunt.rebuilt NAME
```

## what it can't do

- share files on ext4. there it leaves heavy folders out, and `--copy` copies them in full. [a way around it](#on-ext4-and-wsl2).
- measure sizes on Linux.
- bring a Python venv along: its scripts keep the old path. make a new one.
- see every program. one of root or another user shows only if its command line names the fork. a container that mounts it doesn't, nor an editor other than VS Code and its kin with no file open.
- recognise every squash or rebase. if main changed the same lines again, it reads main's history, and keeps the fork when a line removed earlier is back, lines the branch had added are gone, or 200 commits touched the same files. a later cleanup of those lines looks the same as an undo, so clean up soon after a merge. it doesn't see a squash that came after main had moved the file, nor follow one that main moved and edited in one commit. `done --force` takes it.
- notice when main took your work back in other words, or moved your lines to a file you didn't touch and dropped them there. that counts as an edit. main's history still has the work.
- fix full paths left by build tools other than cargo. for cargo it finds those crates and has them built again. for others, `--skip` the folder.
- copy a running database safely. stop it before you fork.

## the numbers

one Mac, one Rust game, an 11 GB folder.

**6 to 7 s** to make a fork.<br>
**0.34 GB** for a fork after one edit and a build.<br>
**1.8 GB** for five forks, together.<br>
**about 2 s** for `ls --size` over those five and the main checkout, 176,000 files.

a size is what comes back when that fork goes. `du` counts shared blocks in every fork.

## for agents

`ln -s "$PWD/skills/shunt" ~/.claude/skills/shunt` teaches Claude Code the loop, and what to do when shunt refuses.

<details>
<summary>what <code>ls --json</code> gives</summary>

`name`, `path`, `branch`, `head`, `read`, and for each of `forks`:

- `branch`, `path`, `head`, `subject`, `last`: where it is, and its last commit.
- `ours`: whether `shunt done` takes it.
- `dirty`: files that aren't committed.
- `alone`: commits on no other branch, zero when the changes landed. `ahead` and `behind` compare it with the main checkout.
- `only`: ignored files you would lose. `some` names the first eight.
- `kept`: why `clean` keeps it. empty when it can go.
- `own`: bytes that come back. null without `--size`.

times are Unix seconds.

</details>

## code

[`forks.blood`](forks.blood) makes and removes forks. [`git.blood`](git.blood) reads what git prints. [`cargo.blood`](cargo.blood) finds crates that carry a path. [`size.blood`](size.blood) measures. [`show.blood`](show.blood) prints. [`map.html`](map.html) is the page: run `./embed.sh` after you edit it. the app is [`app/`](app) (looks for repos, runs git) and [`view/`](view) (draws, can't touch the disk): [how it's built](docs/design.md), and [how it decides what may go](docs/removal.md). [`web/`](web) and [`page/`](page) are the site, with made-up repos: `sh page/build.sh`.

**to change the code.** [how](CONTRIBUTING.md). hooks and GitHub check each change for secrets and private files, and run the tests on Linux and macOS. found a hole? [tell us in private](SECURITY.md).

[MIT](LICENSE). heart, vessels and look from [marrow](https://github.com/baenv/marrow) (MIT). type: [OpenMono](fonts/OpenMono-OFL.txt) and [Anton](fonts/anton-OFL.txt) (OFL).
