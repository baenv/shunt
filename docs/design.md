# shunt app: design

Why it exists at all, and why in Blood: [why.md](why.md). How it decides what may go: [removal.md](removal.md).

## Approach

Three packages. The command at the root keeps every rule about what can be deleted. `view/` draws and holds the state
of the window, with no capabilities, so it can't touch a disk. `app/` stands between them: it finds repos, calls the
command's functions on threads of its own, and carries the results to the window.

```mermaid
flowchart LR
  subgraph app["app/ (threads)"]
    scan["finder"] --> mail
    reader["reader: open repo, every few seconds"] --> mail
    hands["hands: one deed at a time per repo"] --> mail
    mail["mail box"]
  end
  mail -->|"repos, facts, results"| view["view/ (draws, no capabilities)"]
  view -->|"orders: open, make, merge, remove"| mail
  scan & reader & hands --> shunt["shunt: forks.blood, git.blood, size.blood"]
  shunt --> git
```

## Files

- `forks.blood`: `open_repo_at(dir)` beside `open_repo()`. `done_at` and `merge_at` take a path, so the app can also
  act on a worktree shunt didn't make. Both use `take_away` for the last check and the move. Status reads use
  `--no-optional-locks`.
- `programs.blood` reads what every program has open, from lsof on macOS and /proc on Linux. `landed.blood` asks whether main has
  all of the branch's work, by letting git merge the two and comparing whole trees: [why so](removal.md).
- `view/`: `state.blood` (what the window knows, messages, orders), `vault.blood`, `repo.blood`, `panel.blood`,
  `heart.blood`, `ink.blood`, `fx.blood` (from marrow, MIT, trimmed), `sample.blood`, tests.
- `app/`: `find.blood` (walks the home folder), `work.blood` (threads), `main.blood` (window, `--text`, `--sample`),
  `sight.c` (who sees the window, from marrow).
- `shots/`: draws every state to a picture. `web/` and `page/`: the same window in a browser, on made-up repos, for the site.
- `install-app.sh`: builds `~/Applications/Shunt.app`.

## Data

The view has its own plain types, filled by `app/`:

- `Heart { path, name, into, trees: Vec<Tree>, state: Waiting | Read | Broken(why) }`
- `Tree { path, branch, ours, goes, why, busy, landed, dirty, files, alone, only, some, ahead, behind, last, subject, own: Option<u64> }`. `why` comes from
  `ForkFacts.kept`. `busy` names programs working there. `landed` means main took the changes under other commit names. The view never works that out itself.
- `Order`: what the window wants done, such as `Open`, `Weigh`, `Remove` with the print the person saw, `Sweep`.
- `News`: what the app has to tell, such as `Found`, `Read`, `Weighed`, `Removed`, `Refused` with why.

Both are in `view/state.blood`, each case with a line on what it means.

## Settling things with Claude

As marrow does it: the app runs `claude -p` with `--restricted`, reads its stream, and shows steps and answers in a box at the
foot. What differs is what Claude may do.

