---
title: Inside the DPRK's Overlord campaign
source: https://research.veryserious.systems/inside-the-dprks-overlord-campaign/
source_host: research.veryserious.systems
clip_date: 2026-12-24T11:00:27+08:00
trace_id: 9097eba4-06ef-4bb8-878b-10ac7402b2ec
content_hash: 55b0197242b34fc4db07270bf7fd7e465c11135b311cba3d553391f1f8fba0bd
status: synced
tags: []
series: null
feed_source: Very Serious·威胁研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 14
  succeeded: 14
  failed_urls: []
notion_page_id: 44075244-d011-816f-80ff-f25e42be592f
ioc:
  cves: []
  cwes: []
  hashes:
    - 2aa850469fa1ff2e2efe8eebdf1e085e4d11212a
    - 2c09fce2856bcd92b8afea424da0f9daa67bf2d22ceb625af60deaabd3d0573d
    - 2dffc532a189098098b7706ffa11512e25bd93c63a31c1b96c013959c38958ff
    - 3a30d0d7ca9f877fb1be33929a8a34f887fe5702
    - 61412c992ff0aac0ce629ebff224a198dda59ed878ebea03f2d51b14f9eaf100
    - 673f31143b0b26b219405a2f718b4478811e0e70
    - 7f287aa27edecd135400060c3581bcbcf6320b53bb23da4f1bc0421bfd2c239c
    - 9ed87c0c7b5f161c89db82af53e5adb5b77c129c
    - a68d2c9b2ad9d857b09dcb30a578ac1de6487061
    - c26b0568c89264413375c3c58f36ac2a9a779d9e
    - c7b8b06dc41b9f9172375de622627bcc37b7c972a3ec6a371f5e2e56e575f79e
    - cd6008512161a4634af3ee2c8e62ea7838165a9b46cdb0e0ea70f8d2aaa7436e
    - ceb455875c320a764fa6ac102674f161509d3394
    - de1169ec320dc12bce509273c03bd6a745ef9645
    - eabf4d93f660e5a837c80cc8a73d554db2ecf3ec
    - f8830218b5d70d068cca19a45df261a8cf19f30d
  domains: []
  tools: []
  techniques: []
---

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/004591fbbfdbeb04.png)

Since early November, I've been tracking this campaign, originally reported as a GitHub repo compromise spreading the "OverLord" stealer by SafeDep.

A month later, I've been able to uncover much of this campaign, its infrastructure, its victim profile, and how it relates back to other offensive actions the DPRK is taking against developers, and against the open source infrastructure that powers much of software development today.

So we'd best get started.

## It starts with a forged commit

It starts with nanxiaobei/antd-img-crop, a small, albeit popular React image-crop component. 500 stars, a real maintainer, and this commit.

