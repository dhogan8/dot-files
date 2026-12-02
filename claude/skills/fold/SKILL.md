---
name: fold
description: Fold uncommitted review fixes into their commits, check each commit, and push with a lease.
disable-model-invocation: true
---

Fold the uncommitted review fixes into the commits they belong to.

Arguments: $ARGUMENTS

- No argument: rebase in place, from the parent of the oldest target commit.
- `main`: run `git fetch origin main`, then rebase onto `origin/main`.

## 1. Check the start state

- `git branch --show-current` must print the branch name.
- `git status` must show no rebase in progress. In a worktree, `.git` is a
  file, so do not test for `.git/rebase-merge`.
- If a human reviewed a target commit, stop. A submitted review or a commit
  comment counts. A reviewed commit gets new commits on top, not fixups.

## 2. Make the fixup commits

1. Run `git log --oneline` for the branch now. Hashes from earlier in the
   session can be stale.
2. Map each changed hunk to its target commit by subject. If a hunk has no
   clear target, ask.
3. Stage each group, then run `git commit --fixup=<target>`. `git add -p` is
   interactive, so stage part of a file with `git apply --cached <patch>`.

## 3. Make a backup branch

Run `git branch --list 'backup/<name>*'`. Then run
`git branch backup/<name>-<YYYY-MM-DD>` without `-f`. If the name exists, add a
suffix.

## 4. Rebase with a check on each commit

1. Write the check to `$(git rev-parse --absolute-git-dir)/fold-check.sh`.
   `--exec` refuses a multi-line command. The check runs the lint and tests
   from the repo CLAUDE.md for the files that the commit changes. In
   mm_website, run `precious lint -d HEAD~1` and `go test` for the changed Go
   packages. If the branch deletes TS or JS code, add `pnpm exec knip`.
2. Run
   `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --exec <script> <base>`.
   Git 2.43 applies `--autosquash` only with `-i`. Do not pass `--update-refs`,
   because it moves the backup branch.
3. Do not filter the rebase output through `grep`. Read `git status` to see
   where the rebase stopped.
4. If a conflict occurs, stop. Explain the resolution and wait before you apply
   it.
5. If the check fails on a commit, run the check by hand. A failed exec step
   does not run again on `--continue`. Fix the commit with
   `git commit --amend`, then run `git rebase --continue`.
6. Never run `git rebase --quit`. It leaves HEAD detached.
7. Delete `fold-check.sh` after the rebase.

## 5. Verify

- `git rev-parse <branch>` must equal `git rev-parse HEAD`.
- The branch must have one fewer commit for each fixup.
- Without `main`, `git diff backup/<name>-<date> HEAD` must be empty. With
  `main`, show `git range-diff` against the backup.
- If the branch changes UI, build the web assets and run the affected
  Playwright specs once. Do not run them on each commit.

Report the commit list, the check results, and the backup name. Then stop. Push
only when the user says "push".

## 6. Push

1. If the branch is not on `origin`, run `git push -u origin <branch>` and skip
   to step 4.
2. Run `git ls-remote origin refs/heads/<branch>`. The result must equal
   `git rev-parse origin/<branch>`. If it does not, another push happened. Stop
   and tell the user. Do not fetch the branch first, because a fetch moves
   `origin/<branch>` and defeats the lease.
3. Run
   `git push --force-with-lease=<branch>:$(git rev-parse origin/<branch>) origin <branch>`.
   Never type a SHA by hand.
4. Run `git ls-remote origin refs/heads/<branch>` again. The result must equal
   `git rev-parse HEAD`.
