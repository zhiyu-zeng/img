---
title: "MFA for ESXi: Free Open-Source Prototype"
source: https://labs.eye.security/esxi-mfa-prototype/
source_host: labs.eye.security
clip_date: 2026-12-17T18:49:45+08:00
trace_id: fb5e8b22-38cb-44a9-a74d-fd42d1dd27a5
content_hash: 290b329a65ef1b2b1a7c069e9add5ff8d17f4d76f3a44edbe62dd54454335310
status: synced
tags: []
series: null
feed_source: Eye Research·漏洞研究/IR
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43975244-d011-8176-9ced-c7b6dac1e4f1
ioc: null
---

Today, we’re releasing a small prototype for the ESXi hypervisor aimed at enabling multi-factor authentication (MFA) for SSH. You can find the MFA for ESXi prototype on [our public GitHub](https://github.com/eyesecurity/esxi-mfa-prototype).

The prototype is the result of a wargaming exercise, during which we tried to identify gaps in our MDR offering and looked for solutions. We like to do those at Eye, because we believe in the principles of assume breach and defense in depth. During this particular exercise, a common thread in ransomware incidents surfaced: hypervisors. One such hypervisor is ESXi, a prime target for groups such as Akira, because of its popularity and apparent lack of security. These machines are high value targets for attackers. Yet defenders lack visibility, because it is a closed ecosystem and no EDR solution runs on it.  
  
A typical attack chain involving ESXi looks like this: ransomware crews acquire admin access to vCenter, enable SSH on the ESXi hypervisors, reset the root password, login and run their encryptor. Akira is among the ransomware groups that has both [the playbook](https://www.microsoft.com/en-us/security/blog/2024/07/29/ransomware-operators-exploit-esxi-hypervisor-vulnerability-for-mass-encryption/) and [the encryptor](https://www.cisa.gov/news-events/cybersecurity-advisories/aa24-109a#:~:text=later%20identified%20as%20a%20novel%20variant%20of%20the%20Akira%20ESXi%20encryptor) to target ESXi.

Working on ideas to break this attack chain resulted in the prototype we release today. In this blog, we explain our thought process, approach and learnings.

## MFA for ESXi – it started with wargaming

During the wargaming exercise, one of the ideas to break the attack chain was to take a closer look at the login process. One of the weak points is the single factor login, while the industry has shifted to MFA. Broadcom’s (and previously VMware’s) official stance was that MFA on ESXi would not be supported. Instead, customers should take adequate network level security measures such as segmentation and bastion hosts to protect their ESXi hypervisors. We disagree, because we think that MFA would kill the attack chain, whereas segmentation would – there is a legitimate path towards the target, so a determined attacker will find and exploit that route eventually.  
  
To investigate the effectiveness of MFA on ESXi, we set out to create a small proof-of-concept that stops attackers at the login step of the attack chain by enforcing MFA on ESXi. After having invested time into our research, Broadcom caught us by surprise by announcing their own implementation of MFA, doing a complete 180° turn on their own stance. This feature is available to Broadcomcustomers that use the new [HyperArmor offering](https://www.broadcom.com/company/news/product-releases/64761).  
  
Caveat emptor: this blog post was written by a human and may contain genuine human mistakes. The blog has also been in the making for quite some time – the last draft was end of October, but then [ARTEX](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/) and our [Project Grand Theft Artex](https://labs.eye.security/operation-grand-theft-artex/) happened. This may be reflected in the post below.

## The (dis)advantages of coding agents

Using a coding LLM such as Opus 5.5 is great for creating small (and convincing) PoCs. We spun up a lab host on a virtual machine, connected it to a Wireguard tunnel and let the agent login using a key. The lab host had the capability to take snapshots, so reverting a broken ESXi was just a command away.

Opus took care of all the boilerplate, plumbing and chores that we didn’t consider yet, such as the mkvib Python script, bash persistence and de-installation. While prompting and checking, weighing our options, we stumbled on the ESXi console, as a way into the ESXi hypervisor In case of emergency. Sadly, this is also governed by PAM and more importantly, as the LLM found, remote access solutions such as iDRAC or iLO can be used to connect to the console, which would bypass the second factor completely.

When we were stress-testing the PoC, we also stumbled on a critical oversight that resulted from using the LLM to code the PoC. The LLM had designed a system with a hook that started a shell script when logging in over SSH using a key (as PAM is not invoked in that case). Pressing CTRL+C cancels the script, and allows an attacker to bypass MFA completely. The LLM had missed it. The fix led to another hook to close the gap, by using sshd’s `ForceCommand` directive. Coincidentally, this closes another hole which we previously accepted: SSH key + command, a non-interactive shell.

This only goes to show that we think LLMs are a great tool that can augment us, but not replace. It also highlights a crucial gap in this defense: the ESXi ecosystem is quite locked down, and there will be more ways to bypass this particular implementation (more on that below).

In order to add MFA, we had to figure out where in the login process we could add one or more hooks. The obvious candidate to target is SSH, although ESXi has other login machinery that may also benefit from (or be impacted by) MFA: think about the local shell, which may be exposed via iDRAC or iLO or similar remote access tooling.  
  
SSH on ESXi runs with PAM, the pluggable authentication stack. We first asked our LLM to hook into the login process using an equivalent of.bashrc (which is not there, the default shell on ESXi is `ash`) and settled on /etc/profile.local. Adding PAM into the mix made it (much) more robust. However, the profile gate was still necessary for SSH key based authentication.  
  
After a few rounds of prompting, the LLM created a nice PoC, together with a Python script that could create a VIB installation package. A VIB (vSphere Installation Bundle) is the package format VMware uses to install software on ESXi, a bit like a.deb or.rpm file on Linux. Installation was smooth and indeed, MFA was enforced when logging in over SSH using a password or a key (just not key and a command, more on that later). However, the config and MFA seed material was stored in a location that could be accessed using the data-store viewer, which would allow an attacker to grab it and be able to generate TOTP MFA: a complete breakdown of the second factor requirement.  
  
So we had the LLM encrypt the file with a key and store that key in a place that could not be remotely accessed (but in a location that is boot-persistent). Putting new files under /etc didn’t work, as only files with a special mark would be picked up by the VisorFS filesystem; others would be discarded.

## Implementation of MFA for ESXi

The MFA for ESXi that we developed is a Time-based One-Time Password (TOTP), which is common for MFA. This means that the ESXi host needs to have accurate time using NTP, or codes may be rejected because of drift. The current implementation allows a bigger time-window for the TOTP codes, so even if the clock isn’t accurate, users can still login using their TOTP codes.

During installation, `root` is enrolled. The installer shows a QR code which can be scanned using e.g. Google Authenticator and gives ten bypass codes, which only work once. These are stored in hashed form on the ESXi host.

Below are some screenshots – please follow the more detailed installation guide on GitHub.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1502fe04e3824aa6.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5042a487edc3f2d2.png)

The installation script for the ESXi MFA prototype give you a QR code to scan and won’t arm until you’ve give a valid code

In our prototype, MFA for ESXi will only start enforcing after a correct code is entered, which prevents accidental lockout. Furthermore, we recommend adding a breakglass account that is exempt from MFA, which has a long and complex password. The installation guide details this process.

The current implementation has three hooks to enforce MFA and a few more to enable persistence after a reboot or when the SSH config changes.

|     |     |     |     |
| --- | --- | --- | --- |
| Hook | Where is it located? | When does it run? | What does it do? |
| 1\. PAM line | /etc/pam.d/system-auth-tally, with the module in /opt/esximfa/lib/pam_esximfa.so | Each login that uses PAM | Layer 1. Asks for the second factor. |
| 2\. sshd gate | /etc/ssh/sshd_config, as ForceCommand that runs mfa-gate.sh | Each SSH connection, before the shell starts | Layer 2 on SSH. Covers public-key logins and ssh -t host ‘cmd’. A Ctrl+C ends the session. |
| 3\. Profile hook | /etc/profile.local, which sources mfa-profile.sh | Each login shell | Layer 2 on the console. Fallback on SSH while the gate is missing. |
| 4\. esxcli wrapper | The esxcli() function in mfa-profile.sh | After each esxcli command in an interactive shell, and once at login | Puts the sshd gate back with install.sh –sshd. Warns if that fails. |
| 5\. Boot hook | /etc/rc.local.d/local.sh, before exit 0 | Each boot | Runs install.sh –boot. Applies hooks 1, 2 and 3 again |

The first three hooks connect to parts of the login process. The first hook is a line prepended to a PAM config file: /etc/pam.d/system-auth-tally

```
auth     [success=ok module_unknown=ignore default=bad]  /opt/esximfa/lib/pam_esximfa.so exempt=vpxuser,dcui,breakglass tries=3
```

It lists the accounts that exempt from MFA (by default, and `dcui`). For vSphere 8.0 and later, VMware documentation recommends an “API only” stance for non-root users. While the `vpxuser` account is required for vCenter communication, it should be denied shell/SSH access to harden the host. The same applies to the `dcui` account; disallowing shell access does not prevent normal usage of the account. We decided to add it to the exemptions to make sure this implementation does not interfere with API access. Changing the exempt users, or the exempt SSH keys (see below) also needs a reinstall using `/opt/esximfa/bin/install.sh --boot`.

The configuration also tells PAM to load the module from the path in `/opt` (the only place a non-signed VIB is allowed to install to). This also means that our PoC can never run in Secure Boot mode, as Secure Boot disallows loading PAM modules from certain paths – these conditions are mutually exclusive. In turn, this also creates a bypass, in case the vCenter is compromised and an attacker re-enables Secure Boot, breaking the PAM module.

The second hook is in `/etc/ssh/sshd_config`:

```bash
# --- esxi-mfa begin (managed, do not edit) ---
exposeauthinfo yes
forcecommand [ -x /opt/esximfa/bin/mfa-gate.sh ] && exec /opt/esximfa/bin/mfa-gate.sh; [ -n "$SSH_ORIGINAL_COMMAND" ] && exec "$SHELL" -c "$SSH_ORIGINAL_COMMAND"; exec "$SHELL" -l
# --- esxi-mfa end ---
```

It uses `ForceCommand` to prompt for MFA before a shell is started, closing the Ctrl+C gap completely and also enforcing MFA on the non-interactive key-based logins; these keys can be exempt in the config in case automation is desired, as by default, the automation will not be able to answer the MFA prompt for the TOTP token.

Finally, there’s a third hook in `/etc/profile.local` which acts as a fallback for when the sshd config does not contain the ForceCommand block. We cannot change `/etc/profile` directly, and under Secure Boot, this file is not read (but as we don’t have a signed VIB, this is a moot point). A setting change may trigger a rebuild of the `sshd_config` file, which may also be triggered from vCenter (at which point the `esxcli` wrapper won’t fire, hence the need for this fallback). There is a timing-based bypass in which a correctly timed Ctrl+C cancels MFA when `/etc/profile.local` is the only gate; hence, the need for ForceCommand, which doesn’t have this issue.  
  
Finally, there is a hook in `/etc/rc.local.d/local.sh` which reapplies the hooks after a reboot, making sure that the MFA for ESXi system doesn’t fail (in which case, it fails open, by design).

## Limitations of our MFA for ESXi prototype

Because our VIB is not signed and we have to work around the closed ecosystem, there are limitations to this implementation. For instance, `auto-backup.sh` must run to persist hooks 1, 3 and 5. The boot hook applies hooks 2, 3 and 4 again.

This implementation is also not compatible with Secure Boot, as it skips `profile.local` and `rc.local.d`, meaning hooks 3, 4 and 5 do not run, hook 2 is not re-applied after a reboot. Under Secure Boot, PAM will not load modules from `/opt`; unsigned VIBs are not allowed to install anywhere but `/opt`.

MFA cannot be applied to the Web UI and the vSphere API, because hostd cannot load the module from `/opt`.

If changes to `sshd_config` occur outside of the shell, say a change from the Host Client or vCenter, then these changes are not caught by hook 4 and the `ForceCommand` directive is not reapplied.

While we know this isn’t foolproof and it is hard to defend against an attacker with unlimited vCenter access, we do believe these measures would interrupt the attackers’ playbook. MFA failures could also trigger alerts to a SIEM, giving defenders a clear signal that something is wrong.

## An open invitation

We’ve published the source code for the [MFA for ESXi PoC on GitHub](https://github.com/eyesecurity/esxi-mfa-prototype) under an Apache 2.0 license, meaning you’re free to tear it apart, modify it and re-purpose for what you deem interesting.

We’d love to hear about projects that take this idea further or improve upon it. You can also send a pull request and we’ll try our best to accommodate. Do note however that we release this as-is, without any warranty of any kind. This is not, and will not, become an official Eye Security product. We do feel that the tokens we burned have produced something that is worth open sourcing, so here we are.

The post [MFA for ESXi: Free Open-Source Prototype](https://labs.eye.security/esxi-mfa-prototype/) appeared first on [Eye Research](https://labs.eye.security/).
