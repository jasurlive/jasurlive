# Git time travel

## Nice way (keeps history)

```bash
git switch main                        # get back on a branch, genius
git revert --no-commit <commit>..HEAD  # undo your "great ideas"
git commit -m "back in time"           # pretend it was planned
git push                               # wow, no error
```

## Rude way (deletes history)

```bash
git switch main               # yes, again
git branch backup             # you will cry without this
git reset --hard <commit>     # bye bye, work
git push --force-with-lease   # hope you work alone
```

## Fix mistakes

```bash
git commit --amend            # typo? what typo
git reset --soft HEAD~1       # undo commit, keep the mess
git restore <file>            # delete your changes, forever
git restore --staged <file>   # un-add it, calm down
git reflog                    # find the work you "lost"
```

## Daily stuff

```bash
git stash                     # hide the mess
git stash pop                 # the mess is back
git switch -c <name>          # new branch, new problems
git switch -                  # go back, you got lost
git pull --rebase             # no ugly merge commits
git add -p                    # pick only the good parts, if any
```

## Look around

```bash
git log --oneline --graph --all  # pretty tree of regrets
git diff --staged                # read before commit, for once
git blame <file>                 # it was you
git log -S "text"                # who touched this? also you
```

## Move and clean

```bash
git cherry-pick <commit>      # steal one commit
git rm --cached <file>        # untrack .env, too late but ok
git clean -nd                 # see what would die
git clean -fd                 # now it is dead
git branch -d <name>          # merged, so let it go
```

## Big brain

```bash
git rebase -i HEAD~3               # make 3 bad commits look like 1 good
git bisect start                   # find who broke it (you)
git bisect bad                     # now: broken
git bisect good <commit>           # back then: worked, somehow
git bisect reset                   # done, go home
git worktree add ../<dir> <branch> # two branches, double the bugs
```