- `mend.blood` (the command's package): `snag` says what keeps a worktree from being merged. `scratch` makes a worktree at
  `../<repo>.shunt/.mend-ID` with main merged in and the conflicts left open. `land` commits it and moves the fork forward
  with `--ff-only`, so git itself refuses if the fork moved. `unland` is `git reset --keep`, only from the commit that landed.
- `app/crew.blood`: runs Claude for a question (reads the repo, changes nothing), for a conflict (writes in the scratch only)
  or for a commit message (no tools at all, it gets the diff). Two threads do that, so the hands stay free. `.env*` can't be
  read and `.git` can't be written, not even in the scratch: git would follow a changed `.git` file anywhere.
- `view/talk.blood`: the box, the requests and the buttons.
- `view/clean.blood`: the list that a request to clean up ends in.

A clean-up is one list and one press. On the first page Claude gets every worktree of every repo, as on a repo's own page, but
still no tools. It writes `[[clean PATH | remove or merge | WHY]]` for each that looks finished. Claude picks the rows, shunt says
what each would lose: all that `shunt clean` would keep is weighed first, and goes only with the print of what its row showed.
Ticked from the start is just what `shunt clean` would remove. Where a program runs no tick is possible. What came of each stands in
its row. Rejected: removing without a press, as Claude judges by names and dates, and a wrong guess there costs work.

Claude's words can hold lines such as `[[merge NAME]]`. Each becomes a button. Rejected: running them at once, as marrow
does with its own commands. There they move a window, here they would move `main`, and text in a repo could ask for it.
Rejected too: letting Claude run git in the fork. Then a stop halfway leaves a mess, and an agent may be at work there.

Files in the way are named by shunt, not by Claude, and the button carries exactly those names. Claude only words the commit.
Without Claude Code the commit gets a plain message, and the button is there all the same.

The answers take the height they need, up to what leaves the page 468 points. In a window lower than 700 they lie over the
foot of the page, which keeps its first 130 points and so its name. On the first page they begin where the hearts do, and the
column beside those, with what the whole Mac holds, stays free. A repo's page has no such column.

The refusal and "resolve" stay in the panel until nothing is in the way, so it never offers a merge that would be refused again.
One button at a time is solid red: the latest answer's when it goes on from here, else the panel's. Answers to a question are
all outlines, as Claude asked because it couldn't tell. The latest answer is on top, so that its buttons show without scrolling. The wheel over the answers
scrolls them only; over a heart or a row it moves the page, as each hands it on (Blood stops at the nearest `on_input`).

No hook runs in a scratch copy or when its result lands. A repo can keep hooks among its files, and Claude may have changed those.
Files Claude changed that had no conflict are named in the answer. The hooks of the repo run as ever when a person commits or merges.

## Decisions

- **Some worktrees can't be removed at all.** A locked one, one with another worktree in it, one with submodules, one where a
  rebase put changes aside: git keeps data in them that no question could name. The panel says why, and `--force` refuses too.
- **A worktree is moved aside before it's removed.** It's looked at once more in `.going-NAME`, where no program that knows the
  old path writes any more, and goes back if anything changed. Its branch is only deleted if it's still at the same commit.
- **Removal is decided at the moment of removal.** The button never trusts what is on screen. `Remove` runs the same
  checks as `shunt done`. A forced one carries the print `Weigh` made of what the person was shown, as lines: the commit, and the path,
  size and time of every file at risk, and every running program with its pid. Programs are checked again just before the move and in the new folder afterward. Any difference refuses it. Counts alone would miss an agent that writes on in a
  file already listed. Rejected: a plain `force: true`, which would delete a file an agent saved a second ago.
- **No list on disk.** Looking takes a few seconds and hearts come in as they are found. Rejected: a saved list, which goes
  stale, and a watcher on the whole home folder, which costs all day for a page seen a minute.
- **Read, don't watch, the open repo.** One pass takes 0.5 to 0.8 s for five big worktrees, and starts again some seconds
  after the last one ended, only while the window is seen. Sizes, at 2 s, are measured when the repo opens and after a deed.
- **One heart, not two.** The heart that grows is the one that was clicked, drawn at sizes in between. While it moves it is
  drawn in fewer steps of light, as its dots have to be worked out for each size.
- **Buttons, not dragging.** A drop dragged into the heart would be a lovely merge and a dreadful slip.
- **Folders macOS asks about come last, other disks not at all.** A permission dialog stops the thread that meets it, and
  a network folder can hang one. So hearts from everywhere else are there first. Rejected: asking for full disk access.
- **The hands read the repos.** The threads that carry out orders read found repos when there is no order, so a press
  never waits behind a long queue of repos.
- **The app doesn't run `shunt.build`.** After a merge it says so. A build of minutes with its output unseen belongs in a
  terminal.
- **A new folder counts as its files.** git prints one line for it, and the question then said 2 files where many would go.
- **One rule for "can go".** `ls`, the map, `clean` and the app use `held_at` and one list of programs read alongside git. An empty `kept` means it can go. A squash or rebase can leave it ahead with no work at risk. Rejected: "holds nothing", as it
  promised to remove a fork made a minute ago, which the command would keep.
- **An opening page, as looking takes some 7 s.** It's marrow's, with a drop that lands in the name. Rejected: a fixed length,
  which would hold up someone whose repos are read already.
- **A vein shows that Claude is at work.** How long it takes isn't known, so it fills by steps and slows near the end, and is
  only full when the answer is there. The line it replaces was drawn at every third frame and jumped back, which looked like a stutter.
- **What moves goes by the clock.** A page takes some 10 ms to draw, and on a busy Mac far more. Counting frames made blood
  stand still when one came late. At most 8 are made up for at once.
- **In a low window the buttons go first.** Then why it was refused, then the numbers, then the path. What has no room for all
  of itself isn't drawn.
- **Red is for work, solid red buttons are for making.** Removing is an outline, at the far side.
