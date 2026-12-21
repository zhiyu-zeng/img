---
title: 【GitHub】Highlights from Git 2.98
source: https://blog.github.com/open-source/git/highlights-from-git-2-98/
source_host: blog.github.com
clip_date: 2026-12-22T04:21:00+08:00
trace_id: 23fa6f27-5c3e-49b3-9ecd-6d1d2f662e7c
content_hash: 7e7c4f3c37b5e9ad8eb1bb3eb322011fc90f1cf82cb89bc5de131e35230d7f9f
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-8180-a834-c737407b595f
ioc: null
---

The open source Git project just [released Git 2.98](https://lore.kernel.org/git/xmqqa4lya7or.fsf@gitster.g/). The release includes 707 non-merge commits and credits 161 contributors. We last caught up with you when [Git 2.56 was released](https://blog.github.com/open-source/git/highlights-from-git-2-56/). If that looks like a lot of releases to catch up on, don't worry: after the [2.56.1 maintenance release](https://lore.kernel.org/git/xmqqh5hosgw5.fsf@gitster.g/), the next feature release is 2.98. The project skipped the intervening version numbers on purpose.

## Why 2.98?

Jumping from 2.56.1 to 2.98.0 is intended to be a signal that Git 3.0 is approaching. The major version number bump to 3.0 will include a number of significant changes that may require action or awareness from users. At a minimum, some are [breaking changes](https://github.com/git/git/blob/v2.98.0/Documentation/BreakingChanges.adoc#git-30) for third-party tools based on Git, such as making [SHA-256](https://blog.github.com/changelog/2026-12-03-sha-256-git-repositories-are-now-in-public-preview/) the default for object IDs in new repositories, making reftable the default for storing branches and tags and other references in newly created repositories, and requiring Rust to build Git from source. The plan as it currently stands is this:

-   Today's release of v2.98.0 is a regular feature release.
-   The next release, v2.99.0, will also be a regular feature release.
-   The release after that will be a bug-fix release that comes in two flavors:
    -   v3.0.0 will include all bug fixes since v2.99.0 *and* will change the defaults that merit the major version number change.
    -   v2.99.1 will include the same bug fixes but will not change the defaults.
-   From that point, Git releases will continue with normal releases on the v3.x line, while some maintenance releases may apply to v2.99.\*.

If you maintain tooling that assumes SHA-1 or reads refs directly from disk, you can test against SHA-256 and reftable today. If you build Git from source, check whether your build environments have a Rust toolchain. [The timing isn't set in stone](https://lore.kernel.org/git/xmqqy0cq37ql.fsf@gitster.g/), but it is hardening.

## Faster pushes into large repositories

Before a server accepts your push, it checks that the data it received is complete: every commit, directory, and file reachable from the branches you're updating must exist on its end. Clients might send truncated or wrong data, whether deliberately or not, and updating a ref to point at history with missing objects would leave the repository corrupt. Your own `git fetch` runs the same *connectivity check* in the other direction.

Historically, that check worked like `git rev-list --objects <new tips> --not <existing refs>`. To learn which objects it could skip, Git first marked everything in the existing commits at the edge of the new history as already present. That meant reading the **entire** directory tree of those commits. In a repository with hundreds of thousands of files, a one-commit push touching two files still meant reading every directory in its parent commit. The cost scaled with the size of the repository, not the size of the push.

Git 2.98 adds an alternative contributed by Kristofer Karlsson, selected with the new `transfer.connectivityCheck` setting, which applies to both fetches and pushes. In `incremental` mode, Git visits the incoming commits from oldest to newest and compares each commit's top-level tree with its parents' trees. It descends only into entries whose object IDs differ, so an unchanged subdirectory, however large, costs a single comparison. Git then checks that it has every object those changed entries point to. The project's new [technical document](https://github.com/git/git/blob/v2.98.0/Documentation/technical/connectivity-check.adoc) walks through both algorithms in more detail.

The tradeoff is that the incremental check examines each incoming commit on its own, so a large batch of commits can make it slower than the existing check. The `auto` mode picks between the two: it currently uses the incremental check for up to 1,000 incoming commits, or a cutoff you choose with `auto=<n>`, and falls back to the full check otherwise. Clones, pushes into empty repositories, and fetches that set a new shallow boundary (with `--depth`, `--deepen`, and similar options) always use the full check. The default is still `full`; to opt in on a server (or client), run:

```bash
git config transfer.connectivityCheck auto
```

On a synthetic repository with 200,000 files spread across 200 directories, pushing a one-file change into a local bare copy took 68 to 72 ms end to end with `full` and 19 to 20 ms with `incremental` (three runs each, Git 2.98.0-rc1). That workload favors the incremental check because most of the tree is unchanged. GitHub's measurements show what it does for real repositories.

We've already deployed these patches on GitHub, in `auto` mode, as part of our own Git build. For eleven large monorepos, the CPU spent on connectivity checks fell by 68% to 98%, and because the check sits directly in the push path, the median time our servers spent handling a push to several of them dropped by 1.5 to 3.3 seconds. Across all of GitHub, the 95th-percentile check time fell from 147 ms to 58 ms.

[Source](https://github.com/git/git/compare/6de20f6092dc...656be5948a95)

The next section covers a related fix from Kristofer that removes another source of wasted work from the same check on every push.

## Faster reads, fetches, and pushes with shared object storage

Git lets one repository borrow objects from another. List another repository's object directory in `objects/info/alternates`, and Git treats the objects there as its own. That's how `git clone --reference` and `git clone --shared` avoid copying history, how CI systems share one large clone among many short-lived jobs, and how hosting services can [store forks without copying their data](https://blog.github.com/news-insights/repo-deletion-for-everyone/). Git can also use the alternate's *refs* as hints. The commits they point to, and everything those commits reach, are assumed to be present.

Git 2.98 includes three fixes that make that borrowing cheaper, reported or written by people running Git at Atlassian, GitLab, and Spotify.

**Reading objects.** Git stores objects either individually, as *loose* files, or bundled together in *packfiles*. Checking the packs is cheap, but looking for a loose object costs a filesystem lookup (a `stat()` call), even when the object turns out to live in a pack elsewhere. Through Git 2.52, an object lookup checked the packfiles of every object directory before falling back to loose objects. An internal storage refactor changed Git 2.53 to check one directory at a time, packs and then loose objects. A repository whose objects mostly live in an alternate's packs paid for an extra `stat()` on nearly every lookup. After Wolfgang Kritzinger reported the slowdown, Patrick Steinhardt restored the packs-first order. In his benchmark, which reads every commit of git.git from an otherwise empty repository through an alternate, `git cat-file --batch-check --unordered` ran 1.89 times as fast (95 ms instead of 179 ms).

**Shallow fetches.** After a fetch, Git runs the connectivity check from the previous section and stops at history it already has, including history reachable from an alternate's refs. A fetch that sets a new shallow boundary, such as `git fetch --depth=1`, can't stop at the repository's existing refs: it needs to walk the new history all the way down to that boundary. For years, the way Git dropped those stopping points also turned the alternate's refs into starting points, so the check walked the alternate's entire history. Igor Wiedler at GitLab found this in CI runners that share one large clone among jobs. With a 7-million-object alternate, `git fetch --depth 1` received an empty pack in under a second and then spent 227 seconds checking connectivity. With the fix, the same check finishes immediately. Git also now ignores the refs of an alternate that is itself shallow or grafted, because the history behind them may be missing; before, a fetch could succeed and leave a later `git log` failing with `Could not read`.

**Pushes.** When a server receives a push, it keeps the incoming objects in a temporary quarantine directory until its connectivity check and `pre-receive` hook have accepted them, and the repository's own object directory serves as an alternate for that quarantine. As a result, the push's connectivity check listed every one of the repository's refs a second time as alternate refs, including the refs hidden with `receive.hideRefs` that the check is configured to skip. Kristofer Karlsson, whose incremental check is described above, taught Git to stop treating a repository's own refs as alternate refs. In his performance test, pushing one commit into a repository with about 200,000 hidden refs went from 0.29 to 0.10 seconds, and pushing into a copy with the same refs visible went from 1.20 to 1.00 seconds.

[Object reads source](https://github.com/git/git/commit/a5a82a0a20ebd338f439f65c2e61507dee0821ae) | [Shallow fetch source](https://github.com/git/git/compare/e9019fcafe00...c741c37a4a8e) | [Push quarantine source](https://github.com/git/git/commit/4d5667d558613b0204eb8e7c40e2906cd5c96b8f)

## The tip of the iceberg...

-   **Squash a range without a rebase to-do list.** The experimental [`git history`](https://github.com/git/git/blob/v2.98.0/Documentation/git-history.adoc) command, [introduced in Git 2.54](https://blog.github.com/open-source/git/highlights-from-git-2-54/#rewrite-history-with-git-history) as a simpler way to make targeted edits such as rewording or splitting a commit, has a new `squash` subcommand that folds a range of commits, given as `base..tip`, into one and replays any later commits on top. For example, `git history squash HEAD~3..HEAD~1` combines `HEAD~2` and `HEAD~1`, keeping the oldest commit's authorship and the newest one's snapshot. Unlike interactive rebase, it can't yet replay merges and aborts rather than stopping to let you resolve conflicts. By default it also moves other local branches built on the range's tip; if a branch splits off inside the range, it refuses instead. Use `--update-refs=head` to rewrite only your current branch, or `--dry-run` to preview the ref updates. If your upstream has moved past the fork point, use the actual common ancestor as the base: an advanced upstream name can [produce an empty-range error](https://lore.kernel.org/git/CALnO6CCOyVX_Setv4fy3sUnccQn889dHhUa=NyoOLyXbe768XA@mail.gmail.com/). `git history` also now honors `commit.gpgSign` and accepts `--gpg-sign` and `--no-gpg-sign`. [Squash source](https://github.com/git/git/compare/b8242b093d9e...991dbca43e3c) | [Signing source](https://github.com/git/git/compare/c46c1e37724f...1c0cec6657bf)
    
-   **`git status` suggests `git merge --continue`.** After you resolve conflicts, you finish `git rebase`, `git cherry-pick`, and `git revert` with `--continue`. `git merge --continue` has existed since Git 2.12, but `git status` still told you to finish a conflicted merge with `git commit`. Julia Evans [noticed the inconsistency](https://lore.kernel.org/git/623cdf71-8076-4967-aff1-3ebeb57d1e3a@app.fastmail.com/) while writing Git's new merge-conflicts guide (see the next item), and [fixed it](https://lore.kernel.org/git/pull.2249.git.1791291762665.gitgitgadget@gmail.com/). `git commit` still works. [Source](https://github.com/git/git/commit/b6d18b5d68a0c8682b53c5e18d9c58421356e2c7)
    
-   **Recreate a conflict without losing the labels.** If you undo your work on an unresolved path with `git checkout -m -- <path>`, Git now restores the original labels when it has recorded them, rather than replacing branch names with generic labels. If you're still getting comfortable with conflicts, Julia Evans's new [`gitmergeconflicts` guide](https://github.com/git/git/blob/v2.98.0/Documentation/gitmergeconflicts.adoc) walks through reading and resolving them. [Source](https://github.com/git/git/commit/d5f4e42f02214b5d5af23578a4ad8de66427840d)
    
-   **Blame looks past formatting commits without extra setup.** Since [Git 2.23](https://github.com/git/git/commit/ae3f36dea16e51041c56ba9ed6b38380c8421816), you could give `git blame` a list of commits to look past, such as a mass reformatting, but each contributor had to pass `--ignore-revs-file` or set `blame.ignoreRevsFile`. Git 2.98 reads `.git-blame-ignore-revs` automatically from the root of your working tree, or from `HEAD` in a bare repository. That's the same file GitHub's blame view has [honored since 2022](https://blog.github.com/changelog/2022-03-24-ignore-commits-in-the-blame-view-beta/), so repositories that already have one can now use that ignore list locally without any per-clone setup. One caveat: the file must list full commit IDs. An abbreviated or otherwise invalid entry makes ordinary `git blame` commands fail; fix the file, or bypass it with `--no-ignore-revs-file`, which also shows the raw attribution. [Source](https://github.com/git/git/compare/6de20f6092dc...52890fcfd41d)
    
-   **`git log --follow` is fast again.** Our [Git 2.56 article](https://blog.github.com/open-source/git/highlights-from-git-2-56/) described a change that lets `--follow` track a path separately through each parent of a merge. That turned out to be expensive: following one file in linux.git with `git log --stat --follow` went from about 28 seconds to 6 minutes 43 seconds. In Git 2.98, plain `--follow` goes back to its earlier behavior, and per-parent tracking is available with `--follow=merges` or the `log.follow=merges` setting. [Source](https://github.com/git/git/commit/1f8ddba9df4236540ac2ec35bf47f17f028f1f16)
    
-   **Reflog entries expire on schedule again.** By default, Git keeps reflog entries for 90 days, or 30 days for commits no longer reachable from the ref. Starting in Git 2.50, the two defaults were accidentally swapped, so `git gc` could expire entries for reachable commits after only 30 days. Git 2.98 puts the documented defaults back. If you set `gc.reflogExpire` and `gc.reflogExpireUnreachable` yourself, you weren't affected. [Source](https://github.com/git/git/commit/60cf5005515d6df30bfc3c1dd13475e13b12f445)
    
-   **Less index contention from `git status`.** Status can refresh cached filesystem information in the index so subsequent commands have less work to do. It used to hold the index lock while inspecting the working tree, getting in the way of commands such as `git add`. Now it takes the lock only when it's ready to write and checks that it won't overwrite an index another process has updated. And if another process does hold the lock, `git rebase` now skips an optional cache-tree write instead of dying in the middle of a pick and leaving the rebase unable to continue. [Source](https://github.com/git/git/compare/7e34d8174dcd...a644ad5f34d9) | [Rebase fix](https://github.com/git/git/commit/440b7035bbe0ce9a5b65722da288e82e8ef415ef)
    
-   **Update the commit-graph without starting from every ref.** With `fetch.writeCommitGraph` enabled, Git refreshes the [commit-graph](https://github.com/git/git/blob/v2.98.0/Documentation/git-commit-graph.adoc) after each fetch, using a [chain of graph files](https://blog.github.com/open-source/git/highlights-from-git-2-24/) to avoid rewriting the whole thing. But it started each refresh by scanning every ref in the repository, even if the fetch moved only one of them. Now a single-remote fetch with an existing graph seeds the write from just the updated refs, and skips the write entirely when nothing changed. In [Kristofer Karlsson's benchmark](https://github.com/git/git/commit/cef2d8c4cbca930c4f57e81739fe1663be7ab18d) on a copy of git.git with about 206,000 refs, the median graph-write step for a one-ref update fell from 357 ms to 9.3 ms. Those numbers cover just that step, not the whole fetch. Creating the first graph and the multi-remote fetch path still scan every ref, and the setting remains off by default. [Source](https://github.com/git/git/compare/a018953688f1...cef2d8c4cbca)
    
-   **Faster pushes with many refspecs.** Jon Simons replaced linear scans in `git push` 's client-side refspec matching with hash lookups. [In his benchmark](https://lore.kernel.org/git/20261014031347.50433-1-jon@jonsimons.org/), a dry-run push of 100 branch deletions to a server advertising 100,000 refs went from 2.5 seconds to 0.15 seconds from an empty client, and from 6.6 seconds to 0.18 seconds from a mirror; with `--force-with-lease` added to each refspec, the same pushes went from 4.8 and 8.9 seconds to under 0.2 seconds. One side effect: a source written as `./refs/heads/foo` no longer matches `refs/heads/foo`. [Source](https://github.com/git/git/compare/6de20f6092dc...f2a40562e69d)
    
-   **Nanosecond timestamps without recompiling.** Git compares file timestamps with those recorded in the index to decide which files it needs to look at more closely. Comparing nanoseconds instead of whole seconds can save some of that work, but it was a build-time option that most builds left off. The new `core.useNanosec` setting turns it on at runtime. It remains off by default because the timestamps the kernel keeps in memory must match the precision stored on disk. Older Linux kernels and some filesystems didn't, which could make files look modified after an inode was evicted from the cache; common filesystems such as ext4 and XFS are known to work. See the [racy Git documentation](https://github.com/git/git/blob/v2.98.0/Documentation/technical/racy-git.adoc) for details. [Source](https://github.com/git/git/commit/3a21fe8cf9cbc3a2ffb019d33d46626a3b9d4bf0)
    
-   **Reftable tables are synced in full.** If you set `core.fsync` to include references, Git syncs each new reftable table to disk before publishing it. But the table's footer was written after that sync, so a crash at the wrong moment could leave a published table without its footer. Git then acted as if the repository had no refs at all, and a subsequent `git gc --prune=now` could delete every object. Git 2.98 writes the footer before syncing. That matters more as [reftable heads toward becoming the default](https://github.com/git/git/blob/v2.98.0/Documentation/BreakingChanges.adoc#git-30) in Git 3.0. [Source](https://github.com/git/git/commit/80221fed8014969a414e0ee003587b69223c551a)
    
-   **See where a branch would be pushed.** `@{p}` is now short for `@{push}`, much like `@{u}` is short for `@{upstream}`. And if you fetch from the main project but push to your fork, `@{push}` now agrees with `git push` under `push.default=simple`: it resolves to the corresponding same-named branch on the push remote instead of failing, provided you have its remote-tracking ref. Run `git rev-parse --symbolic-full-name @{p}` to see which remote-tracking ref that is. [Alias source](https://github.com/git/git/commit/72c41c3ee0bc8f0e12f21f0c55bd9d07d19f75f6) | [Push resolution source](https://github.com/git/git/commit/eb26c3a044b0a31d4082fefaffea335d3f8551a3)
    
-   **Share a Git config across machines without sharing every setting.** `includeIf` can now match the machine's hostname with a glob, so you can keep a shared `.gitconfig` and load extra settings only on particular machines:
    
    ```
    [includeIf "hostname:work-*"]
        path = ~/.gitconfig-work
    ```
    
    Run `git var GIT_HOSTNAME` to see the name Git will match; depending on your system it may be a short name or a fully qualified one. [Source](https://github.com/git/git/compare/6de20f6092dc...199f1a41b700)
    
-   **Turn off one hook event completely.** Git 2.55 added `hook.<event>.enabled`, but setting it to `false` disabled only the hooks defined in configuration; a traditional script in your hooks directory still ran. Now it covers both, so `git config hook.pre-commit.enabled false` stops every pre-commit hook in that repository. Until now, the closest option was `core.hooksPath=/dev/null`, which turns off the hooks directory for every event at once. [Source](https://github.com/git/git/commit/c3764d15e61ab622628b94fec204bc2acfb8aee2)
    
-   **Find out which hash an empty remote uses.** `git ls-remote` shows object IDs when a remote has refs to list. But you can't infer the format from IDs that aren't there. `--show-object-format` asks Git to report what it learned during the handshake instead:
    
    ```bash
    $ git init -q --bare --object-format=sha256 empty.git
    $ git ls-remote --show-object-format ./empty.git
    object-format: sha256
    ```
    
    [Source](https://github.com/git/git/commit/c4d06b44a876f1b59804db5c8e8ed71350f735bc)
    

## ...the rest of the iceberg

That's just a sample of what's new. For more, check out the release notes for [Git 2.98](https://github.com/git/git/blob/v2.98.0/Documentation/RelNotes/2.98.0.adoc) and [Git 2.56.1](https://github.com/git/git/blob/v2.56.1/Documentation/RelNotes/2.56.1.adoc), or browse the [release notes archive](https://github.com/git/git/tree/master/Documentation/RelNotes).

The post [Highlights from Git 2.98](https://blog.github.com/open-source/git/highlights-from-git-2-98/) appeared first on [The GitHub Blog](https://blog.github.com/).
