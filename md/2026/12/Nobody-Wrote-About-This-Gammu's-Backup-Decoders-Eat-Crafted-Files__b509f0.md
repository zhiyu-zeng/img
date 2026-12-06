---
title: "Nobody Wrote About This: Gammu's Backup Decoders Eat Crafted Files"
source: https://garrettstimpson.ca/posts/2026/12/05/gammu-backup-buffer-overflows/
source_host: garrettstimpson.ca
clip_date: 2026-12-06T11:09:15+08:00
trace_id: a6e256f8-b347-4974-8021-9435330d0b1c
content_hash: 614fc3b3569ad5fc8e84ad8cf741f023aa08985954f6618fb4170267c8d0304c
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
notion_page_id: 42e75244-d011-81a1-9e26-cff98ea8829d
ioc:
  cves:
    - CVE-2026-138160
    - CVE-2026-138161
    - CVE-2026-138162
    - CVE-2026-138163
    - CVE-2026-138164
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Gammu is the sort of software nobody thinks about until they need it: an open-source utility and library for talking to phones and modems over serial, USB, and AT protocols. It has been packaged in Debian since the early 2000s, it is in Fedora, Ubuntu, Arch, and Homebrew, and it exposes both a command-line tool (`gammu`, `gammu-backup`) and a C library (`libgammu`) that other software links against.

On November 9, 2026, GitHub security advisories were published for a family of memory-corruption bugs fixed in Gammu 1.45.2, all living in the code that parses backup and message files. NVD assigned CVE-2026-138160 through CVE-2026-138164 to them. As of December 5, 2026, a news search for the primary CVE returns nothing. No writeups, no vendor blogs, no coverage of any kind. Meanwhile Debian’s own security tracker shows the vulnerable code still shipping in the current stable release.

## Why this matters more than it looks

Backup files sound boring, but the attack surface is real:

-   `gammu backup` and `gammu restore` round-trip device data through these parsers.
-   `convertbackup` and `gammu convertbackup` convert between backup formats, which is the documented way to migrate data between phones.
-   The decoders also handle MMS files (`readmmsfile`) and SMS exports.
-   Anything that links `libgammu` and feeds it a file inherits every one of these bugs.

The threat model is simple: a crafted backup or MMS file handed to a user, who restores or converts it. That could be a “here’s my old contacts backup” file, a conversion utility on a web form, or a forensic tool that ingests seized device dumps. Stack and heap overflows in file parsers are exactly how you turn a boring desktop tool into code execution.

## The bugs

All of these were fixed in 1.45.2, and the advisories landed 2026-11-09. The interesting ones:

-   **CVE-2026-138160**: stack buffer overflow in `ReadBackupTextLen()`. The function decodes a quoted text value from the backup into a fixed stack buffer, and the length check happens after the decode, not before the copy.
-   **CVE-2026-138161**: buffer overflow in `LoadBackup()`, overlong MD5 value copied into `GSM_Backup.MD5Original`.
-   **CVE-2026-138162**: stack buffer overflow in `ALCATEL_EncodeString()` when restoring an oversized phonebook field.
-   **CVE-2026-138163**: heap buffer overflow in `ReadWAPSettings()` -adjacent backup parsing.
-   **CVE-2026-138164**: stack buffer overflow in `GSM_DecodeMMSFileToMultiPart` via `readmmsfile`, in the MMS header decoder.
-   **GHSA-rhjx-4w5h-q4c5**: out-of-bounds write in `N6510_ReplyGetSMSMessage()`, indexing an `SMS[50]` array by an unbounded frame count from a hostile reply. This one is not a file parser, it is the device protocol path, so a malicious or compromised device (or anything else on the wire) can trigger it.

Let’s look at the actual vulnerable code, because the pattern is instructive. From `libgammu/service/backup/backtext.c` in 1.45.1:

```c
static gboolean ReadBackupTextLen(INI_Section *file_info, const char *section,
        const char *myname, char *myvalue, const size_t maxlen,
        const gboolean UseUnicode)
{
    unsigned char paramname[10000],*readvalue, decodedvalue[10000];
    ...
    if (UseUnicode) {
        EncodeUnicode(paramname,myname,strlen(myname));
        readvalue = INI_GetValue(file_info, section, paramname, UseUnicode);
        if (readvalue!=NULL) {
            DecodeUnicodeSpecialChars(decodedvalue, readvalue+2);
            if ((UnicodeLength(decodedvalue) + 1) * 2 >= maxlen) {
                decodedvalue[maxlen - 1] = 0;
                decodedvalue[maxlen - 2] = 0;
                dbgprintf(NULL, "String too long!\n");
                ret = FALSE;
            }
            CopyUnicodeString(myvalue, decodedvalue);
```

