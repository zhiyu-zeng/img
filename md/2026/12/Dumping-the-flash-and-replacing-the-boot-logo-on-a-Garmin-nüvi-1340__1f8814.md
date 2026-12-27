---
title: Dumping the flash and replacing the boot logo on a Garmin nüvi 1340
source: https://noh.am/en/posts/garmin-2/
source_host: noh.am
clip_date: 2026-12-28T06:24:17+08:00
trace_id: 5d1a3643-be4b-40e2-8df7-28557bcb4f46
content_hash: efa4c5f8b6f2a1432fb676f4ede7d632de07f36c50da79a4162cfbda5edc1bf2
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 44375244-d011-8173-8432-f910a6c1f3bc
ioc:
  cves: []
  cwes: []
  hashes:
    - 1ac4a59cfe38950a579ea9a86256ddb0a8839fd0a6549551a0bc58e15c17db45
    - 7a3e41257e97dc758b9269b2e7f83b2fed4522eccb771c682b2a4deeb596bb84
    - e6d1ba04075eadca1cbc08829ef7f860aefebca946d0d81a9b18842e95cde71f
  domains: []
  tools: []
  techniques: []
---

In [part 1](https://noh.am/en/posts/garmin/), I unpacked the nüvi 1340 firmware and reversed the `Ldr.bin` loader that runs code from the SD card. This part covers the next steps: dumping the flash, replacing the boot logo and running my first custom ARM payload. Bad Apple and Doom will be covered in parts 3 and 4.

## Dumping the flash

Before modifying anything, I wanted a full backup. Since the SD loader is already present in the stock firmware, I only had to put the stock `Ldr.bin` and a script in `/Volumes/GARMIN/Garmin/Updater/0972/`. I pre-created `dump/regions/` on the card and wrote a script with one `rrgn` per region, 0 through 255:

```bash
% tree /Volumes/GARMIN
/Volumes/GARMIN
├── dump
│   └── regions
└── Garmin
    └── Updater
        └── 0972
            ├── Ldr.bin
            └── update.txt
```

The script was 258 lines: `write_last_id,1`, one `rrgn` per region such as `rrgn,41,1:/dump/regions/041_nv.bin`, and a final `reboot`. Here is the complete file:

Click to expand the full 256-region dump script

```txt
write_last_id,1
rrgn,41,1:/dump/regions/041_nv.bin
rrgn,5,1:/dump/regions/005_boot_blk.bin
rrgn,14,1:/dump/regions/014_fw_all.bin
rrgn,127,1:/dump/regions/127_resources.bin
rrgn,158,1:/dump/regions/158_extra.bin
rrgn,43,1:/dump/regions/043_boot_phys.bin
rrgn,12,1:/dump/regions/012_boot_virtual.bin
rrgn,154,1:/dump/regions/154_nv2.bin
rrgn,48,1:/dump/regions/048_filesystem_raw.bin
rrgn,0,1:/dump/regions/000.bin
rrgn,1,1:/dump/regions/001.bin
rrgn,2,1:/dump/regions/002.bin
rrgn,3,1:/dump/regions/003.bin
rrgn,4,1:/dump/regions/004.bin
rrgn,6,1:/dump/regions/006.bin
rrgn,7,1:/dump/regions/007.bin
rrgn,8,1:/dump/regions/008.bin
rrgn,9,1:/dump/regions/009.bin
rrgn,10,1:/dump/regions/010.bin
rrgn,11,1:/dump/regions/011.bin
rrgn,13,1:/dump/regions/013.bin
rrgn,15,1:/dump/regions/015.bin
rrgn,16,1:/dump/regions/016.bin
rrgn,17,1:/dump/regions/017.bin
rrgn,18,1:/dump/regions/018.bin
rrgn,19,1:/dump/regions/019.bin
rrgn,20,1:/dump/regions/020.bin
rrgn,21,1:/dump/regions/021.bin
rrgn,22,1:/dump/regions/022.bin
rrgn,23,1:/dump/regions/023.bin
rrgn,24,1:/dump/regions/024.bin
rrgn,25,1:/dump/regions/025.bin
rrgn,26,1:/dump/regions/026.bin
rrgn,27,1:/dump/regions/027.bin
rrgn,28,1:/dump/regions/028.bin
rrgn,29,1:/dump/regions/029.bin
rrgn,30,1:/dump/regions/030.bin
rrgn,31,1:/dump/regions/031.bin
rrgn,32,1:/dump/regions/032.bin
rrgn,33,1:/dump/regions/033.bin
rrgn,34,1:/dump/regions/034.bin
rrgn,35,1:/dump/regions/035.bin
rrgn,36,1:/dump/regions/036.bin
rrgn,37,1:/dump/regions/037.bin
rrgn,38,1:/dump/regions/038.bin
rrgn,39,1:/dump/regions/039.bin
rrgn,40,1:/dump/regions/040.bin
rrgn,42,1:/dump/regions/042.bin
rrgn,44,1:/dump/regions/044.bin
rrgn,45,1:/dump/regions/045.bin
rrgn,46,1:/dump/regions/046.bin
rrgn,47,1:/dump/regions/047.bin
rrgn,49,1:/dump/regions/049.bin
rrgn,50,1:/dump/regions/050.bin
rrgn,51,1:/dump/regions/051.bin
rrgn,52,1:/dump/regions/052.bin
rrgn,53,1:/dump/regions/053.bin
rrgn,54,1:/dump/regions/054.bin
rrgn,55,1:/dump/regions/055.bin
rrgn,56,1:/dump/regions/056.bin
rrgn,57,1:/dump/regions/057.bin
rrgn,58,1:/dump/regions/058.bin
rrgn,59,1:/dump/regions/059.bin
rrgn,60,1:/dump/regions/060.bin
rrgn,61,1:/dump/regions/061.bin
rrgn,62,1:/dump/regions/062.bin
rrgn,63,1:/dump/regions/063.bin
rrgn,64,1:/dump/regions/064.bin
rrgn,65,1:/dump/regions/065.bin
rrgn,66,1:/dump/regions/066.bin
rrgn,67,1:/dump/regions/067.bin
rrgn,68,1:/dump/regions/068.bin
rrgn,69,1:/dump/regions/069.bin
rrgn,70,1:/dump/regions/070.bin
rrgn,71,1:/dump/regions/071.bin
rrgn,72,1:/dump/regions/072.bin
rrgn,73,1:/dump/regions/073.bin
rrgn,74,1:/dump/regions/074.bin
rrgn,75,1:/dump/regions/075.bin
rrgn,76,1:/dump/regions/076.bin
rrgn,77,1:/dump/regions/077.bin
rrgn,78,1:/dump/regions/078.bin
rrgn,79,1:/dump/regions/079.bin
rrgn,80,1:/dump/regions/080.bin
rrgn,81,1:/dump/regions/081.bin
rrgn,82,1:/dump/regions/082.bin
rrgn,83,1:/dump/regions/083.bin
rrgn,84,1:/dump/regions/084.bin
rrgn,85,1:/dump/regions/085.bin
rrgn,86,1:/dump/regions/086.bin
rrgn,87,1:/dump/regions/087.bin
rrgn,88,1:/dump/regions/088.bin
rrgn,89,1:/dump/regions/089.bin
rrgn,90,1:/dump/regions/090.bin
rrgn,91,1:/dump/regions/091.bin
rrgn,92,1:/dump/regions/092.bin
rrgn,93,1:/dump/regions/093.bin
rrgn,94,1:/dump/regions/094.bin
rrgn,95,1:/dump/regions/095.bin
rrgn,96,1:/dump/regions/096.bin
rrgn,97,1:/dump/regions/097.bin
rrgn,98,1:/dump/regions/098.bin
rrgn,99,1:/dump/regions/099.bin
rrgn,100,1:/dump/regions/100.bin
rrgn,101,1:/dump/regions/101.bin
rrgn,102,1:/dump/regions/102.bin
rrgn,103,1:/dump/regions/103.bin
rrgn,104,1:/dump/regions/104.bin
rrgn,105,1:/dump/regions/105.bin
rrgn,106,1:/dump/regions/106.bin
rrgn,107,1:/dump/regions/107.bin
rrgn,108,1:/dump/regions/108.bin
rrgn,109,1:/dump/regions/109.bin
rrgn,110,1:/dump/regions/110.bin
rrgn,111,1:/dump/regions/111.bin
rrgn,112,1:/dump/regions/112.bin
rrgn,113,1:/dump/regions/113.bin
rrgn,114,1:/dump/regions/114.bin
rrgn,115,1:/dump/regions/115.bin
rrgn,116,1:/dump/regions/116.bin
rrgn,117,1:/dump/regions/117.bin
rrgn,118,1:/dump/regions/118.bin
rrgn,119,1:/dump/regions/119.bin
rrgn,120,1:/dump/regions/120.bin
rrgn,121,1:/dump/regions/121.bin
rrgn,122,1:/dump/regions/122.bin
rrgn,123,1:/dump/regions/123.bin
rrgn,124,1:/dump/regions/124.bin
rrgn,125,1:/dump/regions/125.bin
rrgn,126,1:/dump/regions/126.bin
rrgn,128,1:/dump/regions/128.bin
rrgn,129,1:/dump/regions/129.bin
rrgn,130,1:/dump/regions/130.bin
rrgn,131,1:/dump/regions/131.bin
rrgn,132,1:/dump/regions/132.bin
rrgn,133,1:/dump/regions/133.bin
rrgn,134,1:/dump/regions/134.bin
rrgn,135,1:/dump/regions/135.bin
rrgn,136,1:/dump/regions/136.bin
rrgn,137,1:/dump/regions/137.bin
rrgn,138,1:/dump/regions/138.bin
rrgn,139,1:/dump/regions/139.bin
rrgn,140,1:/dump/regions/140.bin
rrgn,141,1:/dump/regions/141.bin
rrgn,142,1:/dump/regions/142.bin
rrgn,143,1:/dump/regions/143.bin
rrgn,144,1:/dump/regions/144.bin
rrgn,145,1:/dump/regions/145.bin
rrgn,146,1:/dump/regions/146.bin
rrgn,147,1:/dump/regions/147.bin
rrgn,148,1:/dump/regions/148.bin
rrgn,149,1:/dump/regions/149.bin
rrgn,150,1:/dump/regions/150.bin
rrgn,151,1:/dump/regions/151.bin
rrgn,152,1:/dump/regions/152.bin
rrgn,153,1:/dump/regions/153.bin
rrgn,155,1:/dump/regions/155.bin
rrgn,156,1:/dump/regions/156.bin
rrgn,157,1:/dump/regions/157.bin
rrgn,159,1:/dump/regions/159.bin
rrgn,160,1:/dump/regions/160.bin
rrgn,161,1:/dump/regions/161.bin
rrgn,162,1:/dump/regions/162.bin
rrgn,163,1:/dump/regions/163.bin
rrgn,164,1:/dump/regions/164.bin
rrgn,165,1:/dump/regions/165.bin
rrgn,166,1:/dump/regions/166.bin
rrgn,167,1:/dump/regions/167.bin
rrgn,168,1:/dump/regions/168.bin
rrgn,169,1:/dump/regions/169.bin
rrgn,170,1:/dump/regions/170.bin
rrgn,171,1:/dump/regions/171.bin
rrgn,172,1:/dump/regions/172.bin
rrgn,173,1:/dump/regions/173.bin
rrgn,174,1:/dump/regions/174.bin
rrgn,175,1:/dump/regions/175.bin
rrgn,176,1:/dump/regions/176.bin
rrgn,177,1:/dump/regions/177.bin
rrgn,178,1:/dump/regions/178.bin
rrgn,179,1:/dump/regions/179.bin
rrgn,180,1:/dump/regions/180.bin
rrgn,181,1:/dump/regions/181.bin
rrgn,182,1:/dump/regions/182.bin
rrgn,183,1:/dump/regions/183.bin
rrgn,184,1:/dump/regions/184.bin
rrgn,185,1:/dump/regions/185.bin
rrgn,186,1:/dump/regions/186.bin
rrgn,187,1:/dump/regions/187.bin
rrgn,188,1:/dump/regions/188.bin
rrgn,189,1:/dump/regions/189.bin
rrgn,190,1:/dump/regions/190.bin
rrgn,191,1:/dump/regions/191.bin
rrgn,192,1:/dump/regions/192.bin
rrgn,193,1:/dump/regions/193.bin
rrgn,194,1:/dump/regions/194.bin
rrgn,195,1:/dump/regions/195.bin
rrgn,196,1:/dump/regions/196.bin
rrgn,197,1:/dump/regions/197.bin
rrgn,198,1:/dump/regions/198.bin
rrgn,199,1:/dump/regions/199.bin
rrgn,200,1:/dump/regions/200.bin
rrgn,201,1:/dump/regions/201.bin
rrgn,202,1:/dump/regions/202.bin
rrgn,203,1:/dump/regions/203.bin
rrgn,204,1:/dump/regions/204.bin
rrgn,205,1:/dump/regions/205.bin
rrgn,206,1:/dump/regions/206.bin
rrgn,207,1:/dump/regions/207.bin
rrgn,208,1:/dump/regions/208.bin
rrgn,209,1:/dump/regions/209.bin
rrgn,210,1:/dump/regions/210.bin
rrgn,211,1:/dump/regions/211.bin
rrgn,212,1:/dump/regions/212.bin
rrgn,213,1:/dump/regions/213.bin
rrgn,214,1:/dump/regions/214.bin
rrgn,215,1:/dump/regions/215.bin
rrgn,216,1:/dump/regions/216.bin
rrgn,217,1:/dump/regions/217.bin
rrgn,218,1:/dump/regions/218.bin
rrgn,219,1:/dump/regions/219.bin
rrgn,220,1:/dump/regions/220.bin
rrgn,221,1:/dump/regions/221.bin
rrgn,222,1:/dump/regions/222.bin
rrgn,223,1:/dump/regions/223.bin
rrgn,224,1:/dump/regions/224.bin
rrgn,225,1:/dump/regions/225.bin
rrgn,226,1:/dump/regions/226.bin
rrgn,227,1:/dump/regions/227.bin
rrgn,228,1:/dump/regions/228.bin
rrgn,229,1:/dump/regions/229.bin
rrgn,230,1:/dump/regions/230.bin
rrgn,231,1:/dump/regions/231.bin
rrgn,232,1:/dump/regions/232.bin
rrgn,233,1:/dump/regions/233.bin
rrgn,234,1:/dump/regions/234.bin
rrgn,235,1:/dump/regions/235.bin
rrgn,236,1:/dump/regions/236.bin
rrgn,237,1:/dump/regions/237.bin
rrgn,238,1:/dump/regions/238.bin
rrgn,239,1:/dump/regions/239.bin
rrgn,240,1:/dump/regions/240.bin
rrgn,241,1:/dump/regions/241.bin
rrgn,242,1:/dump/regions/242.bin
rrgn,243,1:/dump/regions/243.bin
rrgn,244,1:/dump/regions/244.bin
rrgn,245,1:/dump/regions/245.bin
rrgn,246,1:/dump/regions/246.bin
rrgn,247,1:/dump/regions/247.bin
rrgn,248,1:/dump/regions/248.bin
rrgn,249,1:/dump/regions/249.bin
rrgn,250,1:/dump/regions/250.bin
rrgn,251,1:/dump/regions/251.bin
rrgn,252,1:/dump/regions/252.bin
rrgn,253,1:/dump/regions/253.bin
rrgn,254,1:/dump/regions/254.bin
rrgn,255,1:/dump/regions/255.bin
reboot
```

On boot the device showed the usual loading-maps screen, ran the script and rebooted.

Dumping the flash.

In `update.log` every line is logged with its result:

```text
Parsing "write_last_id,1"
Success
Parsing "rrgn,41,1:/dump/regions/041_nv.bin"
Success
Parsing "rrgn,5,1:/dump/regions/005_boot_blk.bin"
Success
Parsing "rrgn,14,1:/dump/regions/014_fw_all.bin"
Success
Parsing "rrgn,127,1:/dump/regions/127_resources.bin"
Success
Parsing "rrgn,48,1:/dump/regions/048_filesystem_raw.bin"
Success
```

and at the end:

```text
Parsing "rrgn,251,1:/dump/regions/251.bin"
Error
Parsing "rrgn,252,1:/dump/regions/252.bin"
Error
Parsing "rrgn,253,1:/dump/regions/253.bin"
Error
Parsing "rrgn,254,1:/dump/regions/254.bin"
Error
Parsing "rrgn,255,1:/dump/regions/255.bin"
Error
Parsing "reboot"
```

Across the run there were 193 `Success` and 64 `Error` entries. The errors are for regions that do not exist on this unit, which is normal. The regions that actually had content are (they were identified by staring at the raw content or reading the forum posts on [gpspower](https://www.gpspower.net/)):

| Region | Size (KB) | Content |
| --- | --- | --- |
| 5 (`0x05`) | 256 | Boot block |
| 14 (`0x0E`) | 16,384 | Main firmware, GCD `0x02BD` at offset 0, rest `0xFF` |
| 15 (`0x0F`) | 3,840 | All `0xFF` |
| 16 (`0x10`) | 1,024 | Boot-logo `TLV` (next section) |
| 34 (`0x22`) | 128 | Unit ID `F0 A9 2E E1` at offset 0 |
| 41 (`0x29`) | 4,096 | NV data, high entropy |
| 43 (`0x2B`) | 128 | Resident X-LOADER |
| 45 (`0x2D`) | 128 | All `0xFF` |
| 48 (`0x30`) | 1,853,208 | FAT32 filesystem |
| 91 (`0x5B`) | 512 | High entropy |
| 101 (`0x65`) | 128 | All `0xFF` |
| 127 (`0x7F`) | 32,768 | Resources, GCD `0x057F` at offset 0, rest `0xFF` |

The dump matches the downloaded firmware almost perfectly:

-   Region 14 starts with the exact GCD `0x02BD` payload (`fw_all.bin` in the previous post).
-   Region 127 starts with the exact GCD `0x057F` payload (resources in the previous post).
-   Region 5 matches the GCD boot block (`boot.bin` in the previous post).
-   `.System/GUPDATE.GCD` on the device is byte-identical to the downloaded 6.30 GCD.
-   `last_id.bin` contains `F0 A9 2E E1`, which is the unit ID `0xE12EA9F0` in little endian and matches the first four bytes of region 34.

## Replacing the boot logo

Region 16 is not code and is not one of the GCD components. It is a 1 MiB Garmin splash resource stored in a `GARMIN BITMAP 01` container.

The stock Garmin logo lives there in two resolutions, with each image duplicated. I did not initially know the container format. I used an LLM to suggest a possible interpretation of the binary structure, which led me to investigate it as a sequence of `TLV` (Type-Length-Value) records. This was a hypothesis, not a documented format, so I wrote a parser to test it against the actual data.

Here is what the parser reports for the original region:

```text
% python3 scripts/read_logo.py dump_2/dump/regions/016.bin
Garmin Bitmap 01: dump_2/dump/regions/016.bin
  size:        1,048,576 bytes (0x100000)
  image count: 4
  model:       134030
  version:     2.00
  description: nuvi narrow+wide,TTS,TRF,LA

TLV stream:
  0x000010  tag   4  len       4  image count: 4
  0x00001C  tag   5  len       6  model: '134030'
  0x00002A  tag   6  len       4  version: '2.00'
  0x000036  tag   7  len      27  description: 'nuvi narrow+wide,TTS,TRF,LA'
  0x000059  tag  13  len      28  image descriptor: 480x212, stride 960, format 0xF610
  0x00007D  tag   1  len 203,520  image data: 203,520 bytes, sha256 1ac4a59cfe38950a...
  0x031B85  tag  13  len      28  image descriptor: 480x212, stride 960, format 0xF610
  0x031BA9  tag   1  len 203,520  image data: 203,520 bytes, sha256 1ac4a59cfe38950a...
  0x0636B1  tag  13  len      28  image descriptor: 320x180, stride 640, format 0xF610
  0x0636D5  tag   1  len 115,200  image data: 115,200 bytes, sha256 7a3e41257e97dc75...
  0x07F8DD  tag  13  len      28  image descriptor: 320x180, stride 640, format 0xF610
  0x07F901  tag   1  len 115,200  image data: 115,200 bytes, sha256 7a3e41257e97dc75...

TLV data ends at 0x09BB09; image records: 4
  #0: 480x212  desc@0x000061  data@0x000085  203,520 B  stride=960  fmt=0xF610  sha256=1ac4a59cfe38950a579ea9a86256ddb0a8839fd0a6549551a0bc58e15c17db45
  #1: 480x212  desc@0x031B8D  data@0x031BB1  203,520 B  stride=960  fmt=0xF610  sha256=1ac4a59cfe38950a579ea9a86256ddb0a8839fd0a6549551a0bc58e15c17db45
  #2: 320x180  desc@0x0636B9  data@0x0636DD  115,200 B  stride=640  fmt=0xF610  sha256=7a3e41257e97dc758b9269b2e7f83b2fed4522eccb771c682b2a4deeb596bb84
  #3: 320x180  desc@0x07F8E5  data@0x07F909  115,200 B  stride=640  fmt=0xF610  sha256=7a3e41257e97dc758b9269b2e7f83b2fed4522eccb771c682b2a4deeb596bb84
  note: record #1 is byte-identical to record #0
  note: record #3 is byte-identical to record #2

  trailing: 410,871 bytes; 410,870 × 0xFF; last non-FF 0x65 at 0x9BBFF
  sum of all bytes mod 256: 0
```

The resulting interpretation is fairly straightforward. The header records contain metadata: `tag 4` carries the image count, `tag 5` the model (`134030`), `tag 6` the container version (`2.00`), and `tag 7` a description. Each image consists of a `tag 13` descriptor followed by a `tag 1` pixel-data record.

The LLM-suggested `TLV` interpretation fits the observed boundaries and lengths, but it is worth stressing that this is a reverse-engineered interpretation, not a format specification from Garmin.

![016\_layout.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31ae13d55ae67aeb.png)

![016\_layout.png](https://noh.am/en/posts/garmin-2/016_layout_hu_6432cc6cf3282123.webp "The layout of the 1 MiB region-16 Garmin boot-logo container")

The layout of the 1 MiB region-16 Garmin boot-logo container

The image descriptor is 28 bytes:

![016\_descriptor.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6211aae0e9d54d70.png)

![016\_descriptor.png](https://noh.am/en/posts/garmin-2/016_descriptor_hu_32e04a161d5d146b.webp "The 28-byte image descriptor for the Garmin boot logo")

The 28-byte image descriptor for the Garmin boot logo

| Offset | Type | Value |
| --- | --- | --- |
| `+0` | u32 | `0` |
| `+4` | u16 | height (`212` or `180`) |
| `+6` | u16 | width (`480` or `320`) |
| `+8` | u16 | `0xF610` (format/encoding field, not decoded) |
| `+10` | u16 | `0` |
| `+12` | u16 | stride = width \* 2 (`960` or `640`) |
| `+14` | 12 bytes | zero |

The pixel data is stored as 16-bit little-endian [RGB565](https://en.wikipedia.org/wiki/High_color#RGB565), top-down and left-to-right, with no row padding.

On a `480x272` unit like the nüvi 1340, the `480x212` record is the relevant one. The `320x180` version presumably targets narrower `320x240` models. Records `#0` and `#1` are identical, as are `#2` and `#3`. My guess is that these pairs correspond to startup/shutdown or primary/fallback slots, but I have not confirmed their purpose.

The region also has a simple checksum: the sum of all bytes in the 1 MiB region, modulo 256, must be zero.

The TLV stream ends at `0x9BB09`, while the non-padding data ends at `0x9BC00`. The byte at `0x9BBFF` is the adjustment byte used to satisfy the checksum. In the stock image, its value is `0x65`, making the total sum modulo 256 equal to zero.

Everything after `0x9BC00` is filled with `0xFF`. This trailing padding occupies a multiple of 256 bytes, so it does not affect the checksum.

Here is the stock `480x212` image extracted from region 16:

![Stock Garmin boot logo](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c8d04579f544707.png)

![Stock Garmin boot logo](https://noh.am/en/posts/garmin-2/logo_stock_hu_25a6ed1aaf76224c.webp "The stock 480x212 Garmin boot logo from region 16")

The stock 480x212 Garmin boot logo from region 16

With the structure understood well enough to modify it, I (helped by an LLM) wrote two small Python scripts. The reader, [`read_logo.py`](https://gist.github.com/NohamR/516ab0b3713a777663678f53ae5afe44), parses the container and extracts the RGB565 images to PNG using only the standard library. The writer, [`write_logo.py`](https://gist.github.com/NohamR/46d7819e84f3c433b84a6b75984a0c18), uses [Pillow](https://python-pillow.org/) to build a valid 1 MiB region-16 image from an ordinary image file.

The writer preserves the template metadata, record sizes and duplicate images. It supports `--fit contain|cover|stretch`, alpha compositing, and automatically recalculates the region checksum.

For example:

```bash
% python3 scripts/write_logo.py scripts/custom_480x212_2.png -o scripts/016_custom.bin
Wrote scripts/016_custom.bin
  size:          1,048,576 bytes (0x100000)
  TLV end:       0x09BB09
  logical end:   0x09BC00
  checksum:      0xB9 at 0x09BBFF
  sum mod 256:   0
  image records: 4
    #0: 480x212  203,520 B  stride=960  fmt=0xF610
    #1: 480x212  203,520 B  stride=960  fmt=0xF610
    #2: 320x180  115,200 B  stride=640  fmt=0xF610
    #3: 320x180  115,200 B  stride=640  fmt=0xF610
  SHA-256:       e6d1ba04075eadca1cbc08829ef7f860aefebca946d0d81a9b18842e95cde71f
  template:      /Users/noham/Downloads/garmin/dump_2/dump/regions/016.bin
```

Copy the resulting file to the SD card and flash region 16 using `xrgn,16,1:/016_custom.bin`.

And this is the replacement I made:

![Custom Garmin boot logo](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e2a3cd09d568011.png)

![Custom Garmin boot logo](https://noh.am/en/posts/garmin-2/logo_custom_hu_8c567e1784bb9ef.webp "The custom 480x212 boot logo: G4RM1N, modded by noham :p")

The custom 480x212 boot logo: G4RM1N, modded by noham:p

Flashing it uses the usual SD loader and only touches region 16:

```bash
% tree /Volumes/GARMIN
/Volumes/GARMIN
├── 016_custom.bin
└── Garmin
    └── Updater
        └── 0972
            ├── Ldr.bin
            └── update.txt
```

The `update.txt` contains:

```bash
% cat /Volumes/GARMIN/Garmin/Updater/0972/update.txt
xrgn,16,1:/016_custom.bin
write_last_id,1
reboot
```

On the next boot, the custom logo appeared on the panel, followed by the normal Garmin copyright splash.

![custom.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/61a7f28df8c389fd.png)

![custom.png](https://noh.am/en/posts/garmin-2/custom_hu_b750981082de1026.webp "Custom boot logo on the nüvi 1340 panel")

Custom boot logo on the nüvi 1340 panel

The TLV interpretation, descriptor layout, pixel encoding, checksum calculation, writer and `xrgn,16` flashing procedure all worked on the actual device (and didn’t brick it:) ).

There are still a few unanswered questions. I do not know what the duplicate records are for, what `0xF610` represents, or whether the loader centres the `480x212` canvas vertically on the `480x272` panel.

## Making the loader execute my code

Replacing the logo involved a region-16 write which was handled by the stock loader rather than involving arbitrary code execution. The next step was to make `Ldr.bin` itself contain my own ARM code so I can get code execution on the device. This part of the research was based on [AZ0228/garmin-nuvi-lab](https://github.com/AZ0228/garmin-nuvi-lab/), which also documents reprogrammable display work and custom ARM programs on other nüvi models (nüvi 200 and 350).

As mentioned in the [previous post](https://noh.am/en/posts/garmin/), the X-Loader image has a small header at `0x60000`, and the loader does not just jump into a raw file. It first validates a container by checking that the word at `+4` points to `BASE + size - 6` and that the halfword there is the `0xA55A` trailer magic. We already walked through the header fields and official-file address math in [part 1](https://noh.am/en/posts/garmin/); the combined layout looks like this:

![boot\_layout.png](https://noh.am/en/posts/garmin-2/boot_layout_hu_ff7ebba589a18f88.webp "boot.bin layout")

boot.bin layout

For the official image, `BASE + 421,692 - 6 = 0xC6F36`, which matches the header field at `+4`. The pointers `0x876AC` and `0x876AE` map to file offsets `0x276AC` and `0x276AE`, which hold `CC 03` (HWID) and `76 02` (version). The trailer is little-endian `5A A5` for `0xA55A`, followed by four `0xFF` bytes. The loader only checks the trailer pointer and magic, but a working container still needs the header, the pointer targets, the trailer and the payload in the right places.

Once I had the container format right (after a loooot of trial and error), I could build a minimal `Ldr.bin` from nothing but my own code. `make_ldr.py` compiles an ARM payload with the [ARM GNU Toolchain](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads) (`arm-none-eabi-gcc -mcpu=arm926ej-s -marm -ffreestanding -nostdlib`), takes the raw binary, pads the code and writes the header, HWID/version words and trailer. For small images it puts the HWID/version words immediately after the code; for images large enough to match the official layout it places them at `0x276AC`. Here is the whole builder:

Click to expand `make_ldr.py`

```python
#!/usr/bin/env python3
"""Wrap an ARM payload in a container the Garmin loader accepts.

No official image needed. Container format (derived from the official
421,692-byte image and confirmed on hardware):

  0x00  B entry                      (payload's own first word)
  0x04  u32  BASE + size - 6         end address == address of the trailer magic
  0x08  u32  address of HWID  u16    (0x03CC = 972)
  0x0C  u32  address of VER   u16    (0x0276 = 630)
  0x10  code ...
  ...
  size-6: 5A A5 FF FF FF FF          trailer magic (A55A) + padding

Usage:
  python3 make_ldr.py                       # builds chessboard.S, minimal size
  python3 make_ldr.py --size 0x28000        # zero-padded to a given size
  python3 make_ldr.py --payload X.bin --out Ldr_x.bin
"""
from __future__ import annotations

import argparse
import hashlib
import struct
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
BASE = 0x60000
HWID, VERSION = 0x03CC, 0x0276
OFFICIAL_WORDS_OFF = 0x276AC  # where the official image keeps HWID/VER
TRAILER = bytes.fromhex("5aa5ffffffff")


def compile_payload(src: Path, ld: Path) -> bytes:
    elf = HERE / (src.stem + ".elf")
    subprocess.run(
        ["arm-none-eabi-gcc", "-mcpu=arm926ej-s", "-marm", "-ffreestanding", "-fno-builtin",
         "-fno-stack-protector", "-nostdlib", "-O2", "-T", str(ld), "-o", str(elf), str(src)],
        check=True)
    raw = HERE / (src.stem + ".raw")
    subprocess.run(["arm-none-eabi-objcopy", "-O", "binary", str(elf), str(raw)], check=True)
    data = raw.read_bytes()
    elf.unlink()
    raw.unlink()
    return data


def build(payload: bytes, size: int | None) -> bytes:
    code = bytearray(payload)
    while len(code) % 4:
        code.append(0)
    words = struct.pack("<HH", HWID, VERSION)

    if size is not None and size >= OFFICIAL_WORDS_OFF + 4 + len(TRAILER):
        words_off = OFFICIAL_WORDS_OFF          # same place as the official image
    else:
        words_off = len(code)                   # right after the code
    min_size = max(len(code), words_off + 4) + len(TRAILER)
    if size is None:
        size = min_size
    if size < min_size:
        raise SystemExit(f"--size too small, need >= {min_size}")

    img = bytearray(size)
    img[:len(code)] = code
    img[words_off:words_off + 4] = words
    img[size - 6:] = TRAILER
    struct.pack_into("<III", img, 4, BASE + size - 6, BASE + words_off, BASE + words_off + 2)
    assert len(img) == size
    return bytes(img)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--payload", help="prebuilt payload .bin (default: compile chessboard.S)")
    ap.add_argument("--size", type=lambda s: int(s, 0), help="pad container to this size")
    ap.add_argument("--out", default=str(HERE / "Ldr.bin"))
    a = ap.parse_args()

    payload = (Path(a.payload).read_bytes() if a.payload
               else compile_payload(HERE / "chessboard.S", HERE / "chessboard.ld"))
    img = build(payload, a.size)
    Path(a.out).write_bytes(img)
    h = struct.unpack_from("<4I", img, 0)
    print(f"{Path(a.out).name}: {len(img)} bytes, header={[hex(x) for x in h]}, "
          f"trailer@{len(img)-6:#x}={img[-6:].hex()}, sha256={hashlib.sha256(img).hexdigest()[:16]}")


if __name__ == "__main__":
    main()
```

The default build wraps `chessboard.S` (a simple ARM assembly file supposed to display a chessboard) and produces a 246-byte file:

```bash
% python3 make_ldr.py
Ldr.bin: 246 bytes, header=['0xea000002', '0x600f0', '0x600ec', '0x600ee'], trailer@0xf0=5aa5ffffffff, sha256=cb2d849131b7782b
```

At `0x600f0` (file offset `0xf0`) is the `5a a5 ff ff ff ff` trailer; `0x600ec` and `0x600ee` are the addresses of the HWID and version halfwords; `0x600f0` is `0x60000 + 246 - 6`, the end address. The full file is tiny, and the byte layout is:

```text
00000000: 0200 00ea f000 0600 ec00 0600 ee00 0600  ................
00000010: 1ed9 a0e3 c000 9fe5 1300 00eb bc00 9fe5  ................
00000020: 1100 00eb b880 9fe5 1090 98e5 a810 9fe5  ................
00000030: 0100 59e1 0600 000a a020 9fe5 0200 59e1  ..Y...... ....Y.
00000040: 0300 000a 0000 59e3 0100 000a 0900 a0e1  ......Y.........
00000050: 0500 00eb 8010 9fe5 1010 88e5 0000 a0e3  ................
00000060: 1a0f 07ee 9a0f 07ee feff ffea f040 2de9  .............@-.
00000070: 7060 9fe5 0070 a0e3 0010 a0e3 0100 11e3  p`...p..........
00000080: 0640 a001 0750 a001 0740 a011 0650 a011  .@...P...@...P..
00000090: 0020 a0e3 0030 a0e3 0100 13e3 04c0 a001  . ...0..........
000000a0: 05c0 a011 3ce0 a0e3 b2c0 c0e0 01e0 5ee2  ....<.........^.
000000b0: fcff ff1a 0130 83e2 0800 53e3 f5ff ff1a  .....0....S.....
000000c0: 0120 82e2 2200 52e3 f1ff ff1a 0110 81e2  . ..".R.........
000000d0: 0800 51e3 e8ff ff1a f080 bde8 0008 f803  ..Q.............
000000e0: 0004 fc03 0000 1210 ffff 0000 cc03 7602  ..............v.
000000f0: 5aa5 ffff ffff                           Z.....
```

## Drawing a chessboard

The first real payload I tried is an `8x8` chessboard that fills the screen. To draw anything, I first needed the framebuffer addresses and the `LCD` [`DMA`](https://www.geeksforgeeks.org/computer-organization-architecture/direct-memory-access-dma-controller-in-computer-architecture/) [register](https://www.geeksforgeeks.org/computer-organization-architecture/internal-registers-of-dma-controller/). Those had to be reversed from the Garmin software. For this part I let an LLM (DeepSeek V4 Flash) with IDA Pro MCP ([HexRaysSA/ida-mcp](https://github.com/HexRaysSA/ida-mcp)) do the job: it found the `LCD` controller at `0x10120000` and the active frame base register at `0x10120010`, then followed the stock X-Loader’s display setup to the two buffers at `0x03F80800` and `0x03FC0400`.

A framebuffer is just a region of [`SDRAM`](https://en.wikipedia.org/wiki/Synchronous_dynamic_random-access_memory) holding one full frame in the display’s native pixel format. The nüvi 1340 panel is `480x272` RGB565: two bytes per pixel, with rows stored back-to-back at a stride of `480 * 2 = 960` bytes. The origin is top-left, x goes right and y goes down, and pixel `(x, y)` is at `base + y * 960 + x * 2`. One frame is `480 * 272 * 2 = 0x3FC00` bytes. If I calculate: `0x03F80800 + 0x3FC00 = 0x03FC0400` and `0x03FC0400 + 0x3FC00 = 0x04000000`, I see that the buffers are located at the top of the 64 MiB `SDRAM`.

| Item | Address |
| --- | --- |
| Primary framebuffer | `0x03F80800` |
| Secondary framebuffer | `0x03FC0400` |
| `LCD` `DMA` base register | `0x10120010` (`0x10120000 + 0x10`) |
| Stack | `0x00078000` |

The `LCD` controller reads the frame with its own `DMA` engine, independent of the CPU. It continuously scans `SDRAM` from the address stored at `0x10120010` and converts the RGB565 pixels into panel signals. There is no frame-end register: the fixed panel timing tells the controller that one frame is `0x3FC00` bytes. Writing a buffer address to `0x10120010` therefore switches which frame is scanned out, which is also how double buffering works.

The payload draws the chessboard into both known frames, reads the current `DMA` pointer from `0x10120010`, draws into whatever other nonzero buffer is active if it is not one of the two, then writes `0x03F80800` to `0x10120010` so the primary frame is what the `LCD` scans out.

Here is the complete payload:

Click to expand `chessboard.S`

```armasm
/*
 * Garmin nüvi 1340 Full-Screen Chessboard PoC
 *
 * Target: Garmin nüvi 1340 (HWID 0972, SW 6.30)
 * CPU: ARM926EJ-S (ARMv5TE little-endian)
 * Display: 480 x 272 pixels, RGB565 (16 bpp), row stride 960 bytes (0x3C0)
 *
 * Hardware reverse-engineering findings:
 *   - Framebuffer 1: 0x03F80800 (SDRAM top - 0x7F800)
 *   - Framebuffer 2: 0x03FC0400 (SDRAM top - 0x3FC00)
 *   - `LCD` `DMA` register: 0x10120010 (holds active framebuffer pointer)
 *   - Frame size: 480 * 272 * 2 = 261,120 bytes (0x3FC00)
 */

.syntax unified
.arch armv5te
.arm

.section .text.start, "ax", %progbits
.balign 4
.global _start

_start:
    b       entry
    .word   0x000C6F36          @ Official X-Loader header field (+4)
    .word   0x000876AC          @ Official HWID pointer (+8)
    .word   0x000876AE          @ Official Version pointer (+C)

entry:
    /* Set up a safe stack inside internal SRAM / X-Loader load area */
    ldr     sp, =0x00078000

    /* Draw chessboard to Primary Framebuffer (0x03F80800) */
    ldr     r0, =0x03F80800
    bl      draw_chessboard

    /* Draw chessboard to Secondary Framebuffer (0x03FC0400) */
    ldr     r0, =0x03FC0400
    bl      draw_chessboard

    /* Check current `LCD` `DMA` controller buffer register */
    ldr     r8, =0x10120000
    ldr     r9, [r8, #0x10]     @ Read current active DMA buffer address
    ldr     r1, =0x03F80800
    cmp     r9, r1
    beq     dma_done
    ldr     r2, =0x03FC0400
    cmp     r9, r2
    beq     dma_done

    /* If DMA currently points to any other buffer, draw there too */
    cmp     r9, #0
    beq     dma_done
    mov     r0, r9
    bl      draw_chessboard

dma_done:
    /* Ensure `LCD` `DMA` controller is pointed to primary framebuffer */
    ldr     r1, =0x03F80800
    str     r1, [r8, #0x10]

    /* Flush / clean D-cache and drain write buffer */
    mov     r0, #0
    mcr     p15, 0, r0, c7, c10, 0    @ Clean entire D-cache
    mcr     p15, 0, r0, c7, c10, 4    @ Drain write buffer

    /* Park in infinite loop */
    /* The unit will safely reboot via watchdog after ~40 seconds */
park:
    b       park


/*
 * Subroutine: draw_chessboard
 *
 * Input:
 *   r0 = Framebuffer start address (updated on exit)
 *
 * Screen dimensions: 480 wide x 272 high
 * 8x8 chessboard:
 *   8 columns across  -> 480 / 8 = 60 pixels per square
 *   8 rows down       -> 272 / 8 = 34 pixels per square
 *   Total pixels = 480 * 272 = 130,560 pixels (261,120 bytes)
 *
 * Palette (RGB565):
 *   White = 0xFFFF
 *   Black = 0x0000
 */
draw_chessboard:
    push    {r4-r7, lr}

    ldr     r6, =0x0000FFFF     @ Color A: White
    mov     r7, #0x00000000     @ Color B: Black

    mov     r1, #0              @ r1 = square row (0..7)
row_loop:
    /* Determine colors for this row */
    tst     r1, #1
    moveq   r4, r6              @ Even row: starts with White
    moveq   r5, r7
    movne   r4, r7              @ Odd row: starts with Black
    movne   r5, r6

    mov     r2, #0              @ r2 = scanline within square (0..33)
line_loop:
    mov     r3, #0              @ r3 = square col (0..7)
col_loop:
    tst     r3, #1
    moveq   r12, r4             @ Even col: uses first color
    movne   r12, r5             @ Odd col: uses second color

    /* Draw 60 pixels horizontally for this square */
    mov     lr, #60
pix_loop:
    strh    r12, [r0], #2
    subs    lr, lr, #1
    bne     pix_loop

    add     r3, r3, #1
    cmp     r3, #8
    bne     col_loop

    add     r2, r2, #1
    cmp     r2, #34
    bne     line_loop

    add     r1, r1, #1
    cmp     r1, #8
    bne     row_loop

    pop     {r4-r7, pc}

.ltorg
```

The linker script is short too:

```makefile
/*
 * Linker script for nüvi 1340 chessboard PoC
 * Runtime base: 0x00060000 (X-Loader execution base)
 */

ENTRY(_start)

SECTIONS
{
    . = 0x00060000;

    .text : {
        *(.text.start)
        *(.text*)
        *(.rodata*)
    }

    .data : {
        *(.data*)
    }

    .bss : {
        *(.bss*)
        *(COMMON)
    }

    /DISCARD/ : {
        *(.comment)
        *(.note*)
        *(.ARM.exidx*)
    }
}
```

To deploy it, the card needs only the built `Ldr.bin` in the HWID folder:

```text
SD:/Garmin/Updater/0972/Ldr.bin
```

So instead of loading the stock `Ldr.bin`, the device loads my custom one. The loader runs my chessboard code, which draws into the framebuffer and then parks until the next reboot.

Here is a photo of the chessboard payload running on the nüvi 1340 panel:

![IMG\_2575.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5cd1aa9e50118917.jpg)

![IMG\_2575.jpeg](https://noh.am/en/posts/garmin-2/IMG_2575_hu_11415ad752b4ddae.webp "The chessboard payload running on the nüvi 1340 panel")

The chessboard payload running on the nüvi 1340 panel

I later verified the memory map using a RAM dump from the device. The payload does indeed run at `0x60000`, and the active framebuffer during that run was `0x03FC0400` (the final `0x3FC00` bytes of RAM).

## What comes next

That is the foundation: a stock Garmin nüvi 1340, its firmware unpacked, its flash dumped, a custom boot logo, and my own ARM code running from the SD card into the framebuffer.

Next up: Bad Apple in [part 3](https://noh.am/en/posts/garmin-3/), and then Doom in [part 4](https://noh.am/en/posts/garmin-4/).