![Inside the DPRK's Overlord campaign](https://research.veryserious.systems/content/images/2026/12/01_forged_commit.png)

Commit 2aa8504: the forged version bump, the prebuild hook, and the loader diff in one frame

A version bump, and a prebuild script. At this point we know that's all it takes to execute a supply chain attack, so it's the next logical place to look. All you need to know for now is that the script grabs one of two payloads from `icagllmbt.space` depending on the victim's OS. So we have a URL and two payloads, and we'll get to those, but let's look at this commit a little bit more.

If we go back in time a little, version 4.30.0 was already published in mid-March, more than seven months before the malicious commit. The real commit is still there, identical to the forged one except for `scripts/prebuild.js` and the line in `package.json` that runs it.

![Inside the DPRK's Overlord campaign](https://research.veryserious.systems/content/images/2026/12/02_real_commit.png)

The real 4.30.0 commit, still fetchable by SHA: identical metadata, no hook

GitHub lets an account set whatever author, committer and date it wants onto a commit, but the activity log still records which authenticated account pushed, and when. And the log tells us `main` was force-pushed onto the forged commit on October 31st.

Which tells us nanxiaobei's GitHub account is compromised, and a real maintainer is being used as a victim to spread malware. And not for the first time. The same trick was used on another repo owned by the same account, nanxiaobei/hugo-paper, back in August. There the forger copied a GitHub-signed merge commit, which makes the comparison easy to see:

![Inside the DPRK's Overlord campaign](https://research.veryserious.systems/content/images/2026/12/07_hugo_real_signed.png)

The real merge: Verified badge, two parents

![Inside the DPRK's Overlord campaign](https://research.veryserious.systems/content/images/2026/12/06_hugo_forged.png)

The forgery: unsigned, one parent, claiming GitHub as committer

The real one is verified, with two parents. The forgery is unsigned, with one parent, and claims GitHub itself as the committer.

Looking a little more on GitHub turned up a third repo, madlabsinc/mevn-cli, where the malware was pushed by a different compromised account, `scriptonist`. Similar techniques were used to disguise the malicious commits, the same loader turned up in the repo, and on October 31st a brand-new `main` branch appeared on a repository whose default branch is `develop`.

![Inside the DPRK's Overlord campaign](https://research.veryserious.systems/content/images/2026/12/04_mevn_develop_tip.png)

mevn-cli develop: the forged commit is still the branch tip

At this point I'm unsure how these accounts were compromised. But with any luck we'll have a theory by the end.

## The chain: a kilobyte of JavaScript and a public GitLab repo

Back to that URL and those loaders. There are two files on `icagllmbt.space`, near-identical, one for Windows and one for macOS. The prebuild hook downloads whichever one matches the victim's OS.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b9a7f189afcb1d7.png)

The full loader: OS pick, payload URL, detached spawn with stdio ignored

During the first week of tracking, copies of the next-stage script turned up on the campaign's own infrastructure, including a decrypted copy of `install_guard.js`, the script SafeDep's report describes.

`install_guard` has one job, which is to work out where the C2 is. It also carries an access token, and that token is how I was able to sit on the campaign's console for three weeks. More on that later.

It doesn't have a hardcoded C2 address; it reads a config file from a public [GitLab repository](https://gitlab.com/drop-indexings/tasks/?ref=research.veryserious.systems), `drop-indexings/tasks`.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/de8ec1199852d02f.png)

The dead-drop's full history: four commits, all by Silvio Silva, including the eleven-minute typo

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bf579885e29ff1b9.png)

config.json: one line, the current C2

The repository was created on October 23rd at 21:31 UTC. The first config, added at 21:33, pointed at two domains: `api.gaganata.ink` and `api.fallgganata.ink`. At 23:28 the config was updated to `api.chestoi.ink`, a misspelling of `chestsoi`, meaning that for eleven minutes, every infection that read the config received a hostname that didn't exist.

At 23:39 it was corrected to `api.chestsoi.ink`, and that's the config still live today.

Every commit was made by a "Silvio Silva", `silvia.ittech1129@gmail.com`.

The point of this setup is that rotating the C2 doesn't mean touching the malware. If `api.chestsoi.ink` gets taken offline, the next check-in reads the repo again and moves to whatever the config now points at.

What runs at `api.chestsoi.ink`?

urlscan captured it in early November: a login page titled "Subtensor Sign In". One of the first C2 domains, `dashboard.gaganata.ink`, served a TailAdmin sign-in template.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ee9cc6e76240037b.png)

The current C2 console's login: Subtensor Operator Access

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/807f6ea2744de13e.png)

The first-generation console panel: a TailAdmin template

## The recruiting farm

`icagllmbt.space` serves more than the two loader files. From a browser you get an "Enter your invitation" page, and that page isn't a one-off.

The two IPs behind this campaign, the one serving the payloads and the one hosting the first C2 domains, were carrying 38 other domains between them. urlscan had archived scans of most of them, from September through November.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6549e7a7d307a81b.png)

Enter your invitation | ICAGLLMBT 2027, on the stage-2 host itself

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/59a0bb88a7f950b6.png)

Private Invitation | Animoca Brands Careers

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a73e44f42912cf6b.png)

Senior Software Engineer | Surge Group, a real job ad shape

They're careers pages and "private invitation" portals. Eighteen of them name real crypto and Web3 firms: Mantle, Berachain, Linea, Animoca Brands. Another seven are invented brands with the same shape, like "Albedorb Subnet" and "Swathely Subnet". One is a straight job listing, *Senior Software Engineer, Surge Group*.

They were all registered the same way: NameCheap and with creation dates between September 17th and October 23rd.

SafeDep's report had found one of these, a fake Amber Group careers portal. The full farm is thirty-eight domains. PhishDestroy had flagged two of them as crypto phishing in late October, but nobody had connected them to the malware campaign.

In fairness, co-hosting alone doesn't prove much, since two criminals rent from the same budget VPS provider all the time. What ties the farm to the campaign is the shared registrar, the shared setup pattern, and the shared three-week registration window, and above all the invitation page sitting on `icagllmbt.space` itself, the host the malware downloads from.

