---
title: "Haptics Havoc: An Omarchy LPE"
source: https://www.piratemoo.com/haptics-havoc-an-omarchy-lpe/
source_host: www.piratemoo.com
clip_date: 2026-12-25T10:26:17+08:00
trace_id: 466e99ac-f013-42f3-8e01-d73d34dda7d1
content_hash: 0496b073c8aa4e8d08259e1a765be81d1315c7aced9a22f07fddeea52b54c4f9
status: synced
tags:
  - Linux安全
  - 漏洞分析
series: null
feed_source: pirate.moo·漏洞利用
ai_summary: 这个本地权限提升（LPE）来自一个 Arch 系发行版 Omarchy 的安装脚本：该脚本以 root 身份调用 `chown`，且 `chown` 会跟随符号链接，于是普通用户就能修改 `/etc/passwd` 的属主。
ai_summary_style: key-points:weak
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 44175244-d011-8114-8170-e749b10fc16b
ioc:
  cves: []
  cwes:
    - CWE-367
    - CWE-59
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> 这个本地权限提升（LPE）来自一个 Arch 系发行版 Omarchy 的安装脚本：该脚本以 root 身份调用 `chown`，且 `chown` 会跟随符号链接，于是普通用户就能修改 `/etc/passwd` 的属主。
> 
> - **漏洞位置：** `dell-xps-touchpad-haptics` 1.0.0-3 的配置脚本（Arch Linux Package Management 钩子，以 root 运行）；问题不在 Dell 硬件或触觉功能本身，而在脚本处理用户家目录路径的方式。
> - **信任假设：** 脚本用 `OMARCHY_HAPTIC_USER` 指定目标用户，再由 `_ensure_user_config()` 拼出 `$home/.config/omarchy/dell-haptic.conf`，并对 `~/.config`、配置目录与该文件执行 `chown`；但家目录由无特权用户完全可控。
> - **利用方式：** 该脚本仅检查 `[[ ! -f $config_path ]]` 并调用 `chown`，而 `chown` 会跟随符号链接；因此用户把配置路径预置为指向 `/etc/passwd` 的符号链接后，执行 `chown user:user` 会让原本属于 `root:root` 的文件属主变为普通用户。
> - **提权结果：** 取得 `/etc/passwd` 写权限后即可添加 uid 0 账户，从而直接获得 root。
> - **评级与披露：** 漏洞定级为 High，对应 CWE-59（跟随符号链接）与 CWE-367（TOCTOU）；私下上报后，上游 4 小时内确认，并给出了 GitHub 上的署名与修复，还顺带发现其他问题。
> - **核心教训：** 无需复杂利用，只要有“特权进程信任家目录下路径”这一单一假设，就足以形成高危 LPE。

```yaml
  Distribution:   Omarchy 4.04
  Package:        dell-xps-touchpad-haptics
  Version:        1.0.0-3
  Severity:       High 
  Vulnerability:  Arbitrary file ownership change via symlink
  Weaknesses:     CWE-59, CWE-367
```

![Haptics Havoc: An Omarchy LPE](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b2865ef132639c5e.png)

This post is extremely personal because of the circumstances revolving this particular vulnerability discovery. There are plenty of bug hunters, but security fields are like the brain's cortical folds, where rich mechanical forces are always at play, so it's not uncommon for people to pick a lane of focus to avoid exhaustion. When I want to process strong emotions however, traversing different regions is always comforting.

This will divert from regular content, because it's the first time I pushed myself into the discovery and reporting phases of my own local privilege escalation (LPE), which was accomplished for a very special person (my mother) who is no longer here to see it.

![Haptics Havoc: An Omarchy LPE](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2d099614c6627cec.gif)

Haptics Havoc: An Omarchy LPE

**Parents and Promises**

Before my father passed away from COVID a few years back, he made a request that I win one of the Capture the Flag (CTF) competitions I loved so much. He wanted to see me work on things I was passionate about because he believed in me. In the past and as a young girl, my hobbies were often viewed in a negative light, because they were considered unusual. His request stuck with me however, and I threw myself into the spirit of competition, eventually captaining my own team and engaging in anything else that challenged me.

Before all of of this, I was homeless for a time and that very same drive helped me obtain my first networking degree to do better for my family. I hoped it would eventually lead to a rewarding career and I was right.

> People always see success, but they don't always see the countless hours grinding, learning, struggling and failures before it.

Eventually, I obtained the degree, worked myself out of homelessness, started placing well in CTF's and rooted machines on Hack the Box instead of crying over the fact that I couldn't. I started becoming the person my father believed in so much and while he didn't get to see all results, he became an inspiration I carry with me daily.

