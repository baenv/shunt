# How shunt decides what may go

shunt never deletes work, and "can go" means one thing in the command, the map and the app. A fork stays while a program
works in it, and one that was squashed or rebased into main is seen as merged, unless main undid it later.

- **Programs**: macOS `lsof -w -n -P` with field output (`+c0 -F`: pid, parent, command, name), `LC_ALL` set to a
  UTF-8 locale, and lsof's escapes decoded. Every open file counts, so also a program's own code. Linux: `cwd`, `exe`, `fd`
  and `stat` in `/proc/PID`. lsof exits 1 for harmless reasons; what
  counts is whether it gave a sane list (shunt itself must be in it). One value, `Programs`, is read once and handed
  down. VS Code keeps `workspaceStorage/ID/state.vscdb` open for each window, and `workspace.json` next to it names the
  folder, or a `.code-workspace` that lists several. Links are resolved. Neither system shows another user's open files, so for those `ps` gives the command line. What stays unseen: such
  a program that doesn't name the path, a container that mounts the fork, and an editor of another make with no file open.
  Git's file watcher, `git fsmonitor--daemon run`, doesn't count. It holds no work and runs for as long as the fork is
  there. `core.fsmonitor` starts one, and so does Claude Code. On macOS it has the fork open, and ends when the fork goes.
  On Linux it has none of its files open, and git may leave it running afterwards.
- **One rule**: `held_at` judges, for everybody. `ls`, `map`, `clean` and the app read `kept`.
- **Ignored files**: one is the untouched clone if it has the time and size of the main checkout's. If main wrote its own since,
  the fork's must be older than the fork and than main's, and its ctime must lie between the making of the worktree and
  `shunt-filled`, which `new` writes last in git's folder for the worktree. The time alone isn't enough: `mv`, `cp -p` and
  archives keep it. An upper bound alone isn't either: files in a folder that is moved in keep their ctime. A worktree without
  `shunt-filled` keeps such files.
- **Landed**, asked only if the head isn't an ancestor of main's. Git's own `merge-tree` answers, which touches no file.
  No change between the merge base and the head means not landed, and so do several merge bases.
  Git guesses renames by likeness, and can take a config for its copy. So all of the work is there only if the merge
  changes nothing both without that guess and with it: a file the branch deleted and main moved and edited needs the
  guess. "Without" still follows a file that moved byte for byte (`-Xfind-renames=100%`), which is safe, as such a file
  has none of the work. Git 2.43 ignores both `-Xno-renames` and `merge.renames=false`.
  1. Merging the head into main is clean and gives main's own tree: main has it all, landed.
  2. The same where main wins every conflict (`-X ours`) gives another tree: main misses some, not landed, unless one
     of the files is gone from main and may have moved. Most forks end here, after two merges.
  3. Else both changed the same places. Take the commits on main's own line (first parents, merges too) that touch
     the files. With 200 or more, not landed: a revert's target could be further back. Only one that has the longest line the branch adds can have it all, so
     one `git grep` picks those, and a merge as in 1 tries the 20 oldest and 20 newest. The newest that has it all is C. No
     C: not landed.
  4. A later message that says revert and names C or a commit before it, by id or by title, means not landed.
     From C on the files are followed under new names. A file moved if one commit took it away and brought one with the
     same bytes, and no other file could be meant. Gone in any other way, or back under a name it had, means not landed.
  5. Then every patch after C is read, line by line, as a merge can't tell an edit from an undo in one place. Not landed if
     a line that the branch removed is back, or one with a word in it that main lost in these files before C; if a change
     leaves fewer lines where the branch, or an edit of its lines, had put some; or if a file was made, deleted or got
     another mode. The patches written backwards count too: git can write a swap undone with the other line.
     What main lost counts in its own file, unless one moved. What the branch removed or added counts in any. A blank line or a
     bracket counts only in a change without words or one that replaces the work, else most forks of a busy repo would stay.
     Of 24 commits from four real repos, taken as squashed forks, 12 can still go. In the others main later removed some
     of the same lines, which looks like an undo.
     Known gaps, as closing them would keep nearly every fork: a line that main moved to a file the branch never touched
     and dropped there, and main's own order put back after an edit, where both had added the same line.
  Nor is it landed if a file that the branch deleted is in main under another name, byte for byte.

  Attributes are switched off (`--attr-source` of the empty tree, `core.attributesFile`), and the default driver has a name
  nobody can know, so no merge driver can throw work away. If `info/attributes` has merge rules, or git is too old for
  this, only this counts: main has the branch's own version of every file now. Any other git error means not landed.
  Rejected, each after a proven loss: `git cherry` and `patch-id`, as they skip whitespace; the text of patches to find C,
  as the same edit in another of several equal blocks looks the same; looking for a commit that is exactly the squash, as an
  undo by hand went unseen; git's rename detection, which followed a sample file while the real one was
  reverted; `-X ours` as the only proof that nothing was undone, as main's side of a conflict hides it.
  Rejected for its cost: merging into each commit without the search first, 16 s and 700 MB of loose objects for 8 forks.
- `merge` skips the merge only for an ancestor or when main has it all now. Else it merges, which can't lose anything. If that conflicts
  and the branch landed before, it says that main took the changes before, and to use `shunt done NAME`.
- `alone` is 0 for a landed branch, since nothing would be lost. `Gone` still gives the way back.

## Not here

Ending programs, a way back after `--force`, asking GitHub, comparing with `origin/main` (pull first).
