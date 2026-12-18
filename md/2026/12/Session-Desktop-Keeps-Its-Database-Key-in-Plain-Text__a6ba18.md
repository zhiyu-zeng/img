---
title: Session Desktop Keeps Its Database Key in Plain Text
source: https://chocapikk.com/posts/2026/session-desktop-database-key-plaintext/
source_host: chocapikk.com
clip_date: 2026-12-18T15:06:17+08:00
trace_id: d8a683f0-eaa2-4f2e-8c4c-12bd6d68d18d
content_hash: ab2cffd047331d1398f021dd58ec2ea53e33232fffe24d87390c5bbde78abb1e
status: synced
tags: []
series: null
feed_source: Chocapikk·漏洞/Android RE
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 0
  failed_urls:
    - /img/session-desktop-database-key-plaintext/cover.png
notion_page_id: 43a75244-d011-8137-b6ce-f53e02e35665
ioc: null
---

![⚠️ 图片托管失败 · Session Desktop Keeps Its Database Key in Plain Text](https://chocapikk.com/img/session-desktop-database-key-plaintext/cover.png) Table of Contents

## TL;DR

Session Desktop keeps your conversations in an encrypted database. Unless you set a password in the app, **the key to that database is written in clear in `config.json`, in the same profile directory**. Anything that can read your files as your user can read every message and every attachment you downloaded, whether it is malware, a backup that leaves your machine, a disk without encryption or someone sitting at your unlocked computer.

This is not a new finding and it is not a CVE. It is a design that Session inherited from Signal Desktop, which had the same one until 2024. But most users do not know it, and the fix on your side is one setting: **set a password in Session**.

I also counted who runs the network that carries the messages. On 6 December 2026 it had 1,230 nodes behind 123 operator addresses, and twelve of those addresses held half of the nodes.

I was curious about how its storage works, so I wrote [session-export](https://github.com/Chocapikk/session-export), a single Go binary that exports conversations to text and JSON, attachments included, while Session is running. It uses no cgo and no SQLCipher library, and the second half of this post explains how.

**Update (December 9, 2026):** Session answered. Their blog post [How Session Desktop Stores Your Data](https://getsession.org/blog/how-session-desktop-stores-your-data) confirms the design and announces two changes, both still in testing. The first one seals the database key with the operating system’s key storage through Electron `safeStorage` ([#2080](https://github.com/session-foundation/session-desktop/pull/2080)), which is what I asked for in [#2074](https://github.com/session-foundation/session-desktop/issues/2074). The second one turns the recovery password banner into a “Secure your account” checklist that asks users to set an app password ([#2081](https://github.com/session-foundation/session-desktop/pull/2081), [#2082](https://github.com/session-foundation/session-desktop/pull/2082)). They say themselves that system key storage is not a complete defense, and that on Linux without a keyring the key stays where it is, so the advice below does not change: set a password in Session.

* * *

## Session Desktop has no export feature

If you want to keep a Session conversation, search it or move it somewhere else, the application gives you nothing. There is no export button and no documented format.

The data is on your disk though. As a security researcher, when an application says its storage is encrypted, I want to see how. So I opened the profile directory to find out what it would take to read it. It took one file.

* * *

## Where Session Desktop stores its database key

On Linux the profile lives in `~/.config/Session`, and four things in it matter.

```text
config.json              <- the key
sql/db.sqlite            <- the encrypted database
sql/db.sqlite-wal        <- its write-ahead log
attachments.noindex/     <- encrypted attachments
```

`config.json` holds a field named `key`, made of 64 hexadecimal characters. That is the raw SQLCipher key of `db.sqlite`. Here is how Session Desktop creates it, in `ts/mains/main_node.ts`.

```typescript
function getDefaultSQLKey() {
  let key = userConfig.get('key');
  if (!key) {
    console.log('key/initialize: Generating new encryption key, since we did not find it on disk');
    // https://www.zetetic.net/sqlcipher/sqlcipher-api/#key
    key = crypto.randomBytes(32).toString('hex');
    userConfig.set('key', key);
  }
  return key as string;
}
```

A random key is generated on first launch and saved in the user configuration file. It is not wrapped by the system keychain, and it is not derived from anything you know.

The attachments are encrypted with a second key, and that one is stored inside the database, in table `items`, row `local_attachment_encrypted_key`. The chain is therefore short. You read `config.json`, you open the database, you read the attachment key, and you open the attachments.

With the SQLCipher command line tool it takes three lines.

```sql
PRAGMA key = "x'<the 64 hex characters from config.json>'";
SELECT count(*) FROM messages;
SELECT body FROM messages ORDER BY sent_at DESC LIMIT 10;
```

I checked this against the Session Desktop 1.18.5 source and against a database created by 1.18.1 on Linux.

> **ELI5:** Your messages are in a locked safe. Session writes the combination on a sticky note and leaves the note on top of the safe. The lock is real, but whoever can reach the safe can also read the note.

* * *

## Who can read your Session messages

End-to-end encryption protects a message while it travels, and onion routing hides who talks to whom. Neither says anything about the copy that sits on your disk afterwards.

For that copy, the encryption protects you from exactly one situation, the one where somebody gets `db.sqlite` without `config.json`. In practice the two files travel together.

Malware that runs as your user gets both. Infostealers are built to collect application profiles in bulk, and a messenger profile with its key in clear is the easy case. A backup gets both as well: if your home directory is synced to a cloud drive or copied to an external disk, the profile and its key leave your machine side by side. The same goes for a disk without full disk encryption, which covers the stolen laptop, the drive sold second-hand and the machine left at a repair shop. Finally, somebody sitting at your unlocked session only needs a few seconds to copy one directory.

I want to be precise about the limits, because this topic attracts exaggeration. An attacker who already runs code as your user can do much more than read a file. They can read the memory of the running application, log your keys and take screenshots, and no local application fully defends against that. My point is not that Session is broken. My point is that the words “encrypted database” suggest a protection that, by default, is not there.

> **ELI5:** The encryption you hear about protects a letter while it is in the mail. It says nothing about the letter once it is in your drawer. Whoever gets into your computer as you can open the drawer: a virus, a copy of your disk, or a person at your keyboard.

### The same design as Signal Desktop before 2024

Session Desktop started as a fork of Signal Desktop, and this is where the design comes from.

In 2018, BleepingComputer [reported](https://www.bleepingcomputer.com/news/security/signal-desktop-leaves-message-decryption-key-in-plain-sight/) that Signal Desktop left its database key in clear in `config.json`. Signal answered that the database key was never intended to be a secret. The subject came back in July 2024, and this time Signal [changed it](https://www.bleepingcomputer.com/news/security/signal-downplays-encryption-key-flaw-fixes-it-after-x-drama/). The key is now protected with Electron’s `safeStorage` API, which hands it to the operating system’s keychain.

That is still not a perfect answer. On Windows, `safeStorage` relies on DPAPI, which protects against the other users of the machine and not against a program running as you. But it is a step that Session Desktop has not taken.

I am not the first to notice either. [RyanTech00](https://github.com/RyanTech00/session-desktop-forensics) documented the clear text key in a forensic study in December 2025, and both [VityaSchel](https://github.com/VityaSchel/session-data-export) and [amanverasia](https://github.com/amanverasia/session-cli) published tools that read the database before I did.

> **ELI5:** Signal’s desktop app did the same thing for years. People pointed it out in 2018 and again in 2024, and the second time Signal fixed it. Session was built from Signal’s code and still works the old way.

* * *

## What about Session on Android and iOS

On a phone the picture is different, and I read the source of both applications to check.

On Android, the database secret is also 32 random bytes, but it is never stored as is. It is sealed with an AES-GCM key that lives in the Android Keystore, and only the sealed form is written to the application’s preferences.

```kotlin
private fun createAndStoreDatabaseSecret(): DatabaseSecret {
    val secret = ByteArray(32)
    Util.SECURE_RANDOM.nextBytes(secret)

    val databaseSecret = DatabaseSecret(secret)
    prefs[keyEncryptedSecret] = KeyStoreHelper.seal(databaseSecret.asBytes())
    return databaseSecret
}
```

A key held by the Keystore cannot be exported from the device, so copying the application’s files is not enough to open the database.

On iOS, the SQLCipher key is kept in the Keychain under the name `GRDBDatabaseCipherKeySpec`, with the attribute `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`. It cannot be read before the first unlock that follows a reboot, and it is bound to that device.

On both systems the sandbox adds a second wall, because another application cannot read Session’s files at all unless the phone is rooted or jailbroken.

The sandbox protects the files, though, not the screen. On Android, an application that the user allowed as an accessibility service does not need the database at all, because it reads the messages once they are decrypted and displayed. I covered this in [Android’s AccessibilityService: A Single Toggle to Total Device Control](https://chocapikk.com/posts/2026/android-a11y-god-mode/), where I dumped the interface of 14 messaging applications on a real device. Session was one of them, and its whole visible conversation was readable, with no root and no exploit. So a phone is the better place for your messages at rest, and it is still only as safe as the applications you gave that permission to.

So on a phone, reading the conversations means holding the unlocked phone and opening the application. On a desktop, it means reading two files. That is why an export tool like mine is possible on a computer and not really on a phone.

It also means that a conversation is only as protected as the least protected device that holds a copy of it. This is true of every messenger with a desktop client, and it is a good reason for everyone in a conversation to set a password in Session.

> **ELI5:** On a phone, the key is kept in a vault that belongs to the phone, and other apps cannot take it out. On a computer, it is in an ordinary file. Same app, very different protection.

* * *

## How to protect your Session Desktop messages

The measure that matters most is to set a password in Session. When you do, Session rekeys the database with that password and writes `"dbHasPassword": true` in `config.json`. The old `key` field stays in the file, but it no longer opens anything. Since the attachment key lives inside the database, the attachments are covered too. Without the password the profile is unreadable, by my tool or by any other.

The second measure is to encrypt your disk, with LUKS, FileVault or BitLocker. It covers the stolen laptop and the second-hand drive, and it does so for every application at once. Locking your session when you walk away belongs in the same category. It is obvious, and it is still easy to forget.

Then think about where the profile is copied. Keep it out of synced folders and unencrypted backups, or back it up knowing that the copy is as readable as the original. For the things that should not stay, use disappearing messages, because what is not in the database cannot be read from it.

A password in Session does not help against malware that runs while the application is unlocked. It helps against everything that reads your files while it is closed, which is most of what I described above.

> **ELI5:** Set a password in Session. The sticky note stops working, because the combination is now in your head. Then encrypt your disk and lock your screen when you leave.

* * *

## Who runs the Session network nodes

While I was at it, I wanted to check a second claim. Session routes its traffic through three relays, in the way Tor does, and says that these relays are run by the community. Anyone can run one, as long as they lock 25,000 SESH, the token of the project, as a stake. That raises an obvious question. If the entry ticket is paid in a token that the project issued itself, who actually holds the nodes?

I could not find a published answer, so I measured it. The list of nodes is public, because every client downloads it from the seed servers. One request returns all of them with their operator address, their IP address and the people who funded them.

```bash
curl -sk https://seed1.getsession.org/json_rpc \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":0,"method":"get_n_service_nodes",
       "params":{"fields":{"operator_address":true,"public_ip":true,
       "contributors":true,"active":true}}}'
```

The `-k` flag is there because the seed servers use a certificate that the application pins instead of a public one.

On 6 December 2026 the three seed servers gave the same answer: 1,230 active nodes, for 30.75 million tokens staked. That is fewer than the 1,580 or the “2,200+” I found quoted in promotional texts.

Those 1,230 nodes belong to 123 operator addresses. The largest one runs 139 nodes by itself, 11.3% of the network, and funded all of them alone, which means 3.475 million tokens. The second one runs 84 nodes, every one of them behind a single IP address at Hetzner, and funded by several contributors, which looks like a staking service. After that the curve is steep. Six addresses hold a third of the network, twelve hold half of it, and twenty hold two thirds. At the other end, 55 operators run exactly one node.

The hosting is concentrated too. The 1,230 nodes sit on 722 IP addresses, and 587 of them share their address with at least one other node. OVH hosts 25.4% of the network, Hetzner 24.1%, Contabo 13.0% and ReliableSite 8.8%. Four companies host 71% of the relays.

Three limits apply to these numbers, and they pull in opposite directions. An operator address is not a person. One person can use several addresses, so the real concentration can only be higher than what I measured. In the other direction, one address can be a service that runs nodes for many small holders, as the 84 nodes on one IP suggest. Finally, no public list links an address to the foundation, the team or an early investor, so I cannot name who is behind each operator.

There is one thing the public records do show, though. The three seed servers are the official entry points of the network, the ones the application is shipped with. On the day of the measurement, `seed2.getsession.org` resolved to `37.27.236.229`, and that same IP address hosted 19 nodes of the largest operator. Another of its addresses, `104.243.40.38`, which hosted 8 more of its nodes, is named `angus.oxen.io` in both directions of the DNS. Oxen is the project that Session comes from. Finally, `seed3.getsession.org` resolved to `185.150.191.51`, an address that hosted 17 nodes of the fourth largest operator, which runs 47 in total.

An IP address shared with an official server is not a signature. It tells you that the nodes and the seed server sit on the same machine, or at least behind the same administrator, and nothing more. But it is hard to read it as a coincidence, and it puts 186 nodes, 15.1% of the network, on infrastructure shared with the official servers of the project. For the record, a [post on the Oxen blog](https://oxen.io/helicopter-foundation-letting-our-decentralised-network-fly-on-its-own) said in April 2021 that the foundation “can never run more than 10 per cent of the service node network”. I do not know whether that rule still exists, or who exactly is behind these addresses. I only know that the largest operator is at 11.3%.

To be fair, the client does defend against the crudest case. When it builds a path, it never takes two relays from the same /24 network, so 84 nodes behind one address can only ever fill one of the three hops. That does not help against an operator that spreads over several networks, and the largest one is already on nine.

So the answer to “does Session run all the nodes” is no. Most operators show no link to the project. The answer to “is it as decentralised as a thousand nodes suggests” is also no. Twelve operators hold half of the relays, four hosting companies hold most of the machines, and the list of who is behind which address does not exist. On Tor, that kind of list is public and has been studied for years.

> **ELI5:** Session passes your messages through three mailmen so that no single one knows both who you are and who you write to. That only works if the three mailmen do not work for the same boss. There are 1,230 mailmen, but twelve bosses employ half of them, and nobody publishes who the bosses are.

* * *

## Decrypting a SQLCipher 4 database in pure Go

Now the technical part. I wanted a single binary that anyone can install, which meant avoiding cgo.

Every Go binding for SQLCipher that I found needs cgo, because it compiles the C library into the program. That requires a C compiler on the machine for `go install`, and one build per platform for the releases.

But I only need to read, and I already work on a private copy of the files. So I do not need a SQLCipher engine at all. I need to turn an encrypted file into a plain SQLite file, and after that any SQLite reader does the job. [modernc.org/sqlite](https://pkg.go.dev/modernc.org/sqlite) is one, written in pure Go.

The SQLCipher 4 format is small. The file is cut into pages of 4096 bytes. The first 16 bytes of the file are a salt, which takes the place of the `SQLite format 3\0` magic string. The last 80 bytes of every page are reserved for a 16 byte IV and a 64 byte HMAC-SHA512, and the rest of the page is encrypted with AES-256-CBC. The HMAC covers the ciphertext, the IV and the page number, and its key is derived from the encryption key with PBKDF2 over the salt XORed with `0x3a`.

Everything needed is in the Go standard library. This is the function that decrypts one page.

```go
func (k *keys) decryptPage(dst, src []byte, pgno uint32) error {
	start := 0
	if pgno == 1 {
		start = SaltSize // the salt is not encrypted
	}
	end := PageSize - reserveSize
	iv := src[end : end+ivSize]
	want := src[end+ivSize:]
	if !hmac.Equal(k.pageMAC(src[start:end+ivSize], pgno), want) {
		return fmt.Errorf("page %d failed authentication", pgno)
	}
	clear(dst)
	cipher.NewCBCDecrypter(k.enc, iv).CryptBlocks(dst[start:end], src[start:end])
	if pgno == 1 {
		copy(dst, sqliteMagic) // put the SQLite header back
	}
	return nil
}
```

Every page is authenticated before it is decrypted. A wrong key fails on page 1 with a clear error and never produces garbage.

The password case follows the SQLCipher rules. A normal password goes through PBKDF2-HMAC-SHA512 with 256000 iterations and the file’s salt. A password made only of hexadecimal digits is passed by Session as a blob literal, which SQLCipher reads as a raw key when it has 64 digits. The tool handles both.

> **ELI5:** The database is a book where every page is scrambled and stamped with a seal. I check the seal of each page, unscramble it, and end up with a normal book that normal tools can read. No special library needed.

### Reading the SQLite write-ahead log

This is the part that the simple scripts miss.

Session keeps its database in WAL mode. Recent writes are not in `db.sqlite`. They sit in `db.sqlite-wal` until a checkpoint moves them. If you decrypt only the main file while Session is running, you get a database that is minutes or hours old, and sometimes an inconsistent one.

So the tool reads the log too. Its frames contain encrypted pages, in the same format as the main file. The reader walks the frames, checks the salts and the cumulative checksum of each one, and keeps a page only when the transaction that wrote it reached a commit frame.

```
pending[pgno] = off + walFrameHdrSize
pendingCount++
if commit := binary.BigEndian.Uint32(frame[4:8]); commit != 0 {
	for p, o := range pending {
		frames[p] = o
	}
	clear(pending)
	applied += pendingCount
	pendingCount = 0
	dbPages = commit
}
```

Frames that come after the last valid commit are ignored, exactly as SQLite ignores them. The output is what a reader connected to the live database would have seen.

Two details make the result usable. Session can write while I copy, so the tool compares the size and the modification time of both files before and after the copy, and starts again if either of them moved. The decrypted file is also marked as a rollback-journal database in its header, at bytes 18 and 19, so that opening it never goes looking for a log that no longer exists.

To trust the result, I gave the same files to my reader and to SQLCipher 4.4.2, on a real profile with Session running. The row counts and the content checksums of every table were identical, and `PRAGMA integrity_check` answered `ok`.

> **ELI5:** Session first writes new messages in a notebook, and copies them into the big book later. If you only read the big book, you miss the latest messages. So I read the notebook too, but only the pages that are finished.

* * *

## Decrypting Session attachments as a stream

The files in `attachments.noindex/` are encrypted with libsodium’s `crypto_secretstream_xchacha20poly1305`, as a 24 byte header followed by the data.

Session encrypts a whole attachment as one single chunk. The libsodium API decrypts a chunk in one call, so the usual libraries need the complete file in memory twice, once encrypted and once decrypted. For a video of several hundred megabytes that is not acceptable.

So I implemented the pull side of that single chunk as a stream, on top of `golang.org/x/crypto`. HChaCha20 over the key and the first 16 bytes of the header gives a subkey. The nonce is a counter set to 1, followed by the last 8 bytes of the header. Block 0 of the ChaCha20 keystream is the one-time Poly1305 key, block 1 encrypts the tag byte, and the message starts at block 2. From there the ciphertext goes through the MAC and the cipher 64 KiB at a time, so the memory used does not depend on the size of the file.

The MAC sits at the end of the chunk, which means nothing is authenticated until the last byte is read. The export therefore reads each attachment twice. The first pass only checks the MAC. The second pass decrypts to a temporary file, which takes its final name once it is complete. A damaged file or a wrong key writes nothing, and plaintext that was not authenticated never reaches the output directory.

The implementation is checked against vectors produced by libsodium itself, and a test verifies that decrypting a 48 MiB attachment allocates less than 1 MiB.

> **ELI5:** A big video is locked as one single block. The usual tools load the whole block in memory to unlock it. I unlock it piece by piece, check the seal first, and only keep the result if the seal is intact.

* * *

## session-export: export Session conversations to JSON and text

The tool installs with one command.

```bash
go install github.com/Chocapikk/session-export/cmd/session-export@latest
```

If you do not have Go, there are prebuilt binaries for Linux, macOS and Windows on the [release page](https://github.com/Chocapikk/session-export/releases).

It has three commands. `list` shows your conversations, `export` writes them to a directory, and `watch` exports again each time the database changes.

```bash
session-export list
session-export export --all --out ./export
session-export export --conv <id-or-name> --out ./export
session-export watch  --conv <id-or-name> --out ./export --interval 120
```

Each conversation becomes a `conversation.json` and a `conversation.txt`, with its replies, reactions, link previews, voice messages, calls and group events, and its attachments are decrypted next to them. The tool runs while Session is open and never writes to the profile. It is incremental, so a second run only writes what changed and tells you when nothing did. When the profile has a password it asks for it and never stores it. When it meets a database layout it does not know, it refuses it instead of misreading it.

It has no network access, no hidden mode, and it cannot import anything back into Session.

There is one thing to know before you use it. **The exported files are not encrypted.** You are moving your conversations from a database that a password can protect to plain files that nothing protects. Store them somewhere you trust.

> **ELI5:** One program, nothing else to install. It copies your conversations out of Session into normal files you can read, and the next time it only adds what is new. Those files are not locked, so be careful where you keep them.

* * *

## Why the MVT licence and not MIT

A tool that reads private conversations is dual use, and I would rather say it than pretend otherwise. Run on your own profile, it is an export tool. Run on somebody else’s computer, it is something else.

It does not add a capability. The key is in clear, so anyone with access to the files can already do this with three lines of SQL. But it makes it convenient, and that is a responsibility.

So the tool is not under MIT. It is under the [MVT License 1.1](https://license.mvt.re/1.1/), the licence written for Amnesty International’s Mobile Verification Toolkit. It is the Mozilla Public License 2.0 with one addition: the software may only be used when the person whose data is read has given explicit and informed consent, free from any coercion.

A licence does not stop someone who has already decided to spy on another person. It does state, in the one place that carries legal weight, what this tool is for.

> **ELI5:** The licence says you may use this tool only if the person whose messages are read agrees. It does not stop a bad person, but it makes the rule official.

* * *

## Conclusion

If you use Session Desktop, open its settings and set a password. It takes ten seconds, and it changes the answer to “who can read my messages if they get my files” from “anyone” to “nobody without the password”.

If you build a desktop application that stores secrets, remember that a key saved next to the data it protects is not encryption at rest. Use the system keychain, or derive the key from something the user knows.

If you want an export of your own Session data, there is [session-export](https://github.com/Chocapikk/session-export).
