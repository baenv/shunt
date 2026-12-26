# why shunt, why blood, why not something else

Checked on 26 December 2026 from each project's own README, docs and source. None of them was installed or run.

## why shunt

A worktree has two bad moments: the start, when it has no `node_modules`, no `target` and no `.env`, and the end, when
nobody knows if it can go. shunt is about both.

- **It starts built.** Ignored files come along as clones that keep their times, so cargo and make go on from there.
  Crates that carry the path of the old checkout are found and built again.
- **It can't be lost by accident.** shunt won't remove a worktree with files that aren't committed, commits on no other
  branch whose changes are missing from main, a program working there, a changed `.env`, or ignored files made only there. Plain git looks at the first of these only. Claude Code's
  docs say ignored files "don't count, so you can lose them at exit".
- **The size is true.** `du` counts a shared block in every fork. shunt says what comes back.

The app adds the one thing the command can't: it finds the worktrees in repos you forgot.

## why not something else

None of those three is new by itself. We didn't find all three in one tool, which isn't proof that there is none.

| Take this instead | when |
|---|---|
| [worktrunk](https://worktrunk.dev) | you want a mature command with many users, on Linux or Windows too. It clones ignored files as well. Its docs don't say it protects them at the end. |
| [lane](https://github.com/lukeed/lane), [parhel](https://github.com/myrk-kale/parhel) | you only want the quick start. parhel also mends old paths outside cargo, which shunt doesn't. |
| [git-cow](https://github.com/gabrielkoerich/git-cow) | you want its quick start and cleanup. it detects squash merges too. |
| [reap](https://github.com/johnmikel/reap) | you only want to clean up. It finds true sizes and changed env files, and sees programs that still run there. |
| [furl](https://github.com/punitm0/furl), WorkClean | you want a small native Mac app that frees disk, and nothing else. |
| Conductor, Nimbalyst, Sculptor | you want to run the agents and read their diffs in one place. shunt has no part in that, and works beside them. |
| pnpm's global store | your repo is all JavaScript. Then there's little left for shunt to share. |
| plain `git worktree` | nothing is ignored in your repo but small files. |

So: many agents, heavy builds, one Mac, and files you'd hate to lose. Outside that, take one of the others.

## why blood

- **The parts that delete say so.** A Blood function lists what it touches: `done_fork` needs `Process` and `Fs`, and
  the compiler holds it to that. The app's pages are a package with no capabilities at all, so code that draws can't reach
  the disk, git or the network. In most languages that's a promise. Here it's a build error.
- **One set of rules.** `ls`, the map, `clean` and the app all read the same `kept` reason. Only an empty reason means a fork can go.
- **The heart was there.** marrow already draws it in Blood, in one program of 3.6 MB without a browser in it. It isn't free: marrow's
  moving pages take 20% to 24% of one core while you work in them.
- **We want to.** We're learning what Blood is good for by shipping with it. That's a reason too, and it should be said.

What it costs: Blood is pre-alpha, and says it will change without care for old code. Its checker still lets some unsafe
programs through. The toolchain is pinned to 0.0.21, and the ui library to a fork of ours. Controls are drawn, not
Apple's, so they lack what a system control gives for free.

**Rust** would be the safer choice for the command: stable, with every library there is. **Swift** would be for the window:
real controls, better accessibility, simple to sign and ship. **Tauri or Electron** would get a window on three systems,
with a browser in each. If shunt had to be on a thousand computers next month, it would be Rust and Swift. It has to be right on one,
and small enough to read in an evening.