So who takes these baits?

The console keeps a roster of every machine that checks in. I've been reading it since November 10th, in hourly snapshots, hundreds of them now. How I can read it is the next section; here's what it shows.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/34897c49a7434b25.png)

The OverLord console roster sampled roughly hourly, 10–30 November 2026: distinct machines connected and agents online. No data was collected on 11–12 November.

There are usually 20 to 30 machines connected at any moment (dipping into the teens, topping out near 40) and they're overwhelmingly two kinds: Windows development boxes with generic `DESKTOP-*` and laptop names, and personal MacBooks named after their owners, running administrator accounts. Nothing in there looks like a corporate fleet.

And the roster churns. Machines appear, drop off, and sometimes come back with a renamed hostname. Week to week, though, most of them stay. In any given week only about a fifth to a quarter of the connected machines drop off; the rest are still there seven days later, and a couple of new ones arrive most days.

Which leaves the question of what actually happens to a machine while it's checked in, and that's the part I could watch directly.

## Three weeks inside the console

First, what the malware does to the machine it lands on, which is also the answer to the question I left open earlier. From SafeDep's analysis of the later stages: the guard steals browser passwords and cookies, keychains, roughly three dozen desktop wallets per OS plus browser wallet extensions, SSH keys, `.env` files and `.npmrc`.

Then it installs a Go agent dressed up as Google update software: a launchd job called `com.google.UpdateSupporter` on macOS, `google-agent.service` on Linux, and a scheduled task named `GoogleUpdateSupporterNode` on Windows.

The campaign steals browser sessions, SSH keys and `.npmrc` files, which are exactly the credentials you need to push commits to someone else's repositories.

`scriptonist` and `nanxiaobei` are both developers, and the most straightforward explanation for how their accounts were compromised is that they were earlier victims of this same chain.

What the operator actually does with a fleet of developer machines is fairly mundane. Every few hours they sweep the fleet with screenshot commands, in batches of one to three per machine, hundreds of them over the observation window.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9b1502e45c00b9a8.png)

The operator's console roster: every machine checked in, with OS, user and status. Reconstruction with example values.

A fresh victim gets attention almost immediately: one newly-recruited MacBook got its first screenshot command ninety-four seconds into the observation hour.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a41d8e81695d4883.png)

Screenshot commands across the fleet over a day; a fresh machine drew its first capture 94 seconds after checking in. Illustrative.

The console also keeps per-victim task lists. One macOS victim had their home directory listed on a Monday afternoon; the machine dropped off the roster by lunchtime, came back later, and that evening the operator resumed the same task list, this time listing `/Applications`, picking it back up exactly where the machine had dropped off and working down it in order.

It watches for keywords, too. The agent config ships with `bank`, `password` and `admin` on an eight-second minimum interval, so when one of those strings crosses an agent's screen the console flags it for the operator.

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4c1ccfcc3a248680.png)

The agent protocol, answered from inside: a heartbeat, screenshot requests, and unsupported for everything else. Reconstruction.

## Verifying Attribution

Every commit in the GitLab dead-drop was authored by Silvio Silva, `silvia.ittech1129@gmail.com`. A GitHub search for that email turns up 3,198 commits, all from one account, `diobenu2silva`. The same email appears in `yuki-devtek/diobenuDoc1`, a repository with two interesting things in it.

The first is `view.pdf`, a twenty-page specification for a fake project called "PumpGuard (Pumpfun-AI-Attack-Defence)".

