---
title: Playing Whack-a-Mole with Syslinux
source: https://sigma-star.at/blog/2026/12/playing-whack-a-mole-with-syslinux/
source_host: sigma-star.at
clip_date: 2026-12-08T19:52:11+08:00
trace_id: f53febd1-aaf3-4c8a-9d08-c8766ec3b400
content_hash: 309916d22300eeade354d448490284691dd693e13c5cc662b51dfd83bcfeec60
status: imaged
tags: []
series: null
feed_source: sigma star·嵌入式/TrustZone
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: null
ioc: null
---

Recently we implemented a new boot setup for an embedded Linux system based on Debian. The target was a bit uncommon. It was x86-based and had no UEFI support, so we had to implement classic BIOS boot.

The build system had to produce a ready-to-flash image for the SD card. That’s a common requirement, but it came with a catch: we had to install the bootloader into that image without root permissions. Modern build systems should never require root, especially when you plan to run them in a CI/CD pipeline.

We picked Syslinux [1](#fn:1). It’s a bit old, but it still works and has served us well in the past. It also has a boot-once feature, which we knew from an older project. Boot-once lets you implement an update concept with a fallback to the old known-good system.

The `syslinux` man page documents a `--once` flag for this. But on our Debian-based system the command refused to work on the FAT-formatted `/boot` partition. So where did the flag go? Finding it felt like a game of whack-a-mole: every answer we found raised the next question.

## FAT as Boot Filesystem

Syslinux can boot from ext4 as well as from FAT (and many other filesystems), so why did we pick FAT for `/boot`?

The installer for ext2/3/4 is `extlinux`. It installs the bootloader into a directory of a mounted filesystem. Mounting a filesystem needs root, so `extlinux` can’t install into a disk image during an unprivileged build.

The installer for FAT is `syslinux`. The packaged variant uses mtools [2](#fn:2), which reads and writes a FAT filesystem straight inside an image file. Nothing has to be mounted, and so nobody has to be root:

```bash
syslinux --install --offset $OFFSET disk.img
```

Here `$OFFSET` is the start of the boot partition inside the image, in bytes. So a FAT boot partition lets us build the image without root permissions.

## syslinux --once On The Target

We started with Debian’s `syslinux` package, which ships a 6.04 snapshot. Installing into an image file worked without root. Setting the boot-once entry on the target did not:

```terminal
$ syslinux --once=test /dev/mmcblk0p1
At least one specified option not yet implemented for this installer.
```

#### The Role of boot-once

Syslinux keeps a small data area at the end of `ldlinux.sys`, the auxiliary data vector (ADV). `--once=<label>` stores a command in the ADV. On the next boot the bootloader runs that command instead of the default entry and clears it again. This makes it a good fit for testing a freshly installed update.

## A Flag That Never Worked?

“Not yet implemented” sounds like a feature that is still missing. At first, everything we found supported that reading.

-   The man page and `syslinux --help` both list `--once`.
-   The release notes of Syslinux 4.00 announce “Full ADV support for Syslinux, to boot-once and MENU SAVE works” [3](#fn:3).
-   A mailing list post from 2014 reports the same error message, without a solution [4](#fn:4).
-   Neither Debian nor the other distributions we checked carry a patch that touches boot-once, as far as their patch lists show.

The source code of the installer confirmed it. This is the check in `mtools/syslinux.c`:

```c
    if (opt.sectors || opt.heads || opt.reset_adv || opt.set_once
	|| (opt.update_only > 0) || opt.menu_save) {
	fprintf(stderr,
		"At least one specified option not yet implemented"
		" for this installer.\n");
	exit(1);
    }
```

The same check is already present in release 4.00 from June 2010, more than 16 years ago. So we concluded that `syslinux --once` had never worked on FAT, in any release. Case closed?

## Our Old Project

Then we thought of that older project again. It is ten years old, and it uses Syslinux too. Its update script contradicted our first conclusion: it does use `--once`. This is the script:

```bash
#!/bin/sh
set -e
...
mkdir -p /cf/$VERSION
cp linux /cf/$VERSION/
cp rootfs.sfs /cf/$VERSION/
cp boot.cfg /cf/$VERSION/
cp boot.cfg /cf/test.cfg
syslinux --once=test /dev/sda1
sync
```

That system runs Syslinux 5.10, and its updates have worked for years. A flag that never worked can’t be responsible for that. At least we couldn’t remember an unhappy customer with a broken update concept. We had to look closer.

## Two Programs, One Name

The message says “for *this* installer”, and that turned out to be the clue. Syslinux ships two Linux installers for FAT, and both build a binary named `syslinux`.

|     | `mtools/syslinux` | `linux/syslinux` |
| --- | --- | --- |
| Access to the filesystem | via mtools, works on image files | mounts the partition itself |
| Needs root | no  | yes |
| `--once` | rejected | implemented |

The second one is also known as `syslinux-nomtools`. Its source, `linux/syslinux.c`, contains what the mtools variant lacks:

```c
/*
 * Modify the ADV of an existing installation
 */
int modify_existing_adv(const char *path)
{
    if (opt.reset_adv)
	syslinux_reset_adv(syslinux_adv);
    else if (read_adv(path, "ldlinux.sys") < 0)
	return 1;

    if (modify_adv() < 0)
	return 1;

    if (write_adv(path, "ldlinux.sys") < 0)
	return 1;

    return 0;
}
```

After mounting the partition, `main()` calls it when the user passes `--once`:

```c
    /* update ADV only ? */
    if (opt.update_only == -1) {
	if (opt.reset_adv || opt.set_once) {
	    modify_existing_adv(ldlinux_path);
	    do_umount(mntpath, mnt_cookie);
	    sync();
	    rmdir(mntpath);
	    exit(0);
	[...]
```

We found this code in 4.00, 5.10, and 6.04. So why do both programs advertise the flag? All installers share one option parser, `libinstaller/syslxopt.c`, and with it one usage text:

```c
    {"once", 1, NULL, OPT_ONCE},
    {"clear-once", 0, NULL, 'O'},
```

The mtools variant parses `--once` just fine and then refuses to act on it.

## Hidden in the Build Command Line

One question remained: how did the old system end up with the other `syslinux`? The top-level `Makefile` builds both installers but installs only the mtools variant into `/usr/bin`:

```makefile
IOBJECTS = $(ITARGET) \
	utils/gethostip utils/isohybrid utils/mkdiskimage \
	mtools/syslinux linux/syslinux extlinux/extlinux
ISUBDIRS = libinstaller mtools linux extlinux utils

# Things to install in /usr/bin
INSTALL_BIN   =	mtools/syslinux
```

That’s what distributions package. The old project builds Syslinux on its own, with a long cross-compile line. Two overrides hide in the middle of it:

```bash
$(MAKE) [...] \
    IOBJECTS="linux/syslinux" ISUBDIRS="libinstaller linux" \
    -C $(SYSLINUX_SRCDIR) installer
```

They drop the mtools variant and build only `linux/syslinux`.

## The Solution: extlinux --once

We could have copied the old build line and shipped a self-built `linux/syslinux`. But there is a simpler way, and Debian already packages it: `extlinux`.

Yes, that’s the tool we ruled out for installing, because it needs a mounted filesystem and mounting needs root. Setting boot-once is a different situation. On a running system the update script runs as root, and the boot partition is mounted anyway.

Despite its name, `extlinux` isn’t limited to ext2/3/4 either. It also accepts a mounted FAT filesystem, so it works on the boot partition that the mtools `syslinux` installed. This is the start of `main()` in `extlinux/main.c`:

```c
    if (opt.update_only == -1) {
	if (opt.reset_adv || opt.set_once || opt.menu_save)
	    return modify_existing_adv(opt.directory);
	else
	    usage(EX_USAGE, MODE_EXTLINUX);
    }
```

With `--once` and nothing else, `extlinux` installs nothing. It only rewrites the ADV in the `ldlinux.sys` of the given directory. So the update script on the new system sets boot-once like this:

```bash
extlinux --once=test /boot
```

We tested it on the mounted boot filesystem, and it works perfectly fine. The next boot starts the `test` entry, and the one after that returns to the default. `extlinux --clear-once /boot` cancels a pending entry.

So we need two tools, but both come straight from the distribution:

-   **Installing into an image without root:** `syslinux`, the mtools variant.
-   **Boot-once on the running system:** `extlinux --once=<label> <directory>` on the mounted boot filesystem.

**Note:** the release notes of Syslinux 6.03 list an ADV fix that “should fix uses of the ADV, including `--once` ”. If you use a 6.x release, use 6.03 or later.

## Conclusion

Nothing was removed and nothing regressed. The flag was in a different program all along. Several things kept that well hidden, and each one was another mole to whack:

-   Both installers build a binary named `syslinux`.
-   Both show the same help text, and the man page lists `--once` without a hint.
-   The error message suggests a missing feature, not a different tool.
-   The 4.00 release notes promise boot-once for Syslinux and don’t say for which installer.
-   On the old system, two `make` variable overrides in a long build line selected the variant.

The fix needs no patch and no custom build: `extlinux --once` on the mounted boot filesystem does the job. And when a tool behaves differently on two systems, we now check first whether it’s the same tool.

We hope this journey amused you for a few minutes. It kept us busy for hours until we reached the happy ending.
