# working on shunt

shunt is a [Blood](https://blood-lang.org) package, built with 0.0.21. `blood guide` has the language, `blood guide std` the library.

```sh
brew install gitleaks
git config core.hooksPath .githooks    # once per clone
blood pkg fetch
blood check && blood test
blood build shunt.main -o shunt && ./test.sh
```

- `./test.sh` drives the built program on throwaway repos. `./test.sh FOLDER` does it on the disk that holds FOLDER.
- `page.blood` is made from `map.html` and `fonts/`. edit those, then run `./embed.sh`.
- `sh page/build.sh` builds the site into `out/site`.

## what the hooks do

- **commit.** gitleaks reads what is staged. `.githooks/guard` stops private files, home folders and personal mail addresses.
- **message.** no session links or co-author lines of a tool.
- **push.** gitleaks reads all commits, the guard reads all files, and `blood check` runs.

GitHub runs the same again, and the tests on Linux and macOS. if a hook stops you, take out what it names. with `--no-verify` GitHub finds it, and by then the secret is out.