![Inside the DPRK's Overlord campaign](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9268f52db2d10796.png)

The lure repository github.com/yuki-devtek/diobenuDoc1: view.pdf and the report/ folder of uploaded victim reports.

The second is a folder of twenty-four uploaded reports with names like `172.16.11.140-1104_0321-0956_info.txt`.

In August, Genians published an analysis of a GitHub-C2 campaign they attribute to Kimsuky. Its collection script writes reports as `<IP>-<MMDD_HHMM>-0956_info.txt`.

Its lure document is a fake project brief titled "Pumpfun-AI-Attack-Defence", authored in Cursor and exported as `view.pdf`. Its test uploads came from `172.16.11.141`, the same private /24 as the reports in `diobenuDoc1`.

The specifics match, item for item: the `-0956` constant, the source and output filenames, and the /24. Fortinet separately lists `brandonleeodd93-blip`, the account that received diobenuDoc1's test uploads, among six attacker accounts in a campaign they label DPRK-related.

That gives me pretty high confidence, that the Overlord RAT, along with associated infrastructure has all the markers and infrastructure necessary to affiliate it with DPRK, as a smaller actor within the larger organisation.

* * *

This marks my first entry into my end of year "DPRK in the supply chain" write-ups. If you found this interesting, be sure to checkout other posts on [veryserious](https://research.veryserious.systems/) and leave a comment wherever you found this.

* * *

## Indicators

### Domains

| Domain | Role | Registered | Status (2026-11-30) |
| --- | --- | --- | --- |
| `icagllmbt.space` | Stage-2 host, October wave (`/verify_m`, `/verify_w`); served the "Enter your invitation \| ICAGLLMBT 2027" lure | 2026-10-12, NameCheap | resolving (`193.160.32.10`) |
| `buildwithknexus.xyz` | Stage-2 host, August wave (`/check_m`, `/check_w`) | 2026-08-05, NameCheap | **NXDOMAIN** (retired) |
| `api.chestsoi.ink` | Current C2 + stage-3 resolution target (wss) | parent `chestsoi.ink` 2026-07-13, NameCheap, Cloudflare | **live** |
| `chestsoi.ink` | C2 parent domain | 2026-07-13 | live |
| `api.gaganata.ink`, `api.fallgganata.ink` | First dead-drop C2 values (2026-10-23 21:33) | parent domains NameCheap 2026-07-28 | resolving |
| `gaganata.ink`, `dashboard.gaganata.ink`, `fallgganata.ink` | Same operator: panel template ("TailAdmin") and parents | 2026-07-28 | resolving |
| `api.chestoi.ink` | **The typo.** Never registered. Anyone registering this intercepts this campaign's traffic | n/a | unregistered, watch it |
| `api.cerysoi.ink` | TLS name of the console (IP-direct; the name itself no longer resolves) | n/a | used on the wire |

### IPs

| IP  | Role | Hosting | Notes |
| --- | --- | --- | --- |
| `207.241.172.222` | Console (TLS:443, SNI `api.cerysoi.ink`; HTTP panel:8080) | n/a | live, unrotated since at least 2026-11-03 |
| `193.160.32.10` | Stage-2 host (`icagllmbt.space`, `api.fallgganata.ink`) | Shock Hosting; nginx 1.24.0; ports 8090, 3269 | live |
| `208.84.100.64` | First C2 pair + recruiting front (33 co-hosted domains) | Fro LLC; nginx 1.28.3 | live |

### GitLab dead-drop

-   Repository: `gitlab.com/drop-indexings/tasks` (project 88024298, group 145615532)
-   Committer: "Silvio Silva" `<silvia.ittech1129@gmail.com>`
-   `config.json` (22 B, `main`): `["api.chestsoi.ink"]`
-   config sha256: `cd6008512161a4634af3ee2c8e62ea7838165a9b46cdb0e0ea70f8d2aaa7436e`

### GitHub: forged commits (all still fetchable by SHA)

| Repo | SHA | What it is |
| --- | --- | --- |
| nanxiaobei/antd-img-crop | `2aa850469fa1ff2e2efe8eebdf1e085e4d11212a` | forged "4.30.0", prebuild hook + dropper; forced over `main` 2026-10-31 |
| nanxiaobei/antd-img-crop | `9ed87c0c7b5f161c89db82af53e5adb5b77c129c` | the *real* 4.30.0 it replaced |
| nanxiaobei/hugo-paper | `c26b0568c89264413375c3c58f36ac2a9a779d9e` | first forgery (broken hook), 2026-08-21 |
| nanxiaobei/hugo-paper | `a68d2c9b2ad9d857b09dcb30a578ac1de6487061` | second forgery (working hook) |
| nanxiaobei/hugo-paper | `de1169ec320dc12bce509273c03bd6a745ef9645` | the real signed merge it replaced |
| madlabsinc/mevn-cli | `3a30d0d7ca9f877fb1be33929a8a34f887fe5702` → `ceb455875c320a764fa6ac102674f161509d3394` | `master` v1 → v2 forgeries (2026-08-20) |
| madlabsinc/mevn-cli | `eabf4d93f660e5a837c80cc8a73d554db2ecf3ec` → `f8830218b5d70d068cca19a45df261a8cf19f30d` | `develop` v1 → v2 forgeries, **still the branch tip** |
| madlabsinc/mevn-cli | `673f31143b0b26b219405a2f718b4478811e0e70` | attacker-created `main` (2026-10-31), third loader variant |

Pusher accounts (compromised victims, not the attacker): `scriptonist`, `nanxiaobei`.

### File hashes (the droppers, from the forged trees)

| File | sha256 | Bytes |
| --- | --- | --- |
| antd `scripts/prebuild.js` @ `2aa8504` | `2c09fce2856bcd92b8afea424da0f9daa67bf2d22ceb625af60deaabd3d0573d` | 1,170 |
| antd `package.json` @ `2aa8504` | `7f287aa27edecd135400060c3581bcbcf6320b53bb23da4f1bc0421bfd2c239c` | 2,393 |
| mevn `scripts/preinstall.js` v1 @ `eabf4d93` | `c7b8b06dc41b9f9172375de622627bcc37b7c972a3ec6a371f5e2e56e575f79e` | 805 |
| mevn v2 @ `f8830218` = hugo @ `c26b0568` = hugo @ `a68d2c9b` (one loader, three repos) | `61412c992ff0aac0ce629ebff224a198dda59ed878ebea03f2d51b14f9eaf100` | 851 |
| mevn `scripts/preinstall.js` @ `673f3114` (`main`, Oct 31), not in any public list | `2dffc532a189098098b7706ffa11512e25bd93c63a31c1b96c013959c38958ff` | 860 |

### Host artifacts (infected machines)

-   `com.google.UpdateSupporter`, macOS launchd job
-   `google-agent.service`, Linux systemd unit
-   `GoogleUpdateSupporterNode`, Windows scheduled task
-   `/var/tmp/verify_m`, `/var/tmp/verify_w`, stage-2 payloads
-   `deepfake_guard`, stage-2 installer pose
-   `Documents\.user_cached`, agent-side cache directory

### Behavioral / detection strings

-   Stage paths: `/verify_m`, `/verify_w` (October wave); `/check_m`, `/check_w` (August wave)
-   Lure page title: `Enter your invitation | ICAGLLMBT 2027`
-   Console pages: `Subtensor Sign In`; TailAdmin sign-in template on `dashboard.gaganata.ink`
-   Agent protocol: plaintext HTTP on port 443; `wss://api.chestsoi.ink` for agent check-in
-   Forge tells: commit committer `GitHub <noreply@github.com>` on an *unsigned* commit; a  
    commit whose author/date/message duplicates the commit it replaced; a new `main` branch on  
    a repo whose default branch is `develop`; a `prebuild` / `preinstall` hook and its  
    `scripts/*.js` loader added in the same commit
-   Keyword alerts shipped in agent config: `bank`, `password`, `admin` (8 s minimum interval)

### Recruiting-front farm (38 domains, same-operator inference)

On `208.84.100.64`:

```
albedorb.space animocacouncil.xyz boytalents.xyz bullishtalents.xyz celestiatalents.xyz
dymensionhires.xyz eignecloudhires.xyz espresssotalents.xyz geoveral.space groundvy.space
initiatalents.xyz inv2motus.xyz inv2scroller.xyz inv2surge.xyz joinaxelar.xyz joinfuel.xyz
lineahires.xyz mantle2council.xyz mercortalents.xyz metiscouncil.xyz minatalents.xyz
movementhires.xyz nadirva.space oslcouncil.xyz pixelground.space rdcouncil.xyz ritualhires.xyz
somniabuilders.network soniccouncil.xyz swathely.space terraverro.space veriearth.space
workwithbera.xyz
```

On `193.160.32.10`:

```
aztecbuilders.xyz d2stradeapp.ink loadtrace.delivery ritualbuilders.xyz shiptrace.delivery
```

### Attribution strings

-   GitLab dead-drop committer / persona pivot: `silvia.ittech1129@gmail.com` → GitHub `diobenu2silva` (3,198 commits)
-   Companion persona: GitHub `yuki-devtek` / `yukikoga59@gmail.com`; lure repo `yuki-devtek/diobenuDoc1`
-   Lure: `view.pdf`, "PumpGuard (Pumpfun-AI-Attack-Defence)", 20 pages
-   Exfil filename pattern: `<IP>-<MMDD_HHMM>-0956_info.txt` (24 in `diobenuDoc1`)
-   Genians-attributed test account: `brandonleeodd93-blip` / `brandonleeodd.93@gmail.com` (now 404, link only)
