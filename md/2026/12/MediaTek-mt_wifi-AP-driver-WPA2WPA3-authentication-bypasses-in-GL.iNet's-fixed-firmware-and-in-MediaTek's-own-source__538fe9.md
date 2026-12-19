---
title: "MediaTek mt_wifi AP driver: WPA2/WPA3 authentication bypasses in GL.iNet's fixed firmware and in MediaTek's own source"
source: https://seclists.org/oss-sec/2026/q4/1247
source_host: seclists.org
clip_date: 2026-12-19T08:51:16+08:00
trace_id: 23c8741c-8b98-42b9-a138-51f5baa48a02
content_hash: 34a3e9412e3dd12231c09fb9f891b8d8a66bbc9258da3c6a375c916959fb1539
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43b75244-d011-81b8-9558-fefc95578720
ioc: null
---

## oss-sec mailing list archives

## MediaTek mt_wifi AP driver: WPA2/WPA3 authentication bypasses in GL.iNet's fixed firmware and in MediaTek's own source

* * *

*From*: Mohammed al-Ramadany <me () subjective work>  
*Date*: Sat, 19 Dec 2026 00:28:14 +0300  

* * *

```sql
Hi,

This follows my post of 12 December about mt_wifi, MediaTek's
proprietary Wi-Fi access point driver ("MediaTek mt_wifi AP driver:
WPA2/WPA3 authentication bypass, SAE key recovery, pre-auth DoS, and
more").

On 18 December GL.iNet released firmware 4.11.5 with fixes. Its driver
is still mt_wifi 7.6.7.1. Most of the changes match a patch that a
community OpenWrt fork (hanwckf's immortalwrt-mt798x) published the
day after the first write-up.

I ran the tests again against my own GL.iNet GL-MT6000 on 4.11.5, over
the air from a device that does not know the Wi-Fi password, and the
rest in emulation. Most of the published attacks no longer work. The
issues below do. For each one I say whether it is also in MediaTek's
own source (7.6.6.1, 7.6.7.2 and 7.6.7.3, by reading; I did not build
or run those) or only in GL.iNet's build. Unless noted, the results
are from the router. This is published without prior coordination.

1. Authentication bypass on WPA2 through the AKM list. In MediaTek's
   source, and not touched by the fix.

   WPACheckAKM() accepts an association request as soon as one AKM in
   its RSN element is an AKM the network offers. Every AKM on the list
   that the driver knows stays set on the station entry. Later code
   skips copying the PMK for a station marked SAE, OWE or DPP, and
   runs the OWE code for any station marked OWE.

   So on a network that offers WPA2-PSK (WPA2 only, or mixed
   WPA2/WPA3) the request lists PSK and one more AKM. It takes two
   frames and the 4-way handshake, from any address. Nothing has to be
   guessed, no legitimate client is needed, and neither OWE nor DPP
   has to be enabled on the network.

   a. PSK + DPP. The handshake runs with a PMK of 32 zero bytes. In
      MediaTek's source this needs DPP support compiled in, as it is
      in GL.iNet's build.

   b. PSK + OWE with a valid Diffie-Hellman element. The AP runs a
      complete OWE exchange on the password network and takes the PMK
      from it. Needs OWE support compiled in.

   c. PSK + OWE without a Diffie-Hellman element. Only in 4.11.5.
      This was the reboot in 7a of the previous post. The fix adds a
      NULL test to build_owe_dh_ie() that returns 0, the association
      is accepted anyway, and the handshake runs with a zero PMK.

   On my WPA3-only network the same lists were refused.

2. Pre-authentication denial of service.

   a. Endless loop in the kernel. In MediaTek's source (OWE support
      compiled in). The OWE code computes y from the x coordinate in
      the Diffie-Hellman element with

        while (peer_pub_point->y == NULL)
            ecc_point_find_by_x(..., peer_pub_point->x,
                                &peer_pub_point->y, TRUE);

      and for an x that is not on the curve y stays NULL. One
      association request as in 1b with x = 7 on P-256: the router
      stopped answering, did not recover in five minutes and needed a
      power cycle. Beacons continued. Run once.

   b. NULL pointer dereference in WPABuildPairMsg1(). Only in 4.11.5.
      The request of 1c with the MFPC bit set in the RSN capabilities
      reboots the router (mixed WPA2/WPA3 network; WPA2 only in
      emulation).

3. WPA3: reuse of a stale SAE login, again. Only in 4.11.5.

   The fix deletes a client's SAE record when the client leaves, but
   only the first record with that address. An SAE commit sent with
   the client's address while the client's own 4-way handshake is in
   progress creates a second, unfinished record, and the attacker can
   arrange for it to sit in a lower slot than the client's own. When
   the client leaves, that one is deleted and the accepted one stays.
   Association from the client's address then completes with a zero
   PMK, as in item 2 of the previous post.

   The client has to leave within about 12 seconds. With item 4 both
   the login and the departure can be forced: against a phone that
   was already connected (WPA3 only, PMF required), it took 23
   seconds from the first frame to a session.

4. Client disconnection that bypasses PMF. In MediaTek's source, with
   no build option involved, and not touched by the fix.

   One association request with a connected client's address, sent to
   another BSS of the same AP, deletes that client's station entry.
   There is no SA Query. I ran it with the second BSS on the same
   radio; across bands I have it in emulation only. 4.11.5 does fix
   the two Authentication frame forms of 6a for PMF clients
   (emulation).

5. What 4.11.5 fixes. Items 1, 3, 7b and 8 of the previous post, and
   both random number generators (item 4) are replaced by the
   kernel's. I checked these in emulation or by reading the binary.
   Item 2 is refused in its published form.

   Four of the memory safety bugs still crash the 4.11.5 driver in
   emulation with the same inputs, and a fifth still overflows its
   field. MediaTek's 7.6.7.3 fixes four of the five.

6. hostapd and OpenWrt. My advice was, and is, to move to OpenWrt and
   mt76, so this belongs here: hostapd has a client disconnection of
   the same kind as item 4.

   a. Two BSSes on the same radio. ap_sta_add() ends with a call to
      ap_sta_remove_in_other_bss(), which disconnects a station with
      the same address on every other BSS of the interface. It does
      not look at PMF or at whether the newcomer has authenticated.
      One Open System Authentication frame with the client's address,
      sent to the second BSS, removed a PMF client. In hostapd since
      2010 (commit 53f3d6f3e616) and in current master.

   b. BSSes on different radios. Fixed in hostapd in 2023 (commit
      e978072baaca, "any STA can cause denial of service to connected
      stations in PMF case"). OpenWrt reverts that commit, because it
      broke roaming with mt7915 and other drivers. With the revert,
      an Authentication frame plus an Association Request removed the
      client.

   I have this from the code and from a test harness around hostapd
   (master and an OpenWrt-patched build), not from a router. The
   other BSS was WPA2-PSK in these runs. In (a), an SAE-only BSS
   refused the frame and the client stayed. It is a disconnection
   only. None of the logins above apply to hostapd.

Write-up:
  https://subjective.work/blog/piskuit/en.html
PoCs:
  https://git.sr.ht/~paravoid/mtpoc

Mohammed

```
