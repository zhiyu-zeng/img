---
title: "The Little File Server That Could (Get You RCE): Rejetto HFS and the Math.random() Catastrophe"
source: https://garrettstimpson.ca/posts/2026/12/03/rejetto-hfs-math-random-session-forgery/
source_host: garrettstimpson.ca
clip_date: 2026-12-06T10:09:14+08:00
trace_id: 87f609ec-9e1e-45e9-8781-58ccb260079a
content_hash: 18a861ec3fa5f50bc1461a7ea4e15fefcd5a15c5f1a96a279c1cf05e7ca56f79
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42e75244-d011-813b-9aa5-efb4244432ea
ioc:
  cves:
    - CVE-2026-61500
  cwes:
    - CWE-338
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Okay. I went looking for the security story nobody is covering, and I found one that made me put my coffee down.

There is a tiny little file server called Rejetto HFS. If you have heard of it at all, it is probably because years ago some IT guy at a small business installed it on a Windows box so people could share files without dealing with a real file server. It is free, it is a 5 MB download, and it has been around forever. There are thousands of these things running right now, on forgotten machines in closets, in schools, in small offices, sitting quietly on the internet doing file duty.

On November 30, CISA added CVE-2026-61500 to its Known Exploited Vulnerabilities catalog. That is the list that means “attackers are actively using this, patch it now.” CVSS 9.8. Critical. And the bug is, I promise you, one of the dumbest and most instructive things I have read all year.

## What HFS did wrong

Here is the whole thing, and it is very simple.

When you log in to HFS 3.x, the server creates your session and signs the session cookie with a secret key. Standard. Except where did that key come from?

JavaScript’s Math.random().

If you are not a programmer, let me translate: Math.random() is the “give me a random number” function every beginner uses. It is fine for dice games and picking a random banner image. It was never, ever meant for secrets, because it is not actually random. It is a predictable formula. If you can see enough of its outputs, you can wind the formula backwards, figure out its internal state, and then predict every number it will ever produce, including the numbers that were supposed to be secret.

Now here is the part where it goes from “bad” to “how is this even possible.”

During the login flow, HFS hands unauthenticated visitors some outputs of that same Math.random() generator. To anyone. No login required. So an attacker does not even have to guess. The server walks up and says “here are some numbers from the generator that also made my admin session key.” Collect a few of these, do some math, reconstruct the generator’s state, recover the signing key, forge yourself a perfectly valid administrator session cookie.

No password guessing. No brute force. No exploit payload that crashes anything. Just: ask for a few login responses, do some arithmetic, and now you are the admin.

And once you are the admin, HFS has a configuration feature called server_code, which does what it sounds like it does: it lets you configure the server with code. Full remote code execution, handed to you by the same feature that makes the product convenient.

The whole attack chain is: collect a few login responses, recover the key, forge a cookie, flip on server_code. Four steps, none of which involve any exploitation wizardry, on a box that is probably not monitored by anyone because it was set up in 2011 by a guy who has since retired.

## Why this matters more than it looks

There are two lessons here and I want to be loud about both.

First, the boring one: this is CWE-338, “use of a cryptographically weak pseudo-random number generator.” It shows up again and again in real exploits, and it is almost never in the sexy vulnerability writeups because it does not have a fun memory-corruption story. It is just a developer reaching for the random function they know instead of the random function that is safe. The fix in HFS 3.2.1 is, essentially, “use the right random function.” That is the entire patch. A 9.8, actively-exploited, remote-code-execution vulnerability, fixed by using the API that every crypto course teaches in week one.

Second, the uncomfortable one: the internet is full of small, forgotten infrastructure. HFS is exactly the kind of software that gets installed once, works forever, and never gets updated because nobody remembers it exists. These boxes do not show up in asset inventories. They do not get patched on a schedule. They just quietly serve files on port 80 until someone finds them with a scanner. And someone always finds them with a scanner. There are already public detection scanners and PoC repos on GitHub for this CVE, so the bar for attackers is on the floor.

## What to actually do

If you run any HFS instance, or you are the person who inherited an IT environment and are not sure what is on it:

1.  **Update to HFS 3.2.1 or later right now.** That is the fixed version. If you are on 3.0.0 through 3.2.0, you are exposed.
2.  **If you cannot update, take it off the internet.** This bug is unauthenticated and remote. An internal-only HFS behind a VPN is in a different risk universe than one that answers on a public IP.
3.  **Rotate credentials and review the box.** If an instance was exposed, assume the worst: check for unknown admin accounts, unexpected server_code configuration, and any files or processes that should not be there. Forged admin sessions do not show up in login logs the way password attacks do.
4.  **Hunt for the forgotten ones.** Search your IP ranges and your DNS for anything serving the HFS banner. If you inherited an environment, there is a decent chance one of these is running somewhere nobody looks.

## The honest limits

I did not run the full exploit chain myself, so I am reporting the vulnerability from the advisory and the public PoC repos, not from my own lab. The technical details above come from the NVD record, VulnCheck’s advisory, and the HFS 3.2.1 release notes, and the active exploitation claim comes from CISA’s KEV catalog entry. I have no information about who is exploiting it or at what scale. What I can tell you is that CISA does not put things on that list as a precaution, and the fix deadline discipline for KEV entries exists because these get used, fast, once they are public.

## The actual point

The thing I keep coming back to is how ordinary this is. Not the bug itself, the shape of it. A developer used the wrong random function. A thousand small organizations installed a convenient free tool. Time passed. And now there is a 9.8 with public proof-of-concept code, and the machines it runs on are the ones nobody is watching.

Security spending goes to the big shiny attack surface, and the actual breaches keep coming in through the 5 MB file server in the closet that nobody has logged into since the Obama administration. If you are responsible for any network, small or large, the most valuable hour you can spend this week is not reading about the latest zero-day in the news. It is finding out what is actually running on your addresses that you forgot about.

That, and if you are ever writing code that needs a secret: not Math.random(). Please. I am begging.

Sources: NVD record for CVE-2026-61500, VulnCheck advisory “Rejetto HFS < 3.2.1 Session Forgery via Predictable Signing Key”, the Rejetto HFS v3.2.1 release notes, and the CISA Known Exploited Vulnerabilities catalog entry dated 2026-11-30.
