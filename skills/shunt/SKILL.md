---
name: shunt
description: Work in a shunt fork, a git worktree that starts with the main checkout's node_modules, target and .env already in it. Use when starting a task that edits code in a git repo, running several agents on one repo, merging or removing a fork, moving old git worktrees over to shunt, freeing disk that worktrees take, or when a shunt command refuses or fails. Not for repos without commits or bare repos.
---

# shunt

One task, one fork. Forks of `app` live in `../app.shunt/`, and git is the only record of them. The main checkout is the first one in `git worktree list`.

## The loop

1. Look first, in the checkout you will fork from:

   ```sh
   git status --short && git branch --show-current && shunt ls
   ```

   A fork starts at this checkout's HEAD, without its uncommitted changes. If the task needs those, stop and tell the user: they decide whether to commit them.
2. Make it: `cd "$(shunt new <slug>)"`. The path is the only thing on stdout.
3. Edit, build, test and commit in the fork. Use its absolute path in every command and brief, so that nothing lands in the main checkout.
4. Report the branch, the commit and the fork's path. Leave the fork there.
5. Only when the user asks to merge: check which branch the main checkout is on, as that is where it goes, then `shunt merge <slug>` from the main checkout. It merges, removes the fork and runs `git config shunt.build`.

`done`, `merge` and `clean` remove folders. `cd` to the main checkout before them, and stop servers and builds that run in the fork. shunt keeps a fork that a program works in, has a file open in, or shows in a VS Code window. It can't see a container that mounts the fork, another editor with no file open, or another user's program that doesn't name the path.

## Before `shunt new`

| Case | Do |
|---|---|
| The branch is on the remote | `git fetch` first. shunt takes `origin/B` as last fetched and says `B follows origin/B`. If that line is missing, it made a new `B` at HEAD. |
| The branch is checked out somewhere (`already used by worktree`) | Work there, or pick another name. |
| `is there already` | The fork exists: `cd` into it if it is this task. `a/b` and `a-b` share a folder, so it may be another branch: check `shunt ls`. |
| `missing but already registered worktree` | Someone deleted the folder by hand. `git worktree prune`, then again. |
| You are inside a fork | The new one starts from that fork's commits. `cd` to the main checkout unless you want to stack them. |
| A database, or files that a running process writes, are ignored by git | Stop it first, or `--skip <path>`. |
| The main checkout was never built | It works, but saves nothing. Build there first, then fork. |
| The repo has submodules | They are empty in the fork: `git submodule update --init`. |
| The disk can't share files | Heavy folders are left out. `--copy` copies them in full; check free space first. |

Several `shunt new` at once in one repo are fine.

## In the fork

- Python venvs are left out. Make a new one.
- `! cargo builds N units again` is expected: those crates carry the main checkout's path.
- Another build tool that writes full paths can still point at the main checkout. If output shows the main checkout's path, delete that build folder in the fork and build again.
- Two forks use the same ports and the same `.env`. Change the port in the fork before a second server starts.
- A stash belongs to the whole repository, so another fork can pop it. Commit instead.

## When `merge` refuses

| Message | State | Do |
|---|---|---|
| `conflicts with X in ...` | nothing changed | In the fork: `git merge X`, solve, test, commit, then merge again. |
| `files that aren't committed` | nothing changed | Commit them in the fork. |
| `local changes ... would be overwritten` | nothing changed | The main checkout has uncommitted work in the same files. It is the user's: report the files, don't stash or reset them. |
| `isn't on a branch`, `in the middle of a merge` | nothing changed | Report it. The user is doing something there. |
| `merged ..., but kept ...` | **merged**, fork still there | Handle it as a `done` that refused. |
| `the build of the main checkout failed` | **merged**, fork gone | Don't merge again. Fix the build in a new fork. |

If the repo merges by pull request, don't use `merge`. Push only when asked, and run `shunt done` after the pull request is in.

## When `done` refuses

`--force` destroys what the message names. Read it, look at it, and use `--force` only if the user agreed or you made that work in this task and know it is worthless.

| Message | Do |
|---|---|
| `files aren't committed` | `git -C <fork> status`. Commit, or show the user what they are. |
| `commits are on no other branch` | Pull first. shunt checks for squashes and rebases against local main. Compare with `git diff <main branch> <fork branch>` for the files it touched. If all of it is in, `--force` is right. shunt prints the last commit, so `git branch NAME <commit>` brings it back. |
| `running in it` | Wait for the named programs to finish. `--force` leaves them running. |
| `can't read running programs` | Check that lsof works on macOS or /proc is readable on Linux. |
| `.env differs from the main checkout` | Show which keys differ, not their values, and ask. |
| `locked working tree` | Someone locked it for a reason: `git worktree list --porcelain` shows it. Ask. |
| `containing submodules cannot be moved or removed` | Check `status` in the fork and in each submodule, for unpushed commits too, then `--force`. |
| `files that git ignores are only here` | Databases, renders, downloads made or changed in the fork. Move what is worth keeping to the main checkout. If a build makes them, `git config --add shunt.rebuilt NAME`; if not, `--force` once the rest is safe. |

**What they never mention:** files under `target`, `node_modules`, `dist`, `__pycache__`, `.next`, any folder with a `CACHEDIR.TAG`, and `*.log`. If the task put something worth keeping there, move it out first.

## Cleaning up

```sh
shunt ls --size          # ● holds work, ○ holds none, and what each would give back
shunt clean --dry-run    # then the same without --dry-run
shunt map > map.html     # a picture for the user. ls --json has the same facts
```

An empty `kept` means it can go. `alone` is zero if another branch holds the commits or their changes landed. `ahead` still counts the original commits missing from main.

`clean` keeps forks with no commits yet and forks with programs running in them. It recognises squashes and rebases, also with other edits in them, and keeps the fork when main undid the work or when in doubt. Use `shunt done <name>` for a new fork you no longer need. A fork you did not make may belong to a live session: check before you remove it (`lsof -a -d cwd | rg <fork>`).

## Moving an old worktree over

`OLD` is its folder, `B` its branch, `F` is `B` with each `/` as `-`. Run it in the main checkout, once no process works in `OLD`.

- **Clean, and nothing ignored worth keeping** (`git -C OLD status --short --ignored`). This frees the disk:

  ```sh
  git worktree remove OLD && shunt new B
  ```

- **Uncommitted work, or ignored files to keep.** This keeps every file and frees nothing:

  ```sh
  mkdir -p ../app.shunt && git worktree move OLD ../app.shunt/F
  ```

Then `git config branch.B.shunt "$(git merge-base HEAD B)"`, which lets `clean` see it and lets shunt delete the branch along with the fork. Leave it out for a branch that should stay. If `HEAD` already has all of `B`, `clean` says `it has no commits yet`; use `shunt done B`.

## Setting up a repo

```sh
git config shunt.build "<the command that builds everything people build>"
git config --add shunt.rebuilt <name>   # each other ignored file or folder that a build makes again
```

Build with the same command and flags in the main checkout and in the forks. Other flags or features make other artifacts, and then nothing is shared.