`decodedvalue` is a 10,000-byte stack array. `DecodeUnicodeSpecialChars` decodes the file-supplied value into it with no bound. The `maxlen` check happens after the decode, and it checks `decodedvalue` ’s length against `maxlen`, the size of the caller’s buffer, not against the 10,000 bytes of `decodedvalue` itself. `CopyUnicodeString` then copies from `decodedvalue` into `myvalue`. A caller that passes a smaller buffer than the decoded value gets a copy past its end; and the decode into `decodedvalue` itself is unbounded against the file’s supplied length. Classic check-after-write.

The MMS bug is the same genre: `GSM_DecodeMMSFileToMultiPart` decodes header fields into fixed stack buffers sized for what a phone would plausibly send, with no validation that the file respects those sizes.

## A hypothetical PoC sketch

I have not built a full weaponized exploit, and I am not going to. But reproducing the crash is straightforward for anyone who wants to verify the advisory, so here is the shape of it. A minimal trigger for the `ReadBackupTextLen` path needs a backup file with one oversized quoted text field:

```python
# Sketch only. Not a working exploit.
# 1. Take a valid gammu backup file (gammu backup outputs INI-ish text).
# 2. Replace one text field with a value far longer than the
#    destination buffer (start at ~10KB, grow from there).
# 3. Run:  gammu restore crafted.backup
#    or:   gammu convertbackup crafted.backup out.vcs
# 4. Observe the crash in the decoder. Under a debug build or ASan,
#    the overflow is caught at the CopyUnicodeString call site.
```

Running that against 1.45.1 under AddressSanitizer reports the stack overflow; running it against 1.45.2 does not, because the fixed version validates lengths before decoding. That is your negative control. Anyone with a Linux box and ten minutes can confirm both halves of the claim, which is more than most of these advisories ever get.

The protocol bug (GHSA-rhjx-4w5h-q4c5) is harder to trigger safely since it needs a hostile device on the wire, so for that one the advisory and patch diff are the evidence.

## Who is exposed worldwide

This is where the story gets quiet in an uncomfortable way. Gammu is in every major distro. Checking Debian’s security tracker as of today:

-   **Debian bookworm (current stable)**: 1.42.0-8, marked vulnerable, no DSA, postponed.
-   **Debian trixie**: 1.42.0-10, vulnerable, no DSA.
-   **Debian forky/sid**: 1.45.2-1, fixed.

Debian has classified these as low priority (the reasoning is presumably that parsing attacker-supplied backup files is not a network-facing daemon), so stable users will stay on vulnerable code indefinitely. Ubuntu’s CVE page carries the record with the usual per-release status. Fedora and Arch roll forward to 1.45.2, so they are fine. Anyone running an embedded or forensic toolchain that pins libgammu is on their own.

The honest risk framing: this is not wormable. It requires a victim to restore or convert a hostile file, or to connect a hostile device. But “requires a crafted file” has never made file-parser bugs irrelevant; it is the same delivery model as every malicious document attack ever, just with a much more obscure file format that nobody’s email gateway inspects.

## What to do

-   If you run Gammu anywhere, get to 1.45.2 or newer.
-   If you are on Debian stable and need to process untrusted backup or MMS files, either backport 1.45.2 yourself or treat backup files as hostile input: do not restore files from unknown sources, and do the conversion inside a disposable VM.
-   If you link `libgammu` in your own software, you inherit the parsers; check your pinned version.
-   If you run a service that accepts phone backup or MMS files for conversion (there are a few of these online), you are the most exposed party in this whole story, and you should patch today.

## Why nobody wrote about this

Five CVEs and six advisories, published for a package that is in every distro, and the total media coverage as of today is zero results. The likely reasons: the software is unglamorous, the CVE descriptions are dry, the vuldb-sourced NVD records do not name a flashy CVSS score in the headline, and there is no vendor PR push. That is exactly the gap this series exists to fill. Obscure does not mean unimportant; it means nobody is watching.

## References

-   Gammu security advisories: GHSA-74cq-mvwr-5wgm, GHSA-cp4c-2vv3-mrr7, GHSA-3x76-xc9w-q78p, GHSA-fpg3-p6pf-37wc, GHSA-rhjx-4w5h-q4c5 (published 2026-11-09)
-   CVE-2026-138160 through CVE-2026-138164 (NVD)
-   Vulnerable source: `libgammu/service/backup/backtext.c` in Gammu 1.45.1
-   Debian security tracker, source package gammu (bookworm/trixie vulnerable, no DSA as of 2026-12-05)