> If you are embarking in that process, I want to tell you to keep going and to trust in your decisions and dreams. To push for what you want in life and to not give up on your goals, even if life keeps them from happening temporarily.

On September 12, 2026, my mother also passed away. Dealing with another parental loss brought me back to this place I never wanted to be again, but I wanted to honor my mother in a similar fashion by accomplishing something new.

In this case, it meant taking what I learned and applying it differently. The difference? This would be something I found, understood and disclosed, perhaps orchestrated by standing beneath the shoulders of many giants before me. With that said: Let's get to it.

## Touchpad to root

Omarchy is a relatively new Arch-based Linux distribution created by David Heinemeier Hansson (DHH), who was also the creator or Ruby on Rails. It had been making headlines across social media with a lot of negative attention stemming from DHH's controversial views. The actual distribution however, turned out to be a great learning space because there is a ton to explore, which eventually led to asking:

*What happens when a privileged process trusts something an unprivileged user controls?*

When examining package installations, I found an issue in the `dell-xps-touchpad-haptics` installation script, unrelated to Dell's hardware or haptic functionality, but Omarchy's script handling of the configuration paths executing as root.

**A Little About ALPM**

As an Arch derivative, Omarchy uses the **Arch Linux Package Management (ALPM)** framework, which handles software installation/upgrades and removal through tools like `pacman`. It allows support for additional tasks like configuration file creation, file ownership/permissions adjustments and service handling.

In this case, there was a hook that executed as root during installation/upgrades and as a part of the configuration, it accessed a file in the user's home directory adjusting ownership. The script identifies the user, locates their home and ensures haptic configuration exists in `~/.config/omarchy/dell-haptic.conf`

That looks reasonable at first, but the script used root to manipulate files in the directory of a basic user in an untrusted location (home). That means the user can create/remove/replace files and introduce symbolic links.

A **symbolic link (symlink)** is a file that points to another file/directory. Instead of having the actual contents, it stores the pathname and the OS locates it. For example, a command like `ln -s /etc/passwd ~/moo.conf` would create a symlink for `moo.conf` pointing to `/etc/passwd` and when a program accesses `moo.conf` the symlink is followed and handles the operation on `/etc/passwd` instead. This behavior becomes especially important when a script executes with elevated privileges.

## The Attack

![Haptics Havoc: An Omarchy LPE](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49f538ae6ac9761b.gif)

Haptics Havoc: An Omarchy LPE

The script used `OMARCHY_HAPTIC_USER` to id which user config to manage, so I set that to `researcher`. The `_ensure_user_config()` function used home to locate the haptic config.

```bash
# Receives selected user/home directory and builds path to haptic config file 

local user=$1
local home=$2
local config_dir="$home/.config/omarchy"
local config_path="$config_dir/dell-haptic.conf"

# If config file doesn't exist, try to make it
# If config file does exist change ownership of directories

if [[ ! -f $config_path ]] && ! env HOME="$home" USER="$user" LOGNAME="$user" \
  /usr/bin/dell-xps-touchpad-haptics set "$_default_level"; then
  echo ":: Failed to create ${config_path} for user '$user'." >&2
  return 1
fi

if [[ -f $config_path ]]; then
  chown "$user:$user" "$home/.config" 2>/dev/null || true
  chown "$user:$user" "$config_dir" 2>/dev/null || true

# chown follows symlinks, allows file ownership change while running as root

  chown "$user:$user" "$config_path" 2>/dev/null || true
fi
```

*What if the file was actually a symlink pointing to /etc/passwd?*

Since `chown` follows symlinks the script treated `/etc/passwd` as the config file and changed ownership making it go from `root:root` to `researcher:researcher`. This allowed researcher to introduce a `uid 0` account and grab root.

* * *

I privately reported the finding to Omarchy and wanted to give credit where due. They responded within four hours, acknowledged the finding and linked attribution in the GitHub. The maintainers took a better look and identified other issues as a result. The poc is available below:

* * *

In closing, you don't really need a super complex exploit to find something impactful. In this case, it was an assumption that a path in a user's home was safe for a privileged process.

With that said, this week connected two different chapters in my life. My father's spirit of competition combined with my mother's love of artistry and discovery. They were things my parents wanted to encourage and I'm finding that is still happening, even if they can't be here to see that.

![Haptics Havoc: An Omarchy LPE](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e1d8efef5336b26.gif)

Haptics Havoc: An Omarchy LPE
