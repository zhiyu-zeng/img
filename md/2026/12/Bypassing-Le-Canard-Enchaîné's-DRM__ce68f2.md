---
title: Bypassing Le Canard Enchaîné's DRM
source: https://noh.am/en/posts/canard/
source_host: noh.am
clip_date: 2026-12-28T06:19:48+08:00
trace_id: 1445af0e-b120-4996-a2a9-a81edd691885
content_hash: 2adc6eab7a9f2215b001ab3703fdae29f161d57dba06f38b83c5df02743aec0c
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 44375244-d011-8150-b01c-d9e299352575
ioc:
  cves: []
  cwes: []
  hashes:
    - 16a344378b4ac77bc3576d622a4898c0
  domains: []
  tools: []
  techniques: []
---

> Note: this reversing work was done during my summer break. I take notes as I always do while doing research, and I’m only publishing this post now, after taking the time to organize them.

> Note 2: I have a subscription to the newspaper and just wanted to access the digital edition outside the app, to read it at my convenience. I do not condone piracy, and this post is about the technical aspects of the DLY format and the iOS app, not about bypassing DRMs.

## The goal

I subscribe to [Le Canard Enchaîné](https://www.lecanardenchaine.fr/). I pay for it, I read it, and in exchange I get the digital edition on exactly two platforms: the web reader, and the iOS app. The app even lets you download an issue for offline reading, which is nice, as long as you keep reading inside the app.

The problem is that I own a [reMarkable Paper Pro](https://remarkable.com/), and that’s where I actually like to read long-form content. To get the issue on it, I needed the PDF. Which, of course, the app does not give you: the digital edition is delivered as a proprietary archive, wrapped in the DRM stack of [Immanens](https://www.immanens.com/), the digital newsstand platform Le Canard (and a good chunk of the French press) runs on.

So the goal was simple: get the real digital edition out of the app, as a PDF I can “sideload” to the tablet.

## What the pirates get

Before writing any code, I wanted to know what I was up against, and whether someone had already solved this for me. A few copies of the newspaper float around online, for example [this one](https://www7.bookys-ebooks.com/journaux/347873-le-canard-enchaine-19-aout-2026). They’re quite easy to find, but the quality is terrible, especially on the small text, which makes the whole thing barely readable. Without running OCR on the issue, the text isn’t searchable either.

![Comparison between the Bookys copy and the real digital edition](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/15a3f5c0bdcf004d.png)

![Comparison between the Bookys copy and the real digital edition](https://noh.am/en/posts/canard/comparaison_hu_8de4aa63a1fd2e1c.webp "Comparison between the Bookys copy and the real digital edition")

Comparison between the Bookys copy and the real digital edition

Let’s look at what’s actually inside, using [`Poppler`](https://poppler.freedesktop.org/):

```bash
% pdfimages -all canard19082026.pdf image
% ls
canard19082026.pdf      image-001.jpg           image-003.jpg           image-005.jpg           image-007.jpg
image-000.jpg           image-002.jpg           image-004.jpg           image-006.jpg
```

We get 8 images, so this is not a real digital edition, it’s a bunch of pictures glued into a PDF. Here is the first one:

![First embedded image of the Bookys copy](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e6abcfc9a5a91dae.png)

![First embedded image of the Bookys copy](https://noh.am/en/posts/canard/bookys_hu_fd3d2603f49a9099.webp "First embedded image of the Bookys copy")

First embedded image of the Bookys copy

That looks exactly like a screenshot of the Le Canard Enchaîné mobile app, which is a bit ironic for a “digital edition” of the newspaper. That explains the quality and the fact that text isn’t searchable: someone screenshotted the reader and rebuilt a PDF.

I tried to extract the metadata from the images using [`exiftool`](https://exiftool.org/), hoping to identify the device it was captured on:

```bash
% exiftool image-000.jpg
```

```text
ExifTool Version Number         : 13.55
File Name                       : image-000.jpg
Directory                       : .
File Size                       : 1096 kB
File Modification Date/Time     : 2026:08:20 00:37:04+02:00
File Access Date/Time           : 2026:08:22 22:32:55+02:00
File Inode Change Date/Time     : 2026:08:20 00:37:04+02:00
File Permissions                : -rw-r--r--
File Type                       : JPEG
File Type Extension             : jpg
MIME Type                       : image/jpeg
JFIF Version                    : 1.01
Resolution Unit                 : None
X Resolution                    : 1
Y Resolution                    : 1
Profile CMM Type                :
Profile Version                 : 4.3.0
Profile Class                   : Display Device Profile
Color Space Data                : RGB
Profile Connection Space        : XYZ
Profile Date Time               : 2016:01:01 00:00:00
Profile File Signature          : acsp
Primary Platform                : Unknown ()
CMM Flags                       : Not Embedded, Independent
Device Manufacturer             :
Device Model                    :
Device Attributes               : Reflective, Glossy, Positive, Color
Rendering Intent                : Media-Relative Colorimetric
Connection Space Illuminant    : 0.9642 1 0.82491
Profile Creator                 :
Profile ID                      : 0
Profile Description             : sRGB
Red Matrix Column               : 0.43607 0.22249 0.01392
Green Matrix Column             : 0.38515 0.71687 0.09708
Blue Matrix Column              : 0.14307 0.06061 0.7141
Media White Point               : 0.9642 1 0.82491
Red Tone Reproduction Curve     : (Binary data 40 bytes, use -b option to extract)
Green Tone Reproduction Curve   : (Binary data 40 bytes, use -b option to extract)
Blue Tone Reproduction Curve    : (Binary data 40 bytes, use -b option to extract)
Profile Copyright               : Google Inc. 2016
Image Width                     : 1440
Image Height                    : 3090
Encoding Process                : Baseline DCT, Huffman coding
Bits Per Sample                 : 8
Color Components                : 3
Y Cb Cr Sub Sampling            : YCbCr4:2:0 (2 2)
Image Size                      : 1440x3090
Megapixels                      : 4.4
```

But the JPEG has been re-encoded, so there’s no EXIF left to identify the device..

> Note: It’s weird to see that they implemented a complex DRM solution to protect the PDF file but didn’t bother to implement screenshot prevention, even though Apple provides APIs to do just that (a trick using `isSecureTextEntry`), widely used on banking apps for example.

I have a subscription, so I decided to get the real thing instead of a screenshot of it.

## Web implementation

Before touching the app, I went after the web application first. I didn’t know about the mobile version’s internals at that point; it turned out that the mobile version serves an actual PDF while the web version only serves pictures of the issue, but the web side was still worth reversing to understand the platform. This part involved reversing two web products, and I ended up writing [canard-dl](https://github.com/NohamR/canard-dl), a small Python tool to pull content from the website. There’s a [DeepWiki page](https://deepwiki.com/NohamR/canard-dl) that documents the internals if you want the full picture.

The tool has two completely different modes, because the website has two completely different products. The first one is `lecanardenchaine.fr`, which provides articles (in an HTML-only format). The second one is `lire.lecanardenchaine.fr`, which gives access to the issues (more like a PDF format).

### Articles, without an account

To read the articles you need an account. Since I didn’t have one at the time, I circumvented that. The exploit is something very common: the articles aren’t accessible to normal users, but since they want their articles indexed by search engines, their crawlers need to be able to read the page and get served the HTML.

So the client pretends to be Googlebot, a trick I borrowed from the [Calibre recipe for Le Canard Enchaîné](https://github.com/debian-calibre/calibre/blob/37ec650f9dd717c235c96344eea74970959781b2/recipes/le_canard_enchaine.recipe#L24). Here are the headers used (see [`spoofer.py`](https://github.com/NohamR/canard-dl/blob/main/canard_dl/spoofer.py)):

```python
HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (compatible; Googlebot/2.1; "
        "+http://www.google.com/bot.html)"
    ),
    "Referer": "https://www.google.fr/",
    "X-Forwarded-For": "66.249.66.1",  # Official Googlebot IP
    "Accept-Language": "fr-FR,fr;q=0.9",
    "Accept": (
        "text/html,application/xhtml+xml,application/xml;"
        "q=0.9,image/avif,image/webp,*/*;q=0.8"
    ),
}
```

It relies on the `X-Forwarded-For` header: if the reverse proxy in front of the site trusts that header, the request looks like it comes from Google’s own crawler range. Combined with the user-agent, you get the “SEO version” of the page.

Once the HTML is downloaded, the “decryption” only involves cleaning it up to remove the paywall with [BeautifulSoup](https://www.crummy.com/software/BeautifulSoup/) ([`article.py`](https://github.com/NohamR/canard-dl/blob/main/canard_dl/article.py)):

```python
def unlock_paywall(soup: BeautifulSoup) -> BeautifulSoup:
    """
    Remove the CSS classes/IDs used to hide the article content.

    The content itself is already present in the HTML.
    """

    # <div id="paywall">
    for element in soup.find_all("div", id="paywall"):
        element.attrs.pop("id", None)
        element.attrs.pop("class", None)

    # <div class="paywall"> and <div class="non-paywall">
    for cls in ("paywall", "non-paywall"):
        for element in soup.find_all(
            "div",
            class_=lambda classes, cls=cls: classes and cls in classes,
        ):
            classes = (element.attrs or {}).get("class", [])
            classes = [
                c for c in classes
                if c != cls
            ]

            if classes:
                element["class"] = classes
            else:
                element.attrs.pop("class", None)

    return soup
```

After that, the HTML code is cleaned up to remove scripts, nav, share buttons and other noise, and `sanitize_html()` writes a minimal standalone document with a bit of CSS so it’s readable offline.

Here is the full output of the script:

```bash
% uv run canard-dl "https://www.lecanardenchaine.fr/societe/54632-quand-la-croisiere-ne-s-amuse-pas"
INFO Downloading: https://www.lecanardenchaine.fr/societe/54632-quand-la-croisiere-ne-s-amuse-pas
INFO Downloaded html page
INFO Title : Quand la croisière ne s'amuse pas
INFO HTML  : output/54632-quand-la-croisiere-ne-s-amuse-pas.html
INFO Text  : output/54632-quand-la-croisiere-ne-s-amuse-pas.txt
INFO Text size: 9,842 characters
```

So this part was fairly easy and didn’t involve DRM at all.

### Issues, with an account

Articles are only a part of the content they publish, and to get the full version you have to get the weekly issue. The issue pipeline is a different beast. The digital edition is served by the same Immanens stack as the app, through [Phenix](https://www.immanens.com/) for the store API and `PressView5` for the images.

I first had to reverse their auth sequence:

1.  Generate a 20-character `device_sign` (as the JS bundle does)
2.  Make a request to `anonymous/get-online-token` to get an `x_anonymous_token`
3.  Make a request to `user/online-login` with the email/password to get `x_user_token` and a `customer-hash` response header
4.  Make a request to `store/default/publications` to list the issues
5.  Make a request to `store/default/get-streaming-token/number/<puc>/<number>` to get an `access_token` for the `PressView5` module

All of that lives in [`phenix.py`](https://github.com/NohamR/canard-dl/blob/main/canard_dl/phenix.py).

Once that’s done you can get access to the issue, but the page is not served as a JPEG. It’s a deep-zoom pyramid, and each level is a grid of 512×512 tiles, so you have to rebuild the picture from the tiles:

```python
TILE_SIZE = 512
DIVIDER = 2

def tile_grid(width: int, height: int, level: int = 0) -> tuple[int, int]:
    """Return (cols, rows) for the given zoom level."""

    scale = DIVIDER**level

    cols = math.ceil(width / (TILE_SIZE * scale))
    rows = math.ceil(height / (TILE_SIZE * scale))

    return cols, rows
```

Each tile is fetched from:

```text
https://pressview5.immanens.com/api/document/<pub>/<doc>/page/<page>/tile/<x>/<y>/<level>?token=<access_token>&mt=<mtime>
```

The images have different resolutions (to save data), so the tiles have different levels, level `0` is the sharpest. Higher levels are just the zoomed-out versions, so I stuck to level `0` since I was aiming for the best quality.

Then [`reader.py`](https://github.com/NohamR/canard-dl/blob/main/canard_dl/reader.py) downloads the tiles with a thread pool, pastes them into a [Pillow](https://python-pillow.org/) canvas and re-encodes the result:

```python
def stitch_tiles(
    tiles: list[list[bytes]],
    page_width: int,
    page_height: int,
    *,
    level: int = 0,
) -> bytes:
    """Stitch tiles into a single JPEG image.

    Returns raw JPEG bytes.
    """

    img_width = math.ceil(page_width / DIVIDER**level)
    img_height = math.ceil(page_height / DIVIDER**level)

    canvas = Image.new("RGB", (img_width, img_height), "white")

    rows = len(tiles)
    cols = len(tiles[0]) if rows else 0

    for row in range(rows):
        for col in range(cols):
            tile_data = tiles[row][col]
            tile_img = Image.open(io.BytesIO(tile_data))

            x = col * TILE_SIZE
            y = row * TILE_SIZE

            canvas.paste(tile_img, (x, y))

    buf = io.BytesIO()
    canvas.save(buf, format="JPEG", quality=95)

    return buf.getvalue()
```

There’s one subtlety with double-page spreads, but the script handles that fairly easily. Here is a run:

```bash
% uv run canard-dl --download 5518 --split-double-pages
INFO Logging in...
INFO Logged in as noham@example.com
INFO Getting streaming token for #5518 (2026-08-12)...
INFO Document 315/5518: 8 pages, isDouble=True, hasVecto=False
INFO Downloading 8 pages...
INFO Downloading page 1: 4x6 tiles at level 0
INFO Downloading page 2: 8x6 tiles at level 0
INFO Downloading page 4: 8x6 tiles at level 0
INFO Downloading page 6: 8x6 tiles at level 0
INFO Downloading page 8: 8x6 tiles at level 0
INFO Done: output/canard-5518-0.pdf
```

It works, and it’s clean. Still no DRM anywhere, just tricky JPEG tile manipulation. It’s a classic trick used on the web to prevent people from downloading pages by just taking a look at the network requests. I’ve reversed a similar system used by Cafeyn, they were also rotating the tiles, see the project here: [cafeyn-dl](https://github.com/NohamR/cafeyn-dl/).

This process was clean and working, but you’re rebuilding the page from JPEG tiles and re-encoding them again, so you lose a generation of quality compared to whatever the issue actually is. Which is exactly why I ended up looking at the iOS app.

## Getting the app to run in the Simulator

When doing reverse engineering work on mobile apps, I like to be able to run them directly on my computer in an iOS Simulator. I used [simulator-trainer](https://github.com/EthanArbuckle/simulator-trainer/), which injects a dylib into the default iOS Simulator runtime so you can install apps by dragging them in, and inject tweaks.

When launching the app in the Simulator I got:

```text
Error
The requested URL was not found on this server.
Initialization error
```

![Initialization error dialog shown at launch](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c95196990045adc.png)

![Initialization error dialog shown at launch](https://noh.am/en/posts/canard/initialization-error_hu_74c6d77c68aedcad.webp "Initialization error dialog shown at launch")

Initialization error dialog shown at launch

This error isn’t very helpful, so I looked at the Console, and we can see that early on, the app kicks off a background download of a zip file:

```log
url: https://kiosque-lce.immanens.com/std/v3/dist.zip
BackgroundSession <E01BB0C1-...> session setup will wait for reply...
identifier com.immanens.documentdownloader...
```

That `dist.zip` is the packaged web content (HTML/JS/CSS) loaded into the app’s embedded `WebView`. Immanens is the digital-newsstand platform this app is built on, so the native shell is mostly a wrapper around a web reader plus the DLY document engine (which I’ll talk about later).

Using the Console again, we can see that the background download fails with:

```log
No XPC connection in Simulator
BackgroundSession ... an error occurred on the xpc connection to setup the background session: ... connection to service named com.apple.nsurlsessiond
BackgroundSession ... failed to create a background NSURLSessionDownloadTask, as remote session is unavailable
Task <7E4EB002-...> finished with error [-1] "unknown error" ... NSErrorFailingURLStringKey=https://kiosque-lce.immanens.com/std/v3/dist.zip
```

This is a well-known Simulator limitation: background `NSURLSession` sessions don’t work there, because there’s no `nsurlsessiond` daemon backing them. The app asks for a background session, gets a broken one, and `dist.zip` never lands.

Shortly after, the main frame load fails too:

```log
WebPageProxy::didFailProvisionalLoadForFrame: ... domain=NSURLErrorDomain, code=-1100
```

`-1100` is `NSURLErrorFileDoesNotExist`, the app tried to load a local file that isn’t there because the zip never downloaded. That’s what surfaces as “The requested URL was not found on this server.”

The fix is quite easy with a [Theos](https://theos.dev/) tweak (see [BGSessionFix](https://github.com/NohamR/Tweaks/tree/main/BGSessionFix) in my tweak repo):

```obj-c
#import <Foundation/Foundation.h>

%hook NSURLSessionConfiguration

+ (NSURLSessionConfiguration *)backgroundSessionConfigurationWithIdentifier:(NSString *)identifier {
    NSLog(@"[BGSessionFix] Redirecting background session '%@' to a default (foreground) config", identifier);
    return [NSURLSessionConfiguration defaultSessionConfiguration];
}

%end
```

The tweak hooks `backgroundSessionConfigurationWithIdentifier:` so that when it’s called, the background network request is redirected to a normal network request, which succeeds on a Simulator.

With the tweak installed, the app downloads its zip and the reader actually starts:

```log
default	16:47:34.343287+0200	LeCanardEnchaine	[BGSessionFix] Redirecting background session 'com.immanens.documentdownloader.1787582854.343268' to a default (foreground) config
```

## What the app actually downloads

Now that the app is running, we can get to the interesting part. With a MITM proxy in front of the Simulator, I can see exactly what it does when you download an issue. First, a `get-download-info` call to Phenix:

```bash
curl 'https://phenix2.immanens.com/api/v1/app/369/store/default/sla/download/get-download-info' \
-X POST \
-H 'Host: phenix2.immanens.com' \
-H 'x-user-token: [JWT TOKEN REDACTED]' \
-H 'Connection: keep-alive' \
-H 'Accept: */*' \
-H 'User-Agent: LeCanardEnchaine/2606171137 CFNetwork/1410.1 Darwin/22.6.0' \
-H 'Accept-Language: en-GB,en;q=0.9' \
-H 'Content-Type: application/json' \
--data-raw '{"crypt_mode":"jdly","crypt_value":"[160 random characters]"}'
```

And the response:

```json
{
  "dwnl_file_url": [
    "https://dlyref-beta-bcdn.immanens.com/api/v2/2/document/PVN1/2410/412586/6/dlydoc"
  ],
  "dwnl_drm_url": [
    "https://dlyref-beta.immanens.com/api/v2/2/document/PVN1/2410/412586/drm"
  ],
  "drm_token": "[JWT TOKEN REDACTED]",
  "serial": "PHX2-00000002-029349532-0",
  "subscription": {
    "subscription_id": 676767,
    "start": "2026-01-01 00:00:00",
    "end": "2099-12-31 23:00:00",
    "max_connection": null
  },
  "offer": {
    "offer_id": 251,
    "slug": "canard-num",
    "title": "canard num",
    "format": "numeric"
  },
  "cloud": false
}
```

> About the `subscription` block: `start` matches the first subscription date, and `end` is hardcoded to 2099 and doesn’t reflect the actual subscription ending date. The server doesn’t seem to care.

Two URLs matter here: one for the document (`dlydoc`) and one for the DRM blob. The app downloads both. First the document:

```bash
curl 'https://dlyref-beta-bcdn.immanens.com/api/v2/2/document/PVN1/2410/412586/6/dlydoc' \
-H 'Host: dlyref-beta-bcdn.immanens.com' \
-H 'Accept: */*' \
-H 'Accept-Language: en-GB,en;q=0.9' \
-H 'Connection: keep-alive' \
-H 'User-Agent: LeCanardEnchaine/2606171137 CFNetwork/1410.1 Darwin/22.6.0'
```

We get a ~144 MB file: `412586.DLY`. Then the DRM blob:

```bash
curl 'https://dlyref-beta.immanens.com/api/v2/2/document/PVN1/2410/412586/drm' \
-X POST \
-H 'Host: dlyref-beta.immanens.com' \
-H 'Connection: keep-alive' \
-H 'Accept: */*' \
-H 'User-Agent: LeCanardEnchaine/2606171137 CFNetwork/1410.1 Darwin/22.6.0' \
-H 'Accept-Language: en-GB,en;q=0.9' \
-H 'Content-Type: application/json' \
--data-raw '{"crypted_infos":{"value":"[random characters]","cryptMethod":"jdly"},"scrambling_prefered":"1.1","drm_token":"[JWT TOKEN REDACTED]"}'
```

We get `crypted.dat`:

![Hexdump of crypted.dat](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff633e807f0ee28d.png)

![Hexdump of crypted.dat](https://noh.am/en/posts/canard/crypted-xxd_hu_55a52499eb7fef0.webp "Hexdump of crypted.dat")

Hexdump of crypted.dat

The tail of that blob is a plain HTML error page:

```text
Initialiser Error Occured
```

The server returned a `500 Internal Server Error`. So the DRM endpoint was having a bad day, and the app stored the error page as the encrypted payload anyway. Weird, but the issue opens fine in the app…

So there are two files. The `.DLY` is a proprietary archive with the issue’s content, and `crypted.dat` holds the DRM token and the encrypted infos the downloader reports back. As it turns out, the archive carries everything needed to decrypt the PDF on its own, so `crypted.dat` is mostly about license bookkeeping.

## Recon inside the binary

Time to look at what actually handles these files. Using [`ripgrep`](https://github.com/BurntSushi/ripgrep), the `get-download-info` endpoint shows up in the `DocumentDownloader` framework:

```bash
% rg --binary "get-download-info"
./Payload/LeCanardEnchaine.app/Frameworks/DocumentDownloader.framework/DocumentDownloader: binary file matches (found "\0" byte around offset 5)
```

`DocumentDownloader` imports `DlyCore`, and uses `DlyArchiveVersion`, `DlyArchiveDRM` and `DlyCoreArchive`:

```text
UNDEF:00000000000C88B0 ; Imports from @rpath/DlyCore.framework/DlyCore
UNDEF:00000000000C88B8                 IMPORT _OBJC_CLASS_$_DlyArchiveReader
UNDEF:00000000000C88B8                                         ; DATA XREF: sub_60054+174↑o
```

And on the rendering side, `PDFReader` sits between DlyCore and [PSPDFKit](https://pspdfkit.com/). Which is exactly the architecture I needed: we know for sure that the app loads a PDF from this archive!

## Reversing the DLY file format

My first idea was lazy: let [`binwalk`](https://github.com/ReFirmLabs/binwalk) figure it out.

```bash
% binwalk ./411477.DLY

DECIMAL       HEXADECIMAL     DESCRIPTION
--------------------------------------------------------------------------------
11255782      0xABBFE6        JPEG image data, JFIF standard 1.01
11271217      0xABFC31        JPEG image data, JFIF standard 1.01
11285386      0xAC338A        JPEG image data, JFIF standard 1.01
11299292      0xAC69DC        JPEG image data, JFIF standard 1.01
11313178      0xACA01A        JPEG image data, JFIF standard 1.01
11327505      0xACD811        JPEG image data, JFIF standard 1.01
11341412      0xAD0E64        JPEG image data, JFIF standard 1.01
11355530      0xAD458A        JPEG image data, JFIF standard 1.01
12408715      0xBD578B        XML document, version: "1.0"
12854305      0xC42421        Zip archive data, at least v2.0 to extract, compressed size: 2778, uncompressed size: 6545, name: Entities/Entity1676695.xml
13335423      0xCB7B7F        Zip archive data, at least v2.0 to extract, compressed size: 46110, uncompressed size: 47331, name: Images/ar-1676671-tf-65327219-1-notext.jpg
13506889      0xCE1949        Zip archive data, at least v2.0 to extract, compressed size: 118798, uncompressed size: 123778, name: Images/ar-1676805-tf-65327333-1-noctext.jpg
... (more zip archives)
79442107      0x4BC30BB       Zip archive data, at least v2.0 to extract, compressed size: 722, uncompressed size: 1908, name: Entities/Entity1676645.xml
80022793      0x4C50D09       Zip archive data, at least v2.0 to extract, compressed size: 2099, uncompressed size: 4920, name: Entities/Entity1676807.xml
```

The output was quite promising, so I ran `binwalk -e` to extract the files:

```bash
% tree _411477.DLY.extracted
_411477.DLY.extracted
├── 10D4268.zip
├── C42421.zip
├── Entities
│   └── Entity1676695.xml
└── toc.json

2 directories, 4 files
```

And the two zips are broken..

```bash
% unzip 10D4268.zip
  End-of-central-directory signature not found.  Either this file is not
  a zipfile, or it constitutes one disk of a multi-part archive.  In the
  latter case the central directory and zipfile comment will be found on
  the last disk(s) of this archive.
```

So the magic numbers used by the ZIP format were well identified, but the actual content of the zip files was scrambled. Time for [IDA](https://hex-rays.com/ida-pro).

### The archive classes

I loaded `DlyCore` into IDA and looked for the archive class:

```text
__ZN12DeliveryCore13DlyArchiveFile4OpenEPKciPci
__ZN12DeliveryCore13DlyArchiveFile9LightOpenEPKciPci
__ZN12DeliveryCore13DlyArchiveFile4ReadER7BinFileiiiPc
```

`Open`, `LightOpen`, `Read` … that smells like a container format. The Objective-C side wraps it in `DlyCoreArchive`, whose entry point is `-[DlyCoreArchive openArchiveWithType:error:]`:

```c
bool __cdecl -[DlyCoreArchive openArchiveWithType:error:](DlyCoreArchive *self, SEL a2, unsigned __int64 a3, id *a4)
{
  DeliveryCore::DlyArchiveFile *v7; // x22
  DeliveryCore::DlyArchiveFile *v8; // x21
  NSString *v9; // x20
  char v10; // w0
  bool v11; // w21
  DeliveryCore::DlyArchiveFile *v12; // x21
  __int64 v13; // x3

  if ( !-[DlyCoreArchive archive](self, "archive") )
  {
    v7 = (DeliveryCore::DlyArchiveFile *)operator new(__sz: 0x118u);
    DeliveryCore::DlyArchiveFile::DlyArchiveFile(this: v7);
    -[DlyCoreArchive setArchive:](self, "setArchive:", v7);
    if ( !-[DlyCoreArchive archive](self, "archive") )
    {
      v13 = 30;
      goto LABEL_15;
    }
  }
  switch ( a3 )
  {
    case 0uLL:
      return 1;
    case 1uLL:
      v12 = -[DlyCoreArchive archive](self, "archive");
      v9 = objc_retainAutorelease(objc_retainAutoreleasedReturnValue(-[DlyCoreArchive archiveFilePath](self, "archiveFilePath")));
      v10 = DeliveryCore::DlyArchiveFile::LightOpen(this: v12, a2: -[NSString UTF8String](v9, "UTF8String"), a3: 0);
      break;
    case 2uLL:
      v8 = -[DlyCoreArchive archive](self, "archive");
      v9 = objc_retainAutorelease(objc_retainAutoreleasedReturnValue(-[DlyCoreArchive archiveFilePath](self, "archiveFilePath")));
      v10 = DeliveryCore::DlyArchiveFile::Open(this: v8, a2: -[NSString UTF8String](v9, "UTF8String"), a3: 0, a4: 0);
      break;
    default:
      v11 = 0;
      if ( !a4 )
        return v11;
      goto LABEL_12;
  }
  v11 = v10;
  objc_release(v9);
  if ( !a4 )
    return v11;
LABEL_12:
  if ( !v11 )
  {
    v13 = 20;
LABEL_15:
    v11 = 0;
    *a4 = objc_autorelease(
            objc_retainAutoreleasedReturnValue(
              +[NSError errorWithDomain:code:userInfo:](
                &OBJC_CLASS___NSError,
                "errorWithDomain:code:userInfo:",
                CFSTR("com.immanens.DeliveryCore.ErrorDomain"),
                v13,
                0)));
  }
  return v11;
}
```

Click to expand the decompiled functions

```c
char *__fastcall DeliveryCore::DlyArchiveFile::LightOpen(DeliveryCore::DlyArchiveFile *this, char *a2, char **a3)
{
  char *v3; // x20
  int headers; // w0
  int docparams; // w0
  int catalogentry; // w0
  int cleardocinfos; // w0
  int metadata; // w0
  __int64 v12; // x21
  __int64 DataValueSet; // x21
  __int64 tm_year_high; // x9
  char v15; // w8
  DeliveryCore::Version *v16; // x0
  tm *v17; // x1
  __int64 v18; // x21
  __int64 v19; // x21
  __int64 Integer; // x21
  __int64 v21; // x22
  __int64 v22; // x22
  __int64 v23; // x23
  void **v24; // x0
  std::string::size_type size; // x8
  char *v26; // x0
  char *v27; // x21
  __int64 v28; // x22
  void *v29[2]; // [xsp+30h] [xbp-210h] BYREF
  char v30; // [xsp+47h] [xbp-1F9h]
  void *v31[2]; // [xsp+48h] [xbp-1F8h] BYREF
  char v32; // [xsp+5Fh] [xbp-1E1h]
  tm v33; // [xsp+60h] [xbp-1E0h] BYREF
  void *v34[2]; // [xsp+98h] [xbp-1A8h] BYREF
  char v35; // [xsp+AFh] [xbp-191h]
  std::string v36; // [xsp+B0h] [xbp-190h] BYREF
  void *v37[2]; // [xsp+C8h] [xbp-178h] BYREF
  char v38; // [xsp+DFh] [xbp-161h]
  void *v39[2]; // [xsp+E0h] [xbp-160h] BYREF
  char v40; // [xsp+F7h] [xbp-149h]
  void *v41[2]; // [xsp+F8h] [xbp-148h] BYREF
  char v42; // [xsp+10Fh] [xbp-131h]
  void *__p[2]; // [xsp+110h] [xbp-130h] BYREF
  char v44; // [xsp+127h] [xbp-119h]
  std::string v45; // [xsp+128h] [xbp-118h] BYREF
  unsigned int v46; // [xsp+144h] [xbp-FCh] BYREF
  void *v47[2]; // [xsp+148h] [xbp-F8h] BYREF
  char v48; // [xsp+15Fh] [xbp-E1h]
  void *v49[2]; // [xsp+160h] [xbp-E0h] BYREF
  char v50; // [xsp+177h] [xbp-C9h]
  void *v51[2]; // [xsp+178h] [xbp-C8h] BYREF
  char v52; // [xsp+18Fh] [xbp-B1h]
  _BYTE v53[120]; // [xsp+190h] [xbp-B0h] BYREF
  __int64 v54; // [xsp+208h] [xbp-38h]

  v3 = a2;
  v54 = -1;
  if ( a2 )
  {
    if ( !*a2 )
      return 0;
    DeliveryCore::DlyArchiveFile::Close(this);
    headers = DeliveryCore::DlyArchiveFile::_load_headers(this, a2: v3, a3);
    *((_DWORD *)this + 62) = headers;
    if ( headers )
      return 0;
    docparams = DeliveryCore::DlyArchiveFile::_load_docparams(this);
    *((_DWORD *)this + 62) = docparams;
    if ( docparams )
      return 0;
    catalogentry = DeliveryCore::DlyArchiveFile::_load_catalogentry(this);
    *((_DWORD *)this + 62) = catalogentry;
    if ( catalogentry )
    {
      return 0;
    }
    else
    {
      std::string::basic_string[abi:ne180100]<0>(a1: (int)v51, __s: v3);
      BinFile::BinFile(a1: v53, a2: v51, a3: 1);
      if ( v52 < 0 )
        operator delete(__p: v51[0]);
      if ( (unsigned int)DeliveryCore::Version::IsSup(
                           this: (DeliveryCore::DlyArchiveFile *)((char *)this + 4),
                           a2: 1,
                           a3: 5) )
      {
        BinFile::Seek(a1: v53, a2: *((int *)this + 17), a3: 0);
        DeliveryCore::FileEntryDesc::FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)&v33);
        DeliveryCore::FileEntryDesc::Load(
          this: (DeliveryCore::FileEntryDesc *)&v33,
          a2: (BinFile *)v53,
          a3: (DeliveryCore::DlyArchiveFile *)((char *)this + 4));
        DeliveryCore::FileEntryDesc::~FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)&v33);
      }
      cleardocinfos = DeliveryCore::DlyArchiveFile::_load_cleardocinfos(this);
      *((_DWORD *)this + 62) = cleardocinfos;
      v3 = (char *)(cleardocinfos == 0);
      if ( !cleardocinfos )
      {
        metadata = DeliveryCore::DlyArchiveFile::_load_metadata(this);
        *((_DWORD *)this + 62) = metadata;
        if ( metadata == -21 )
        {
          *((_DWORD *)this + 62) = 0;
        }
        else if ( !metadata )
        {
          SetFreeReadMachineIdentifier(__s: 0);
          v12 = *((_QWORD *)this + 34);
          std::string::basic_string[abi:ne180100]<0>(a1: (int)v49, __s: "view");
          DataValueSet = DataValueSet::GetDataValueSet(a1: v12, a2: v49, a3: 1);
          if ( v50 < 0 )
            operator delete(__p: v49[0]);
          if ( DataValueSet )
          {
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v47, __s: "freereadversion");
            DataValueSet::GetString(a1: &v33, a2: DataValueSet, a3: v47);
            if ( v48 < 0 )
              operator delete(__p: v47[0]);
            tm_year_high = HIBYTE(v33.tm_year);
            v15 = HIBYTE(v33.tm_year);
            if ( v33.tm_year < 0 )
              tm_year_high = *(_QWORD *)&v33.tm_hour;
            if ( tm_year_high )
            {
              v16 = (DeliveryCore::Version *)DeliveryCore::Version::Version(this: (DeliveryCore::Version *)&v46);
              if ( v33.tm_year >= 0 )
                v17 = &v33;
              else
                v17 = *(tm **)&v33.tm_sec;
              DeliveryCore::Version::Set(this: v16, a2: (const char *)v17);
              if ( (unsigned int)DeliveryCore::Version::IsEqual(this: (DeliveryCore::Version *)&v46, a2: 9, a3: 0) )
              {
                v18 = *((_QWORD *)this + 33);
                std::string::basic_string[abi:ne180100]<0>(a1: (int)__p, __s: "logisticid");
                DataValueSet::GetString(a1: &v45, a2: v18, a3: __p);
                if ( v44 < 0 )
                  operator delete(__p: __p[0]);
                v19 = *((_QWORD *)this + 33);
                std::string::basic_string[abi:ne180100]<0>(a1: (int)v41, __s: "pubid");
                Integer = DataValueSet::GetInteger(a1: v19, a2: v41, a3: 0);
                if ( v42 < 0 )
                  operator delete(__p: v41[0]);
                v21 = *((_QWORD *)this + 33);
                std::string::basic_string[abi:ne180100]<0>(a1: (int)v39, __s: "docid");
                v22 = DataValueSet::GetInteger(a1: v21, a2: v39, a3: 0);
                if ( v40 < 0 )
                  operator delete(__p: v39[0]);
                v23 = v46;
                if ( SHIBYTE(v45.__r_.__value_.__r.__words[2]) < 0 )
                  std::string::__init_copy_ctor_external(
                    this: &v36,
                    __s: v45.__r_.__value_.__l.__data_,
                    __sz: v45.__r_.__value_.__l.__size_);
                else
                  v36 = v45;
                DeliveryCore::ComputeFreeReadSignature(a1: v37, a2: v23, a3: &v36, a4: Integer, a5: v22);
                if ( SHIBYTE(v36.__r_.__value_.__r.__words[2]) < 0 )
                  operator delete(__p: v36.__r_.__value_.__l.__data_);
                if ( v38 >= 0 )
                  v24 = v37;
                else
                  v24 = (void **)v37[0];
                SetFreeReadMachineIdentifier(__s: (std::string::value_type *)v24);
                if ( v38 < 0 )
                  operator delete(__p: v37[0]);
                if ( SHIBYTE(v45.__r_.__value_.__r.__words[2]) < 0 )
                  operator delete(__p: v45.__r_.__value_.__l.__data_);
              }
              v15 = HIBYTE(v33.tm_year);
            }
            if ( v15 < 0 )
              operator delete(__p: *(void **)&v33.tm_sec);
          }
        }
        std::string::basic_string[abi:ne180100]<0>(a1: (int)v34, __s: "docdate");
        DeliveryCore::DlyArchiveFile::GetStringDocInfo(a1: &v45, a2: this, a3: v34);
        if ( v35 < 0 )
          operator delete(__p: v34[0]);
        size = HIBYTE(v45.__r_.__value_.__r.__words[2]);
        if ( (v45.__r_.__value_.__r.__words[2] & 0x8000000000000000LL) != 0LL )
          size = v45.__r_.__value_.__l.__size_;
        if ( !size )
        {
          BinFile::GetFileCMAtime(this: (BinFile *)v53, a2: 0, a3: &v33, a4: 0);
          v26 = (char *)calloc(__count: 0x100u, __size: 1u);
          if ( v26 )
          {
            v27 = v26;
            snprintf(
              __str: v26,
              __size: 0x100u,
              __format: "%04d-%02d-%02d %02d:%02d:%02d",
              v33.tm_year + 1900,
              v33.tm_mon + 1,
              v33.tm_mday,
              v33.tm_hour,
              v33.tm_min,
              v33.tm_sec);
            v28 = *((_QWORD *)this + 33);
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v31, __s: "docdate");
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v29, __s: v27);
            DataValueSet::SetString(a1: v28, a2: v31, a3: v29);
            if ( v30 < 0 )
              operator delete(__p: v29[0]);
            if ( v32 < 0 )
              operator delete(__p: v31[0]);
            free(a1: v27);
          }
        }
        BinFile::Close(this: (BinFile *)v53);
        DeliveryCore::DlyArchiveFile::_load_filescramblers(this);
        *((_DWORD *)this + 62) = 0;
        *((_BYTE *)this + 104) = 1;
        if ( SHIBYTE(v45.__r_.__value_.__r.__words[2]) < 0 )
          operator delete(__p: v45.__r_.__value_.__l.__data_);
      }
      BinFile::~BinFile(this: (BinFile *)v53);
    }
  }
  return v3;
}
```

![The delivery catalog entry](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4065c1987170b6d8.png)

```c
__int64 __fastcall DeliveryCore::DlyArchiveFile::Open(DeliveryCore::DlyArchiveFile *this, char *a2, char a3, char **a4)
{
  int headers; // w0
  int docparams; // w0
  int catalogentry; // w0
  int cleardocinfos; // w0
  int metadata; // w0
  __int64 v13; // x22
  __int64 DataValueSet; // x22
  unsigned __int64 v15; // x9
  unsigned __int8 v16; // w8
  const char *v17; // x1
  __int64 v18; // x22
  __int64 v19; // x22
  __int64 Integer; // x22
  __int64 v21; // x23
  __int64 v22; // x23
  __int64 v23; // x24
  void **v24; // x0
  int docinfos; // w0
  __int64 v26; // x20
  unsigned __int64 v28; // x8
  char *v29; // x0
  char *v30; // x20
  __int64 v31; // x21
  void *v32[2]; // [xsp+38h] [xbp-228h] BYREF
  char v33; // [xsp+4Fh] [xbp-211h]
  void *v34[2]; // [xsp+50h] [xbp-210h] BYREF
  char v35; // [xsp+67h] [xbp-1F9h]
  tm v36; // [xsp+68h] [xbp-1F8h] BYREF
  void *v37[2]; // [xsp+A0h] [xbp-1C0h] BYREF
  char v38; // [xsp+B7h] [xbp-1A9h]
  void *v39[2]; // [xsp+B8h] [xbp-1A8h] BYREF
  char v40; // [xsp+CFh] [xbp-191h]
  std::string v41; // [xsp+D0h] [xbp-190h] BYREF
  void *v42[2]; // [xsp+F0h] [xbp-170h] BYREF
  unsigned __int8 v43; // [xsp+107h] [xbp-159h]
  void *v44[2]; // [xsp+108h] [xbp-158h] BYREF
  char v45; // [xsp+11Fh] [xbp-141h]
  void *v46[2]; // [xsp+120h] [xbp-140h] BYREF
  char v47; // [xsp+137h] [xbp-129h]
  void *v48[2]; // [xsp+138h] [xbp-128h] BYREF
  char v49; // [xsp+14Fh] [xbp-111h]
  unsigned int v50; // [xsp+154h] [xbp-10Ch] BYREF
  void *__p[2]; // [xsp+158h] [xbp-108h] BYREF
  char v52; // [xsp+16Fh] [xbp-F1h]
  void *v53[2]; // [xsp+170h] [xbp-F0h] BYREF
  char v54; // [xsp+187h] [xbp-D9h]
  void *v55[2]; // [xsp+188h] [xbp-D8h] BYREF
  char v56; // [xsp+19Fh] [xbp-C1h]
  void *v57[2]; // [xsp+1A0h] [xbp-C0h] BYREF
  unsigned __int8 v58; // [xsp+1B7h] [xbp-A9h]
  __int64 v59; // [xsp+218h] [xbp-48h]

  v59 = -1;
  DeliveryCore::DlyArchiveFile::Close(this);
  headers = DeliveryCore::DlyArchiveFile::_load_headers(this, a2, a3: a4);
  *((_DWORD *)this + 62) = headers;
  if ( headers )
    return 0;
  docparams = DeliveryCore::DlyArchiveFile::_load_docparams(this);
  *((_DWORD *)this + 62) = docparams;
  if ( docparams )
    return 0;
  catalogentry = DeliveryCore::DlyArchiveFile::_load_catalogentry(this);
  *((_DWORD *)this + 62) = catalogentry;
  if ( catalogentry )
    return 0;
  if ( (unsigned int)DeliveryCore::Version::IsSup(
                       this: (DeliveryCore::DlyArchiveFile *)((char *)this + 4),
                       a2: 1,
                       a3: 5) )
  {
    std::string::basic_string[abi:ne180100]<0>(a1: (int)v55, __s: a2);
    BinFile::BinFile(a1: v57, a2: v55, a3: 1);
    if ( v56 < 0 )
      operator delete(__p: v55[0]);
    if ( (BinFile::isOpened(this: (BinFile *)v57) & 1) == 0 )
    {
      BinFile::~BinFile(this: (BinFile *)v57);
      return 0;
    }
    BinFile::Seek(a1: v57, a2: *((int *)this + 17), a3: 0);
    DeliveryCore::FileEntryDesc::FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)&v36);
    DeliveryCore::FileEntryDesc::Load(
      this: (DeliveryCore::FileEntryDesc *)&v36,
      a2: (BinFile *)v57,
      a3: (DeliveryCore::DlyArchiveFile *)((char *)this + 4));
    BinFile::Close(this: (BinFile *)v57);
    DeliveryCore::FileEntryDesc::~FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)&v36);
    BinFile::~BinFile(this: (BinFile *)v57);
  }
  cleardocinfos = DeliveryCore::DlyArchiveFile::_load_cleardocinfos(this);
  *((_DWORD *)this + 62) = cleardocinfos;
  if ( cleardocinfos )
    return 0;
  metadata = DeliveryCore::DlyArchiveFile::_load_metadata(this);
  *((_DWORD *)this + 62) = metadata;
  if ( metadata == -21 )
  {
    *((_DWORD *)this + 62) = 0;
  }
  else
  {
    if ( !metadata )
    {
      SetFreeReadMachineIdentifier(__s: 0);
      v13 = *((_QWORD *)this + 34);
      std::string::basic_string[abi:ne180100]<0>(a1: (int)v53, __s: "view");
      DataValueSet = DataValueSet::GetDataValueSet(a1: v13, a2: v53, a3: 1);
      if ( v54 < 0 )
        operator delete(__p: v53[0]);
      if ( DataValueSet )
      {
        std::string::basic_string[abi:ne180100]<0>(a1: (int)__p, __s: "freereadversion");
        DataValueSet::GetString(a1: v57, a2: DataValueSet, a3: __p);
        if ( v52 < 0 )
          operator delete(__p: __p[0]);
        v15 = v58;
        v16 = v58;
        if ( (v58 & 0x80u) != 0 )
          v15 = (unsigned __int64)v57[1];
        if ( v15 )
        {
          DeliveryCore::Version::Version(this: &v50);
          if ( (v58 & 0x80u) == 0 )
            v17 = (const char *)v57;
          else
            v17 = (const char *)v57[0];
          DeliveryCore::Version::Set(this: (DeliveryCore::Version *)&v50, a2: v17);
          if ( (unsigned int)DeliveryCore::Version::IsEqual(this: (DeliveryCore::Version *)&v50, a2: 9, a3: 0) )
          {
            v18 = *((_QWORD *)this + 33);
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v48, __s: "logisticid");
            DataValueSet::GetString(a1: &v36, a2: v18, a3: v48);
            if ( v49 < 0 )
              operator delete(__p: v48[0]);
            v19 = *((_QWORD *)this + 33);
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v46, __s: "pubid");
            Integer = DataValueSet::GetInteger(a1: v19, a2: v46, a3: 0);
            if ( v47 < 0 )
              operator delete(__p: v46[0]);
            v21 = *((_QWORD *)this + 33);
            std::string::basic_string[abi:ne180100]<0>(a1: (int)v44, __s: "docid");
            v22 = DataValueSet::GetInteger(a1: v21, a2: v44, a3: 0);
            if ( v45 < 0 )
              operator delete(__p: v44[0]);
            v23 = v50;
            if ( SHIBYTE(v36.tm_year) < 0 )
              std::string::__init_copy_ctor_external(
                this: &v41,
                __s: *(const std::string::value_type **)&v36.tm_sec,
                __sz: *(std::string::size_type *)&v36.tm_hour);
            else
              v41 = *(std::string *)&v36.tm_sec;
            DeliveryCore::ComputeFreeReadSignature(a1: v42, a2: v23, a3: &v41, a4: Integer, a5: v22);
            if ( SHIBYTE(v41.__r_.__value_.__r.__words[2]) < 0 )
              operator delete(__p: v41.__r_.__value_.__l.__data_);
            if ( (v43 & 0x80u) == 0 )
              v24 = v42;
            else
              v24 = (void **)v42[0];
            SetFreeReadMachineIdentifier(__s: (std::string::value_type *)v24);
            if ( (char)v43 < 0 )
              operator delete(__p: v42[0]);
            if ( SHIBYTE(v36.tm_year) < 0 )
              operator delete(__p: *(void **)&v36.tm_sec);
          }
          v16 = v58;
        }
        if ( (v16 & 0x80) != 0 )
          operator delete(__p: v57[0]);
      }
      metadata = *((_DWORD *)this + 62);
    }
    if ( metadata )
      return 0;
  }
  docinfos = DeliveryCore::DlyArchiveFile::_load_docinfos(this, a2: 0);
  *((_DWORD *)this + 62) = docinfos;
  if ( (a3 & 1) == 0 )
  {
    if ( docinfos )
      return 0;
  }
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v39, __s: "docdate");
  DeliveryCore::DlyArchiveFile::GetStringDocInfo(a1: v42, a2: this, a3: v39);
  if ( v40 < 0 )
    operator delete(__p: v39[0]);
  v28 = v43;
  if ( (v43 & 0x80u) != 0 )
    v28 = (unsigned __int64)v42[1];
  if ( v28 )
    goto LABEL_68;
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v37, __s: a2);
  BinFile::BinFile(a1: v57, a2: v37, a3: 1);
  if ( v38 < 0 )
    operator delete(__p: v37[0]);
  if ( (BinFile::isOpened(this: (BinFile *)v57) & 1) != 0 )
  {
    BinFile::GetFileCMAtime(this: (BinFile *)v57, a2: 0, a3: &v36, a4: 0);
    v29 = (char *)calloc(__count: 0x100u, __size: 1u);
    if ( v29 )
    {
      v30 = v29;
      snprintf(
        __str: v29,
        __size: 0x100u,
        __format: "%04d-%02d-%02d %02d:%02d:%02d",
        v36.tm_year + 1900,
        v36.tm_mon + 1,
        v36.tm_mday,
        v36.tm_hour,
        v36.tm_min,
        v36.tm_sec);
      v31 = *((_QWORD *)this + 33);
      std::string::basic_string[abi:ne180100]<0>(a1: (int)v34, __s: "docdate");
      std::string::basic_string[abi:ne180100]<0>(a1: (int)v32, __s: v30);
      DataValueSet::SetString(a1: v31, a2: v34, a3: v32);
      if ( v33 < 0 )
        operator delete(__p: v32[0]);
      if ( v35 < 0 )
        operator delete(__p: v34[0]);
      free(a1: v30);
    }
    BinFile::Close(this: (BinFile *)v57);
    BinFile::~BinFile(this: (BinFile *)v57);
LABEL_68:
    DeliveryCore::DlyArchiveFile::_load_filescramblers(this);
    v26 = 1;
    *((_BYTE *)this + 104) = 1;
    *((_DWORD *)this + 62) = 0;
    goto LABEL_69;
  }
  BinFile::~BinFile(this: (BinFile *)v57);
  v26 = 0;
LABEL_69:
  if ( (char)v43 < 0 )
    operator delete(__p: v42[0]);
  return v26;
}
```

The `type` argument drives a switch: `1` goes to `DeliveryCore::DlyArchiveFile::LightOpen`, `2` goes to `DeliveryCore::DlyArchiveFile::Open`, and anything else just gets you an `NSError`. The one I care about is `Open`, and its reading order: headers, document parameters, delivery catalog, file table, document infos, metadata… and then `_load_filescramblers`.

I see “scramblers”, so nothing in this container is encrypted, but it’s actively shuffled and that’s the entire explanation for the `binwalk` mess..

### The header

`Open` starts with `_load_headers`, the layout is really simple:

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::DlyArchiveFile::_load_headers(
        DeliveryCore::DlyArchiveFile *this,
        char *a2,
        const char **a3)
{
  const char *v6; // x0
  char **v7; // x21
  const char *v8; // t1
  __int64 v9; // x21
  int *v11; // x2
  __int64 v12; // x21
  __int64 v13; // x21
  void **v14; // x20
  __int128 v15; // [xsp+0h] [xbp-140h] BYREF
  __int64 v16; // [xsp+10h] [xbp-130h]
  __int64 v17; // [xsp+18h] [xbp-128h] BYREF
  _BYTE v18[24]; // [xsp+20h] [xbp-120h] BYREF
  DeliveryCore::BaseFileEntry **v19; // [xsp+38h] [xbp-108h] BYREF
  char __s2[4]; // [xsp+40h] [xbp-100h] BYREF
  unsigned int v21; // [xsp+44h] [xbp-FCh] BYREF
  void *__p; // [xsp+48h] [xbp-F8h] BYREF
  char v23; // [xsp+5Fh] [xbp-E1h]
  int __src[8]; // [xsp+60h] [xbp-E0h] BYREF
  __int128 v25; // [xsp+80h] [xbp-C0h]
  __int64 v26; // [xsp+90h] [xbp-B0h]
  _BYTE v27[120]; // [xsp+A0h] [xbp-A0h] BYREF
  __int64 v28; // [xsp+118h] [xbp-28h]

  v28 = -1;
  if ( a2 )
  {
    BinFile::BinFile(this: (BinFile *)v27);
    std::string::basic_string[abi:ne180100]<0>(a1: (int)&__p, __s: a2);
    BinFile::Open(this: (BinFile *)v27);
    if ( v23 < 0 )
      operator delete(__p);
    if ( (BinFile::isOpened(this: (BinFile *)v27) & 1) != 0 )
    {
      BinFile::Seek(a1: v27, a2: 0, a3: 0);
      DeliveryCore::Version::Version(this: &v21);
      if ( !a3 )
        a3 = (const char **)DeliveryCore::defsignatures;
      if ( (unsigned int)BinFile::Read(this: (BinFile *)v27, a2: __s2, a3: 1, a4: 4) == 1 && (v6 = *a3) != 0 )
      {
        v7 = (char **)(a3 + 1);
        while ( strcmp(__s1: v6, __s2) )
        {
          v8 = *v7++;
          v6 = v8;
          if ( !v8 )
            goto LABEL_12;
        }
        if ( (unsigned int)DeliveryCore::Version::Load(this: (DeliveryCore::Version *)&v21, a2: (BinFile *)v27) )
        {
          v9 = 4294967285LL;
          if ( (__int16)v21 < 0
            || SHIWORD(v21) < 0
            || (DeliveryCore::Version::IsInf(this: (DeliveryCore::Version *)&v21, a2: 1, a3: 0) & 1) != 0 )
          {
            goto LABEL_15;
          }
          memset(__src, 0, sizeof(__src));
          v25 = 0u;
          v26 = 0;
          HIDWORD(v19) = -1;
          if ( !(unsigned int)DeliveryCore::Version::IsSupEqual(this: (DeliveryCore::Version *)&v21, a2: 1, a3: 0)
            || (BinFile::ReadInt(this: (BinFile *)v27, a2: (int *)&v19 + 1) & 1) != 0
            && (unsigned int)BinFile::Read(this: (BinFile *)v27, a2: __src, a3: SHIDWORD(v19), a4: 4) )
          {
            LODWORD(v19) = 0;
            if ( (BinFile::Seek(a1: v27, a2: __src[2], a3: 0) & 1) != 0 )
            {
              if ( (unsigned int)BinFile::ReadInt(this: (BinFile *)v27, a2: (int *)&v19) )
              {
                DeliveryCore::FileEntryDesc::FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)v18);
                if ( !(unsigned int)DeliveryCore::Version::IsSupEqual(this: (DeliveryCore::Version *)&v21, a2: 1, a3: 6)
                  || (BinFile::Seek(a1: v27, a2: SHIDWORD(v26), a3: 0) & 1) != 0
                  && (unsigned int)DeliveryCore::FileEntryDesc::Load(
                                     this: (DeliveryCore::FileEntryDesc *)v18,
                                     a2: (BinFile *)v27,
                                     a3: (DeliveryCore::Version *)&v21) )
                {
                  v17 = 0;
                  if ( (BinFile::Seek(a1: v27, a2: SHIDWORD(v25), a3: 0) & 1) != 0 )
                  {
                    v12 = (unsigned int)v19;
                    if ( !(_DWORD)v19 )
                      goto LABEL_36;
                    DeliveryCore::DlyArchiveFile::_clear_filetable(
                      this: (DeliveryCore::DlyArchiveFile *)&v17,
                      a2: &v19,
                      a3: v11);
                    if ( !(unsigned int)DeliveryCore::DlyArchiveFile::_expand_filetable(
                                          a1: v21,
                                          a2: &v17,
                                          a3: &v19,
                                          a4: v12) )
                    {
                      v9 = 4294967277LL;
                      goto LABEL_44;
                    }
                    if ( (int)v19 < 1 )
                    {
LABEL_36:
                      *((_DWORD *)this + 1) = v21;
                      if ( SHIDWORD(v19) >= 1 )
                        memcpy(__dst: (char *)this + 16, __src, __n: 4LL * HIDWORD(v19));
                      DeliveryCore::DlyArchiveFile::_clear_filetable(this);
                      *((_DWORD *)this + 3) = (_DWORD)v19;
                      *((_QWORD *)this + 9) = v17;
                      BinFile::Close(this: (BinFile *)v27);
                      std::string::basic_string[abi:ne180100]<0>(a1: (int)&v15, __s: a2);
                      v14 = (void **)((char *)this + 80);
                      if ( *((char *)this + 103) < 0 )
                        operator delete(__p: *v14);
                      *(_OWORD *)v14 = v15;
                      *((_QWORD *)this + 12) = v16;
                      *((_DWORD *)this + 2) = *(_DWORD *)__s2;
                      DeliveryCore::DlyArchiveFile::_reset_dummyfiles_offsets(this);
                      v9 = 0;
                      goto LABEL_44;
                    }
                    v13 = 0;
                    while ( 1 )
                    {
                      (*(void (__fastcall **)(_QWORD))(**(_QWORD **)(v17 + 8 * v13) + 24LL))(a1: *(_QWORD *)(v17 + 8 * v13));
                      if ( ((*(__int64 (__fastcall **)(_QWORD, _BYTE *, unsigned int *))(**(_QWORD **)(v17 + 8 * v13)
                                                                                       + 40LL))(
                              a1: *(_QWORD *)(v17 + 8 * v13),
                              a2: v27,
                              a3: &v21)
                          & 1) == 0 )
                        break;
                      if ( ++v13 >= (int)v19 )
                        goto LABEL_36;
                    }
                  }
                }
                v9 = 4294967292LL;
LABEL_44:
                DeliveryCore::FileEntryDesc::~FileEntryDesc(this: (DeliveryCore::FileEntryDesc *)v18);
                goto LABEL_15;
              }
            }
          }
          v9 = 4294967292LL;
        }
        else
        {
          v9 = 4294967285LL;
        }
      }
      else
      {
LABEL_12:
        v9 = 4294967278LL;
      }
    }
    else
    {
      v9 = 4294967294LL;
    }
LABEL_15:
    BinFile::~BinFile(this: (BinFile *)v27);
    return v9;
  }
  return 4294967294LL;
}
```

![header.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7a811f58e03b48fe.png)

![header.png](https://noh.am/en/posts/canard/header_hu_5040553b38c96258.webp "The DLY header")

The DLY header

Here is a simplified version:

```c
BinFile::Read(file, signature, 1, 4);        // "DLY\0", checked against a list
DeliveryCore::Version::Load(&version, file); // u16 major, u16 minor
BinFile::ReadInt(file, &count);              // number of section offsets
BinFile::Read(file, offsets, count, 4);      // count * int32, absolute offsets
BinFile::Seek(file, offsets[2], 0);          // the file table lives at offsets[2]
```

On my sample (`412586.DLY`):

```text
magic      : b'DLY\x00'
version    : 1.5
sections   : 13
offsets    : 0x40 0xa5 0x14f 0x153 0x157 0x15b 0x17b 0x17f 0x187 0x18b 0x18f 0x193 0x2fef
```

The sample has 13 offsets, so 13 sections in the file. The first one is `ClearDocumentParams` at `0x40`:

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::ClearDocumentParams::Load(__int64 a1, unsigned int a2, BinFile *a3)
{
  void **v5; // x21
  void *v6; // x0
  void *v7; // x0
  void *v8; // x0
  __int64 result; // x0
  int v10; // [xsp+Ch] [xbp-34h] BYREF

  v5 = (void **)(a1 + 8LL * a2);
  if ( *v5 )
  {
    free(a1: *v5);
    *v5 = 0;
  }
  v6 = *(void **)(a1 + 40);
  if ( v6 )
  {
    free(a1: v6);
    *(_QWORD *)(a1 + 40) = 0;
  }
  v7 = *(void **)(a1 + 56);
  if ( v7 )
  {
    free(a1: v7);
    *(_QWORD *)(a1 + 56) = 0;
  }
  v8 = *(void **)(a1 + 64);
  if ( v8 )
  {
    free(a1: v8);
    *(_QWORD *)(a1 + 64) = 0;
  }
  result = ReadStringAlloc(a1: a3, a2: (char **)v5);
  if ( (_DWORD)result )
  {
    result = ReadStringAlloc(a1: a3, a2: (char **)(a1 + 40));
    if ( (_DWORD)result )
    {
      result = ReadStringAlloc(a1: a3, a2: (char **)(a1 + 56));
      if ( (_DWORD)result )
      {
        result = ReadStringAlloc(a1: a3, a2: (char **)(a1 + 64));
        if ( (_DWORD)result )
        {
          SerialNumber::Load(this: (SerialNumber *)(a1 + 72), a2: a3);
          result = BinFile::ReadInt(this: a3, a2: &v10);
          if ( (_DWORD)result )
            *(_BYTE *)(a1 + 132) = v10 != 0;
        }
      }
    }
  }
  return result;
}
```

![The ClearDocumentParams section](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/20c25cf9d8b88c99.png)

![The ClearDocumentParams section](https://noh.am/en/posts/canard/params_hu_c8a4458b2126cd1a.webp "The ClearDocumentParams section")

The ClearDocumentParams section

```c
// DeliveryCore::ClearDocumentParams::Load
ReadStringAlloc(file, &version);    // "1.4"
ReadStringAlloc(file, &logistic);   // "PVN1"
ReadStringAlloc(file, &pubtitle);   // "Le Canard enchaîné"
ReadStringAlloc(file, &doctitle);   // "5518"
SerialNumber::Load(&serial, file);
BinFile::ReadInt(file, &flag);
```

![Hexdump of the archive header](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/27fec2e72d80eab5.png)

![Hexdump of the archive header](https://noh.am/en/posts/canard/header-xxd_hu_e1d6f608378873e2.webp "Hexdump of the archive header")

Hexdump of the archive header

Then `DeliveryCatalogEntry::Load`, the one carrying the ids I’ve seen in the download URLs:

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::DeliveryCatalogEntry::Load(DeliveryCore::DeliveryCatalogEntry *this, BinFile *a2)
{
  int *v4; // x24
  int *v5; // x25
  int *v6; // x23
  int *v7; // x22
  int *v8; // x21

  *((_QWORD *)this + 16) = 0;
  v4 = (int *)((char *)this + 128);
  *((_DWORD *)this + 12) = 0;
  v5 = (int *)((char *)this + 48);
  *((_DWORD *)this + 36) = 0;
  v6 = (int *)((char *)this + 144);
  *((_DWORD *)this + 37) = 0;
  v7 = (int *)((char *)this + 148);
  *((_DWORD *)this + 52) = 80;
  v8 = (int *)((char *)this + 208);
  *((_DWORD *)this + 38) = 0;
  *((_DWORD *)this + 35) = 0;
  *((_DWORD *)this + 108) = 0;
  *((_BYTE *)this + 436) = 1;
  *((_WORD *)this + 304) = 0;
  *((_DWORD *)this + 117) = 0;
  *((_BYTE *)this + 472) = 0;
  *((_QWORD *)this + 63) = 0;
  if ( (unsigned int)ReadStringAnsi(a1: a2, a2: this)
    && (unsigned int)ReadStringAnsi(a1: a2, a2: (char *)this + 56)
    && (unsigned int)ReadString(a1: a2, a2: (std::string *)this + 1)
    && (unsigned int)ReadString(a1: a2, a2: (std::string *)((char *)this + 80))
    && (unsigned int)ReadString(a1: a2, a2: (std::string *)((char *)this + 104))
    && (unsigned int)BinFile::ReadInt(this: a2, a2: v5)
    && (unsigned int)BinFile::ReadInt(this: a2, a2: v4)
    && (unsigned int)BinFile::ReadInt(this: a2, a2: v6)
    && (unsigned int)BinFile::ReadInt(this: a2, a2: v7)
    && (unsigned int)ReadString(a1: a2, a2: (std::string *)((char *)this + 160))
    && (unsigned int)ReadString(a1: a2, a2: (std::string *)((char *)this + 184))
    && (unsigned int)BinFile::ReadInt(this: a2, a2: v8)
    && (unsigned int)SerialNumber::Load(this: (DeliveryCore::DeliveryCatalogEntry *)((char *)this + 276), a2) )
  {
    return DeliveryCore::Version::Load(this: (DeliveryCore::DeliveryCatalogEntry *)((char *)this + 272), a2);
  }
  else
  {
    return 0;
  }
}
```

![The delivery catalog entry](https://noh.am/en/posts/canard/catalog_hu_ec3aa8becdd547c4.webp "The delivery catalog entry")

The delivery catalog entry

```c
ReadStringAnsi(file, pubtitle);   // "Le Canard enchaîné"
ReadStringAnsi(file, doctitle);   // "5518"
ReadString(file, docdate);        // "2026-08-11 17:28:16"
ReadString(file, ...);            // empty
ReadString(file, ...);            // empty
ReadInt(file, &zero);             // 0
ReadInt(file, &zero);             // 0
ReadInt(file, &logistic_pub_id);  // 2410
ReadInt(file, &logistic_doc_id);  // 412586
ReadString(file, logistic_code);  // "PVN1"
ReadString(file, domain);         // "delivery.immanens.com"
ReadInt(file, &flags);            // 80
SerialNumber::Load(&serial, file); // 48-byte string in this sample
Version::Load(&version, file);     // 1.4
```

There they are: `2410` and `412586`, the same numbers as in the `dlydoc` URL. That’s how the app checks that the archive it just downloaded is the one it actually asked for. As for the chunks between `0x153` and `0x18f`, they’re all a few bytes long, page count (`8`) and a handful of flags.

### The file table

The section at `0x14f` starts with the entry count, and the entries themselves begin at `0x193`. Version 1.5 gives each entry 276 bytes:

```c
struct FileEntry15 {          // 0x114 bytes
    int32_t offset;
    int32_t size;
    int32_t allocated_size;
    uint16_t version_major;
    uint16_t version_minor;
    char    name[260];        // null-terminated
};
```

![A version 1.5 file table entry](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91e4427ddcd0c8ad.png)

![A version 1.5 file table entry](https://noh.am/en/posts/canard/file_entry_15_hu_3f8f7d215224f43b.webp "A version 1.5 file table entry")

A version 1.5 file table entry

Which struct you actually get depends on the archive version. `_expand_filetable` sorts it out:

Click to expand the decompiled functions

```c
bool __fastcall DeliveryCore::DlyArchiveFile::_expand_filetable(int a1, void **a2, int *a3, int a4)
{
  __int64 v7; // x24
  __int64 v8; // x25
  void *v9; // x0
  void *v10; // x22
  char *v11; // x23
  char *v12; // x23
  char *v13; // x0
  int v15; // [xsp+Ch] [xbp-54h] BYREF

  v15 = a1;
  v7 = *a3;
  v8 = v7 + a4;
  v9 = realloc(__ptr: *a2, __size: 8 * v8);
  v10 = v9;
  if ( v9 )
  {
    *a2 = v9;
    if ( (unsigned int)DeliveryCore::Version::IsSup(this: (DeliveryCore::Version *)&v15, a2: 1, a3: 5) )
    {
      if ( a4 >= 1 )
      {
        do
        {
          v11 = (char *)operator new(__sz: 0x58u);
          *(_OWORD *)(v11 + 8) = 0u;
          *(_OWORD *)(v11 + 24) = 0u;
          *(_QWORD *)v11 = ptr__ZN12DeliveryCore11FileEntry15D1Ev;
          *((_DWORD *)v11 + 10) = 0;
          DeliveryCore::Version::Version(this: (DeliveryCore::Version *)(v11 + 44), a2: 0, a3: 0);
          *(_QWORD *)v11 = ptr__ZN12DeliveryCore9FileEntryD1Ev;
          *((_OWORD *)v11 + 3) = 0u;
          *((_OWORD *)v11 + 4) = 0u;
          *((_WORD *)v11 + 40) = 0;
          *((_QWORD *)*a2 + v7++) = v11;
        }
        while ( v7 < v8 );
      }
    }
    else if ( (DeliveryCore::Version::IsSup(this: (DeliveryCore::Version *)&v15, a2: 1, a3: 4) & 1) != 0 )
    {
      if ( a4 >= 1 )
      {
        do
        {
          v12 = (char *)operator new(__sz: 0x30u);
          *(_OWORD *)(v12 + 8) = 0u;
          *(_OWORD *)(v12 + 24) = 0u;
          *(_QWORD *)v12 = ptr__ZN12DeliveryCore11FileEntry15D1Ev;
          *((_DWORD *)v12 + 10) = 0;
          DeliveryCore::Version::Version(this: (DeliveryCore::Version *)(v12 + 44), a2: 0, a3: 0);
          *((_QWORD *)*a2 + v7++) = v12;
        }
        while ( v7 < v8 );
      }
    }
    else if ( a4 >= 1 )
    {
      do
      {
        v13 = (char *)operator new(__sz: 0x28u);
        *(_QWORD *)v13 = ptr__ZN12DeliveryCore13BaseFileEntryD1Ev;
        *(_OWORD *)(v13 + 8) = 0u;
        *(_OWORD *)(v13 + 24) = 0u;
        *((_QWORD *)*a2 + v7++) = v13;
      }
      while ( v7 < v8 );
    }
    *a3 += a4;
  }
  return v10 != 0;
}
```

-   `> 1.5`: `FileEntry`
-   `> 1.4`: `FileEntry15` (the 276-byte layout above)
-   else: `BaseFileEntry`

Here is the whole table of my sample, produced by a throwaway AI-generated parser:

```python
#!/usr/bin/env python3
"""Minimal DLY (version 1.5) header + file table parser."""

import struct
import sys

data = open(sys.argv[1], "rb").read()

magic = data[:4]
major, minor = struct.unpack_from("<HH", data, 4)
count = struct.unpack_from("<I", data, 8)[0]
offsets = struct.unpack_from(f"<{count}I", data, 12)

print(f"magic={magic!r} version={major}.{minor} sections={count}")
for i, off in enumerate(offsets):
    print(f"  section {i:2d} @ 0x{off:08x}")

entries = struct.unpack_from("<i", data, offsets[2])[0]
table = offsets[11]

print(f"\n{entries} files, table @ 0x{table:08x}")

for i in range(entries):
    pos = table + i * 276

    offset, size, _allocated = struct.unpack_from("<iii", data, pos)
    entry_major, entry_minor = struct.unpack_from("<HH", data, pos + 12)
    name = data[pos + 16:pos + 276].split(b"\0")[0].decode("latin1")

    print(f"{i:2d}  0x{offset:08x}  {size:>9}  "
          f"{entry_major}.{entry_minor}  {name}")
```

```bash
% ./parser.py 412586.DLY
magic=b'DLY\x00' version=1.5 sections=13
  section  0 @ 0x00000040
  section  1 @ 0x000000a5
  section  2 @ 0x0000014f
  section  3 @ 0x00000153
  section  4 @ 0x00000157
  section  5 @ 0x0000015b
  section  6 @ 0x0000017b
  section  7 @ 0x0000017f
  section  8 @ 0x00000187
  section  9 @ 0x0000018b
  section 10 @ 0x0000018f
  section 11 @ 0x00000193
  section 12 @ 0x00002fef

43 files, table @ 0x00000193
 0  0x00000000   18282815  0.0  412586.dlydoc
 1  0x0116f93f        256  0.0  password.crypted
 2  0x0116fa3f       2052  0.0  cprikey.dat
 3  0x01170243       1010  0.0  cdocinfos.dat
 4  0x01170635      15343  0.0  page00001.jpg
 5  0x01174224      14000  0.0  page00002.jpg
 6  0x011778d4      14118  0.0  page00003.jpg
 7  0x0117affa      13818  0.0  page00004.jpg
 8  0x0117e5f4      13901  0.0  page00005.jpg
 9  0x01181c41      13602  0.0  page00006.jpg
10  0x01185163      14130  0.0  page00007.jpg
11  0x01188895      14626  0.0  page00008.jpg
12  0x0118c1b7     542756  0.0  textract2.dat
13  0x012109db         20  0.0  index\segments.gen
14  0x012109ef         45  0.0  index\segments_3
15  0x01210a1c     426170  0.0  index\_0.cfs
16  0x0127a02c   62525712  1.4  XMLContentV3.dat
17  0x04e1b13c     105163  0.0  zoning.json
18  0x04e3575d   62522758  0.0  PVN1_2410_412586.zip
19  0x089d5ce3          0  0.0  _dummyfile4.dat
20  0x089d5ce3          0  0.0  _dummyfile5.dat
21  0x089d5ce3          0  0.0  _dummyfile6.dat
22  0x089d5ce3          0  0.0  _dummyfile7.dat
23  0x089d5ce3          0  0.0  _dummyfile8.dat
24  0x089d5ce3          0  0.0  _dummyfile9.dat
25  0x089d5ce3          0  0.0  _dummyfile10.dat
26  0x089d5ce3          0  0.0  _dummyfile11.dat
27  0x089d5ce3          0  0.0  _dummyfile12.dat
28  0x089d5ce3          0  0.0  _dummyfile13.dat
29  0x089d5ce3          0  0.0  _dummyfile14.dat
30  0x089d5ce3          0  0.0  _dummyfile15.dat
31  0x089d5ce3          0  0.0  _dummyfile16.dat
32  0x089d5ce3          0  0.0  _dummyfile17.dat
33  0x089d5ce3          0  0.0  _dummyfile18.dat
34  0x089d5ce3          0  0.0  _dummyfile19.dat
35  0x089d5ce3          0  0.0  _dummyfile20.dat
36  0x089d5ce3          0  0.0  _dummyfile21.dat
37  0x089d5ce3          0  0.0  _dummyfile22.dat
38  0x089d5ce3          0  0.0  _dummyfile23.dat
39  0x089d5ce3          0  0.0  _dummyfile24.dat
40  0x089d5ce3          0  0.0  _dummyfile25.dat
41  0x01278ad6       4011  0.0  pagesinfo.xml
42  0x089d5ce3       1451  0.0  metadata.xml
```

A few things jump out:

-   The core content is stored as `412586.dlydoc` (18 MB): probably the PDF we are looking for.
-   The DRM implementation is visible in the plaintext file entries: `password.crypted` most likely stores the encrypted password, and `cprikey.dat` probably contains the cryptographic key material.
-   Preview and indexing are handled separately. The `pageXXXXX.jpg` entries are 13 to 15 KB each, so those are low-res thumbnails, not the real pages. Alongside with `index\segments_3`, `index\_0.cfs` and `XMLContentV3.dat`, containing the document’s text and structure as XML, likely enabling full-text search.
-   `PVN1_2410_412586.zip`, 62 MB, appears to duplicate much of the same content. A legacy format, or an alternate extraction target?
-   Format stability is maintained through placeholder entries: 22 of the 43 file slots are zero-length `_dummyfileXX.dat` entries. This reserved space lets future versions add or remove files without breaking readers that rely on fixed entry positions.

![Hexdump from the middle of the archive](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab6cec940ce07842.png)

![Hexdump from the middle of the archive](https://noh.am/en/posts/canard/middle-xxd_hu_fedb5f80d8caf24.webp "Hexdump from the middle of the archive")

Hexdump from the middle of the archive

Which brings us to the punchline of this whole section: `password.crypted` and `cprikey.dat` are stored in the archive. The app can decrypt the PDF without ever calling home. And `crypted.dat`, the thing I assumed *was* the DRM, is likely just license bookkeeping.

### The scrambling

Back to `Read`. It takes a flag that says whether to unscramble on the way out, and `-[DlyArchiveReader readDataAt:withSize:]` passes `1` unconditionally. `UnscrambleData` is where the “magic” happens:

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::XorFileScrambler::UnscrambleData(
        DeliveryCore::XorFileScrambler *this,
        const char *a2,
        __int64 a3,
        char *a4)
{
  int v7; // w0
  __int64 v8; // x1
  __int64 v9; // x8
  char *v10; // x0
  __int64 v11; // x9
  __int64 v12; // x22
  char *v13; // x10
  int *v14; // x11
  int v15; // w12
  const char *v16; // x13
  char *v17; // x14
  char v18; // t1
  __int64 v19; // x12
  __int64 v20; // x10
  int v22; // [xsp+4h] [xbp-2Ch] BYREF
  void *v23; // [xsp+8h] [xbp-28h] BYREF

  v23 = 0;
  v22 = 0;
  v7 = (*(__int64 (__fastcall **)(DeliveryCore::XorFileScrambler *, _QWORD, __int64, void **, int *))(*(_QWORD *)this + 32LL))(
         a1: this,
         a2: 0,
         a3,
         a4: &v23,
         a5: &v22);
  v8 = 0;
  if ( v7 != 0 )
  {
    v9 = (unsigned int)v22;
    v10 = (char *)v23;
    if ( v22 >= 1 )
    {
      v11 = 0;
      LODWORD(v12) = 0;
      do
      {
        v13 = &v10[8 * v11];
        v14 = (int *)(v13 + 4);
        v15 = *((_DWORD *)v13 + 1);
        if ( v15 == 0 )
          goto LABEL_11;
        v16 = &a2[*(int *)v13];
        v17 = a4;
        do
        {
          v18 = *v16++;
          *v17++ = v18;
          --v15;
        }
        while ( v15 != 0 );
        v15 = *v14;
        if ( *v14 >= 1 )
        {
          v19 = 0;
          do
          {
            a4[v19] ^= *(_BYTE *)(*((_QWORD *)this + 7) + ((int)v19 + *(_DWORD *)v13) % *((_DWORD *)this + 16));
            ++v19;
          }
          while ( v19 < *v14 );
          v20 = *v14;
          v15 = *v14;
        }
        else
        {
LABEL_11:
          v20 = v15;
        }
        a4 += v20;
        v12 = (unsigned int)(v15 + v12);
        ++v11;
      }
      while ( v11 != v9 );
      goto LABEL_15;
    }
    v12 = 0;
    v8 = 0;
    if ( v23 != 0 )
    {
LABEL_15:
      free(a1: v10);
      return v12;
    }
  }
  return v8;
}
```

```c
// DeliveryCore::XorFileScrambler::UnscrambleData
for (each block) {
    BinFile::Seek(file, block.offset + base, 0);
    BinFile::Read(file, buffer, 1, block.size);

    for (i = 0; i < block.size; i++)
        buffer[i] ^= keystream[(i + block.logical_offset) % 1024];

    memcpy(out, buffer, block.size);
}
```

A XOR pass with a 1024-byte keystream. That’s it. This is obfuscation, not cryptography, the keystream comes from a [Park–Miller LCG](https://en.wikipedia.org/wiki/Lehmer_random_number_generator):

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::Scrambler::rand31_next(DeliveryCore::Scrambler *this)
{
  __int64 v1; // x8

  LODWORD(v1) = ((1101463552 * HIWORD(*((_DWORD *)this + 3))) & 0x7FFF0000)
              + 16807 * (unsigned __int16)*((_DWORD *)this + 3)
              + ((unsigned int)(16807 * HIWORD(*((_DWORD *)this + 3))) >> 15);
  if ( (int)v1 >= 0 )
    v1 = (unsigned int)v1;
  else
    v1 = (unsigned int)(v1 - 0x7FFFFFFF);
  *((_DWORD *)this + 3) = v1;
  return v1;
}
```

```c
// DeliveryCore::Scrambler::rand31_next
state = (16807 * state) % 0x7FFFFFFF;
return state;
```

Two things still made this more annoying than it looks. First, the same LCG is also used to shuffle the 4 KiB blocks around before writing them, [Fisher–Yates](https://en.wikipedia.org/wiki/Fisher%E2%80%93Yates_shuffle) style. `Scrambler::init` leaves the generator in an advanced state, and *that* state is what seeds the XOR keystream. So the obvious move, XORing the whole file from offset 0 with a keystream you generate yourself, produces garbage, because every block is sitting at a different point in the stream. You have to replay the shuffle first.

Second, the seed. It’s `logistic_pub_id * logistic_doc_id` (`2410 * 412586` for this issue), but from archive version 1.5 on, if the archive carries a `SCRKEY.DAT` entry, that value gets replaced by a 32-bit number derived from `MD5(SCRKEY.DAT)`.

This also finally explains `binwalk` ’s behavior, carving assumes that whatever follows a magic number is contiguous and in the right order and that’s exactly the assumption the block shuffle destroys..

![Hexdump of the end of the archive](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a6f7bff56f47592.png)

![Hexdump of the end of the archive](https://noh.am/en/posts/canard/end-xxd_hu_4b3bfa2bf5c6c5c2.webp "Hexdump of the end of the archive")

Hexdump of the end of the archive

At this point I had everything needed to write a full extractor. But there was a second layer underneath, and I hadn’t even looked at it yet.

### The password chain

Entry `0` is the PDF. And of course the PDF is encrypted too, because one layer was apparently not enough. The password isn’t derived from the serial or anything outside the file: it’s inside the archive, RSA-wrapped. `DeliveryCore::DlyArchiveFile::GetPdfPassword` walks the whole chain:

Click to expand the decompiled functions

```c
__int64 __fastcall DeliveryCore::DlyArchiveFile::GetPdfPassword(__int64 a1, __int64 a2)
{
  __int64 v4; // x9
  int v5; // w8
  _BYTE *v6; // x8
  int BooleanDrmInfo; // w0
  int v8; // w20
  __int64 v9; // x21
  int IntegerDocInfo; // w20
  int v11; // w22
  int v12; // w24
  void **v13; // x23
  const char *MachineIdentifier; // x0
  void **v15; // x8
  void **v16; // x9
  CryptoPP::HexDecoder *v17; // x20
  __int64 v18; // x1
  __int64 v19; // x2
  __int64 v20; // x3
  bool v21; // w4
  const int *DefaultDecodingLookupArray; // x0
  CryptoPP::PK_Decryptor *SecuredDecryptor; // x20
  std::string::size_type size; // x9
  char v25; // w8
  int v26; // w0
  int v27; // w22
  int FileSize; // w22
  CryptoPP::HexDecoder *v29; // x23
  __int64 v30; // x1
  __int64 v31; // x2
  __int64 v32; // x3
  bool v33; // w4
  const int *v34; // x0
  int v35; // w22
  unsigned int v36; // w23
  char *v37; // x0
  char *v38; // x22
  CryptoPP::Algorithm *v39; // x24
  CryptoPP::PK_DecryptorFilter *v40; // x25
  CryptoPP::HexDecoder *v41; // x24
  __int64 v42; // x2
  __int64 v43; // x3
  bool v44; // w4
  __int128 v46; // [xsp+28h] [xbp-47D8h] BYREF
  __int64 v47; // [xsp+38h] [xbp-47C8h]
  _QWORD v48[2]; // [xsp+40h] [xbp-47C0h] BYREF
  __int64 v49; // [xsp+50h] [xbp-47B0h]
  void *v50[2]; // [xsp+88h] [xbp-4778h] BYREF
  char v51; // [xsp+9Fh] [xbp-4761h]
  void *v52[2]; // [xsp+A0h] [xbp-4760h] BYREF
  char v53; // [xsp+B7h] [xbp-4749h]
  _QWORD v54[3]; // [xsp+B8h] [xbp-4748h] BYREF
  _QWORD v55[45]; // [xsp+D0h] [xbp-4730h] BYREF
  _QWORD v56[2]; // [xsp+238h] [xbp-45C8h] BYREF
  __int64 v57; // [xsp+248h] [xbp-45B8h]
  _QWORD v58[4]; // [xsp+280h] [xbp-4580h] BYREF
  void *v59; // [xsp+2A0h] [xbp-4560h]
  void *v60; // [xsp+2B0h] [xbp-4550h]
  void *v61[2]; // [xsp+2C0h] [xbp-4540h] BYREF
  char v62; // [xsp+2D7h] [xbp-4529h]
  void *v63[2]; // [xsp+2D8h] [xbp-4528h] BYREF
  char v64; // [xsp+2EFh] [xbp-4511h]
  std::string __str; // [xsp+2F0h] [xbp-4510h] BYREF
  unsigned __int8 *v66; // [xsp+308h] [xbp-44F8h] BYREF
  void *v67[2]; // [xsp+310h] [xbp-44F0h] BYREF
  char v68; // [xsp+327h] [xbp-44D9h]
  void *v69[2]; // [xsp+328h] [xbp-44D8h] BYREF
  char v70; // [xsp+33Fh] [xbp-44C1h]
  void *v71[2]; // [xsp+340h] [xbp-44C0h] BYREF
  char v72; // [xsp+357h] [xbp-44A9h]
  void *v73[2]; // [xsp+358h] [xbp-44A8h] BYREF
  char v74; // [xsp+36Fh] [xbp-4491h]
  void *v75[2]; // [xsp+370h] [xbp-4490h] BYREF
  char v76; // [xsp+387h] [xbp-4479h]
  void *v77[2]; // [xsp+388h] [xbp-4478h] BYREF
  char v78; // [xsp+39Fh] [xbp-4461h]
  void *__p[2]; // [xsp+3A0h] [xbp-4460h] BYREF
  char v80; // [xsp+3B7h] [xbp-4449h]
  std::string __s[682]; // [xsp+3B8h] [xbp-4448h] BYREF
  char v82[1024]; // [xsp+43B8h] [xbp-448h] BYREF

  v4 = *(unsigned __int8 *)(a2 + 23);
  v5 = (char)v4;
  if ( (v4 & 0x80u) != 0LL )
    v4 = *(_QWORD *)(a2 + 8);
  if ( v4 != 0 )
  {
    if ( v5 < 0 )
    {
      *(_QWORD *)(a2 + 8) = 0;
      v6 = *(_BYTE **)a2;
    }
    else
    {
      *(_BYTE *)(a2 + 23) = 0;
      v6 = (_BYTE *)a2;
    }
    *v6 = 0;
  }
  std::string::basic_string[abi:ne180100]<0>(a1: (int)__p, __s: "uncrypted");
  BooleanDrmInfo = DeliveryCore::DlyArchiveFile::GetBooleanDrmInfo(a1, a2: (__int64)__p, a3: 0);
  v8 = BooleanDrmInfo;
  if ( v80 < 0 )
  {
    operator delete(__p: __p[0]);
    if ( v8 != 0 )
      goto LABEL_10;
  }
  else if ( BooleanDrmInfo != 0 )
  {
LABEL_10:
    v9 = 0;
    *(_DWORD *)(a1 + 248) = 0;
    return v9;
  }
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v75, __s: "serial");
  DeliveryCore::DlyArchiveFile::GetStringDocInfo(a1: v77, a2: a1, a3: v75);
  if ( v76 < 0 )
    operator delete(__p: v75[0]);
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v71, __s: "service");
  DeliveryCore::DlyArchiveFile::GetStringDocInfo(a1: v73, a2: a1, a3: v71);
  if ( v72 < 0 )
    operator delete(__p: v71[0]);
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v69, __s: "pubid");
  IntegerDocInfo = DeliveryCore::DlyArchiveFile::GetIntegerDocInfo(a1, a2: v69, a3: 0);
  if ( v70 < 0 )
    operator delete(__p: v69[0]);
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v67, __s: "docid");
  v11 = DeliveryCore::DlyArchiveFile::GetIntegerDocInfo(a1, a2: v67, a3: 0);
  if ( v68 < 0 )
    operator delete(__p: v67[0]);
  v12 = v78;
  v13 = (void **)v77[0];
  MachineIdentifier = (const char *)GetMachineIdentifier(a1: *(__int16 *)(a1 + 4), a2: *(__int16 *)(a1 + 6));
  v15 = v77;
  if ( v12 < 0 )
    v15 = v13;
  v16 = v73;
  if ( v74 < 0 )
    v16 = (void **)v73[0];
  snprintf(
    __str: v82,
    __size: 0x400u,
    __format: "%s%s%s%d%d",
    (const char *)v15,
    MachineIdentifier,
    (const char *)v16,
    IntegerDocInfo,
    v11);
  v66 = 0;
  if ( *(_BYTE *)(a1 + 216) != 0 )
  {
    v17 = (CryptoPP::HexDecoder *)operator new(__sz: 0x50u);
    DefaultDecodingLookupArray = (const int *)CryptoPP::HexDecoder::GetDefaultDecodingLookupArray(
                                                this: v17,
                                                a2: v18,
                                                a3: v19,
                                                a4: v20,
                                                a5: v21);
    CryptoPP::BaseN_Decoder::BaseN_Decoder(this: v17, a2: DefaultDecodingLookupArray, a3: 4, a4: 0);
    *(_QWORD *)v17 = ptr__ZN8CryptoPP10HexDecoderD1Ev;
    *((_QWORD *)v17 + 1) = &ptr__ZThn8_NK8CryptoPP22BufferedTransformation21GetMaxWaitObjectCountEv;
    CryptoPP::StringSource::StringSource(a1: __s, a2: a1 + 192, a3: 1, a4: v17);
    SecuredDecryptor = (CryptoPP::PK_Decryptor *)operator new(__sz: 0x180u);
    CryptoPP::PK_FinalTemplate<CryptoPP::TF_DecryptorImpl<CryptoPP::TF_CryptoSchemeOptions<CryptoPP::TF_ES<CryptoPP::OAEP<CryptoPP::SHA,CryptoPP::P1363_MGF1>,CryptoPP::RSA,int>,CryptoPP::RSA,CryptoPP::OAEP<CryptoPP::SHA,CryptoPP::P1363_MGF1>>>>::PK_FinalTemplate(
      a1: SecuredDecryptor,
      a2: __s);
    __s[0].__r_.__value_.__r.__words[0] = (std::string::size_type)ptr__ZN8CryptoPP6FilterD1Ev;
    __s[0].__r_.__value_.__l.__size_ = (std::string::size_type)&off_112E90;
    if ( __s[0].__r_.__value_.__r.__words[2] != 0 )
      (*(void (__fastcall **)(std::string::size_type))(*(_QWORD *)__s[0].__r_.__value_.__r.__words[2] + 8LL))(a1: __s[0].__r_.__value_.__r.__words[2]);
  }
  else
  {
    memset(__s, 0, 24);
    SecuredDecryptor = (CryptoPP::PK_Decryptor *)CreateSecuredDecryptor(a1: 1024, a2: v82, a3: 5, a4: 0, a5: 0, a6: __s);
    if ( SHIBYTE(__s[0].__r_.__value_.__r.__words[2]) < 0 )
      std::string::__init_copy_ctor_external(
        this: &__str,
        __s: __s[0].__r_.__value_.__l.__data_,
        __sz: __s[0].__r_.__value_.__l.__size_);
    else
      __str = __s[0];
    size = HIBYTE(__str.__r_.__value_.__r.__words[2]);
    v25 = HIBYTE(__str.__r_.__value_.__r.__words[2]);
    if ( (__str.__r_.__value_.__r.__words[2] & 0x8000000000000000LL) != 0LL )
      size = __str.__r_.__value_.__l.__size_;
    if ( size != 0 )
    {
      std::string::operator=(this: (std::string *)(a1 + 192), &__str);
      LOBYTE(size) = 1;
      v25 = HIBYTE(__str.__r_.__value_.__r.__words[2]);
    }
    *(_BYTE *)(a1 + 216) = size;
    if ( v25 < 0 )
      operator delete(__p: __str.__r_.__value_.__l.__data_);
    if ( SHIBYTE(__s[0].__r_.__value_.__r.__words[2]) < 0 )
    {
      operator delete(__p: __s[0].__r_.__value_.__l.__data_);
      if ( SecuredDecryptor == 0 )
        goto LABEL_64;
    }
    else if ( SecuredDecryptor == 0 )
    {
      goto LABEL_64;
    }
  }
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v63, __s: "cprikey.dat");
  v26 = DeliveryCore::DlyArchiveFile::ExtractInMemory(
          (DeliveryCore::DlyArchiveFile *)a1,
          a2: (__int64)v63,
          a3: &v66,
          a4: 0,
          a5: 0);
  v27 = v26;
  if ( v64 < 0 )
  {
    operator delete(__p: v63[0]);
    if ( v27 != 0 )
      goto LABEL_64;
  }
  else if ( v26 != 0 )
  {
    goto LABEL_64;
  }
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v61, __s: "cprikey.dat");
  FileSize = DeliveryCore::DlyArchiveFile::GetFileSize(a1, a2: v61);
  if ( v62 < 0 )
    operator delete(__p: v61[0]);
  if ( (ReadEncryptedString(a1: SecuredDecryptor, a2: v66, a3: FileSize, a4: (char *)__s, a5: 0x4000) & 1) == 0 )
  {
    v9 = 4294967293LL;
    goto LABEL_65;
  }
  CryptoPP::RandomPool::RandomPool(this: (CryptoPP::RandomPool *)v58, a2: 0x180u);
  v29 = (CryptoPP::HexDecoder *)operator new(__sz: 0x50u);
  v34 = (const int *)CryptoPP::HexDecoder::GetDefaultDecodingLookupArray(this: v29, a2: v30, a3: v31, a4: v32, a5: v33);
  CryptoPP::BaseN_Decoder::BaseN_Decoder(this: v29, a2: v34, a3: 4, a4: 0);
  *(_QWORD *)v29 = ptr__ZN8CryptoPP10HexDecoderD1Ev;
  *((_QWORD *)v29 + 1) = &ptr__ZThn8_NK8CryptoPP22BufferedTransformation21GetMaxWaitObjectCountEv;
  CryptoPP::StringSource::StringSource(this: (CryptoPP::StringSource *)v56, a2: (const char *)__s, a3: 1, a4: v29);
  CryptoPP::PK_FinalTemplate<CryptoPP::TF_DecryptorImpl<CryptoPP::TF_CryptoSchemeOptions<CryptoPP::TF_ES<CryptoPP::OAEP<CryptoPP::SHA,CryptoPP::P1363_MGF1>,CryptoPP::RSA,int>,CryptoPP::RSA,CryptoPP::OAEP<CryptoPP::SHA,CryptoPP::P1363_MGF1>>>>::PK_FinalTemplate(
    a1: v54,
    a2: v56);
  std::string::basic_string[abi:ne180100]<0>(a1: (int)v52, __s: "password.crypted");
  v35 = DeliveryCore::DlyArchiveFile::ExtractInMemory(
          (DeliveryCore::DlyArchiveFile *)a1,
          a2: (__int64)v52,
          a3: &v66,
          a4: 0,
          a5: 0);
  if ( v53 < 0 )
    operator delete(__p: v52[0]);
  if ( v35 == 0 )
  {
    std::string::basic_string[abi:ne180100]<0>(a1: (int)v50, __s: "password.crypted");
    v36 = DeliveryCore::DlyArchiveFile::GetFileSize(a1, a2: v50);
    if ( v51 < 0 )
      operator delete(__p: v50[0]);
    v37 = (char *)calloc(__count: (int)(v36 + 1), __size: 1u);
    if ( v37 != 0 )
    {
      v38 = v37;
      v39 = (CryptoPP::Algorithm *)operator new(__sz: 0x28u);
      CryptoPP::Algorithm::Algorithm(this: v39, a2: 0);
      *(_QWORD *)v39 = ptr__ZN8CryptoPP9ArraySinkD1Ev;
      *((_QWORD *)v39 + 1) = &off_1144F8;
      *((_QWORD *)v39 + 2) = v38;
      *((_DWORD *)v39 + 6) = v36;
      *((_QWORD *)v39 + 4) = 0;
      v40 = (CryptoPP::PK_DecryptorFilter *)operator new(__sz: 0x60u);
      CryptoPP::PK_DecryptorFilter::PK_DecryptorFilter(
        this: v40,
        a2: (CryptoPP::RandomNumberGenerator *)v58,
        a3: (const CryptoPP::PK_Decryptor *)v54,
        a4: v39);
      v41 = (CryptoPP::HexDecoder *)operator new(__sz: 0x50u);
      CryptoPP::HexDecoder::HexDecoder(this: v41, a2: v40, a3: v42, a4: v43, a5: v44);
      CryptoPP::StringSource::StringSource(this: (CryptoPP::StringSource *)v48, a2: v66, a3: v36, a4: 1, a5: v41);
      v48[0] = ptr__ZN8CryptoPP6FilterD1Ev;
      v48[1] = &off_112E90;
      if ( v49 != 0 )
        (*(void (__fastcall **)(__int64))(*(_QWORD *)v49 + 8LL))(a1: v49);
      std::string::basic_string[abi:ne180100]<0>(a1: (int)&v46, __s: v38);
      if ( *(char *)(a2 + 23) < 0 )
        operator delete(__p: *(void **)a2);
      *(_OWORD *)a2 = v46;
      *(_QWORD *)(a2 + 16) = v47;
      free(a1: v38);
    }
  }
  v54[0] = ptr__ZN8CryptoPP13TF_ObjectImplINS_16TF_DecryptorBaseENS_22TF_CryptoSchemeOptionsINS_5TF_ESINS_4OAEPINS_3SHAENS_10P1363_MGF1EEENS_3RSAEiEES8_S7_EENS_16PrivateKeyCopierIS8_EEED1Ev;
  v54[1] = ptr__ZThn8_NK8CryptoPP17TF_ObjectImplBaseINS_8TwoBasesINS_16TF_DecryptorBaseENS_16PrivateKeyCopierINS_3RSAEEEEENS_22TF_CryptoSchemeOptionsINS_5TF_ESINS_4OAEPINS_3SHAENS_10P1363_MGF1EEES4_iEES4_SC_EENS_21InvertibleRSAFunctionEE25GetTrapdoorFunctionBoundsEv;
  v55[44] = ptr__ZTv0_n24_N8CryptoPP13TF_ObjectImplINS_16TF_DecryptorBaseENS_22TF_CryptoSchemeOptionsINS_5TF_ESINS_4OAEPINS_3SHAENS_10P1363_MGF1EEENS_3RSAEiEES8_S7_EENS_16PrivateKeyCopierIS8_EEED1Ev;
  v54[2] = ptr__ZThn16_NK8CryptoPP13TF_ObjectImplINS_16TF_DecryptorBaseENS_22TF_CryptoSchemeOptionsINS_5TF_ESINS_4OAEPINS_3SHAENS_10P1363_MGF1EEENS_3RSAEiEES8_S7_EENS_16PrivateKeyCopierIS8_EEE11CopyKeyIntoERNS_11RSAFunctionE;
  CryptoPP::InvertibleRSAFunction::~InvertibleRSAFunction(this: (CryptoPP::InvertibleRSAFunction *)v55);
  v56[0] = ptr__ZN8CryptoPP6FilterD1Ev;
  v56[1] = &off_112E90;
  if ( v57 != 0 )
    (*(void (__fastcall **)(__int64))(*(_QWORD *)v57 + 8LL))(a1: v57);
  v58[0] = ptr__ZN8CryptoPP10RandomPoolD1Ev;
  v58[1] = ptr__ZThn8_N8CryptoPP10RandomPoolD1Ev;
  v58[2] = &off_130BC0;
  if ( v60 != 0 )
    operator delete[](__p: v60);
  if ( v59 != 0 )
    operator delete[](__p: v59);
LABEL_64:
  v9 = 0;
LABEL_65:
  if ( v66 != 0 )
  {
    free(a1: v66);
    v66 = 0;
  }
  if ( SecuredDecryptor != 0 )
    (*(void (__fastcall **)(CryptoPP::PK_Decryptor *))(*(_QWORD *)SecuredDecryptor + 8LL))(a1: SecuredDecryptor);
  *(_DWORD *)(a1 + 248) = v9;
  if ( v74 < 0 )
    operator delete(__p: v73[0]);
  if ( v78 < 0 )
    operator delete(__p: v77[0]);
  return v9;
}
```

```c
// build a machine-bound seed
snprintf(seed, sizeof(seed), "%s%s%s%d%d",
         serial, GetMachineIdentifier(), service, pubid, docid);

// a CryptoPP RSA-1024 decryptor, generated deterministically from that seed
PK_Decryptor *secured = CreateSecuredDecryptor(1024, seed, 5, ...);

// cprikey.dat is a file in the archive: a hex-encoded RSA private key,
// itself encrypted with `secured`
ExtractInMemory("cprikey.dat", &blob, ...);
ReadEncryptedString(secured, blob, blobSize, hexKey, ...);

// that private key decrypts password.crypted
ExtractInMemory("password.crypted", &blob, ...);
PK_DecryptorFilter(rsa, ...) << HexDecoder() << blob >> password;

return password;   // 32 hex chars
```

Here is the full implementation: a seed is built from the serial, a machine identifier, the service name and the two issue ids. That seed deterministically generates a `CryptoPP` RSA-1024 decryptor. The decryptor unwraps `cprikey.dat` (a hex-encoded RSA private key). That private key decrypts `password.crypted` and what comes out is a 32-character hex string, the PDF password.

That’s a device-bound DRM, done properly. If you copy the `.DLY` to another device it’s dead weight because `GetMachineIdentifier()` won’t match. The PDF key only ever exists encrypted, and the key that unwraps it never leaves the device.

Faking a machine identifier, redoing the `CryptoPP` key derivation and the block scrambler - for a format that changes minor version every few months - was going to be days of work. There had to be something simpler. And there is: **the app has to decrypt the PDF to display it**. The plaintext has to exist somewhere in memory, at the boundary between the document engine and the PDF renderer.

## Intercepting the decryption

This is where the recon from earlier pays off, because the two layers meet at a very well-defined place:

```text
PSPDFKit / PDFium
      ↓  -[PDFCDataProviderAdapter read:offset:]
PDFReader
      ↓  -[DlyArchiveReader readDataAt:withSize:]
DlyCore
      ↓  DeliveryCore::DlyArchiveFile::Read(file, buf, offset, size, 1)
```

The Objective-C class `DlyArchiveReader` provides a façade for the C++ class `DlyArchiveFile`, and its methods are short functions that wrap the C++ calls.

```obj-c
// -[DlyArchiveReader readDataAt:withSize:]
- (NSData *)readDataAt:(int)offset withSize:(int)size {
    void *buf = operator new[](size + 16);

    if ((int)DeliveryCore::DlyArchiveFile::Read(archive, buf, offset, size, 1) < 1)
        return nil;

    return [NSData dataWithBytes:buf length:size];
}

// -[DlyArchiveReader password]
- (NSString *)password {
    std::string pwd;
    if (DeliveryCore::DlyArchiveFile::GetPdfPassword(archive, &pwd) != 0)
        return nil;
    return [NSString stringWithCString:pwd.c_str()
                              encoding:[NSString defaultCStringEncoding]];
}
```

So hooking two methods is enough:

-   `password`: the app runs the entire RSA chain for me and hands over the result
-   `readDataAt:withSize:` is the useful one: it returns bytes *after* unscrambling, i.e. after the archive layer is done with them. And because `getDocumentSize` returns the entry size, and PDFium’s very first read is `offset=0, size=documentSize`, that first call hands me the entire PDF as one big `NSData`

Worth restating, because the two layers genuinely do two different jobs: `DlyCore` unscrambles the container, and the PDF library applies the password on top of it. In between sits a perfectly standard encrypted PDF and the password that opens it. Neither layer got reimplemented, because neither layer needed to be.

Here’s the PoC I implemented in [Theos](https://theos.dev/):

```obj-c
#import <substrate.h>
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string>

%hook DlyArchiveReader

-(BOOL)setUpArchiveError:(id *)error {
    NSLog(@"[CanardDumper] DlyArchiveReader setUpArchiveError: error=%p", error);
    return %orig;
}

-(NSString *)password {
    NSString *pwd = %orig;
    NSLog(@"[CanardDumper] DlyArchiveReader password: %@", pwd);
    return pwd;
}

-(int)getDocumentSize {
    int size = %orig;
    NSLog(@"[CanardDumper] DlyArchiveReader getDocumentSize: %d", size);
    return size;
}

-(NSData *)readDataAt:(int)offset withSize:(int)size {
    NSLog(@"[CanardDumper] DlyArchiveReader readDataAt: offset=%d withSize=%d", offset, size);
    NSArray<NSString *> *callStack = [NSThread callStackSymbols];
    NSLog(@"[CanardDumper] Backtrace:\n%@", [callStack componentsJoinedByString:@"\n"]);
    NSData *data = %orig;
    if (data.length > 0) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *docsPath = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        NSString *dumpDir = [docsPath stringByAppendingPathComponent:@"CanardDumps"];
        if (![fm fileExistsAtPath:dumpDir]) {
            [fm createDirectoryAtPath:dumpDir withIntermediateDirectories:YES attributes:nil error:nil];
        }

        NSString *filePath = [dumpDir stringByAppendingPathComponent:@"file.hex"];
        [data writeToFile:filePath atomically:YES];
        NSLog(@"[CanardDumper] Saved readDataAt data to %@ (%lu bytes)", filePath, (unsigned long)data.length);
    }
    return data;
}

%end

%hook DlyCoreArchive

-(instancetype)initWithArchivePath:(NSString *)path error:(NSError **)error {
    NSLog(@"[CanardDumper] DlyCoreArchive initWithArchivePath: %@ error=%p", path, error);
    return %orig;
}

+(instancetype)newWithArchivePath:(NSString *)path error:(NSError **)error {
    NSLog(@"[CanardDumper] DlyCoreArchive newWithArchivePath: %@ error=%p", path, error);
    return %orig;
}

-(BOOL)openArchiveWithType:(NSUInteger)type error:(id *)error {
    NSLog(@"[CanardDumper] DlyCoreArchive openArchiveWithType: %lu error=%p", (unsigned long)type, error);
    return %orig;
}

%end
```

Open an issue, and we get the following output in the device logs when the PDF is opened:

```log
default	22:47:54.123784+0200	LeCanardEnchaine	[CanardDumper] DlyCoreArchive newWithArchivePath: /var/mobile/Containers/Data/Application/9D49C358-3C75-4237-B28D-62459E7AA653/Documents/246517.dly error=0x16b4712f0
default	22:47:54.123961+0200	LeCanardEnchaine	[CanardDumper] DlyCoreArchive initWithArchivePath: /var/mobile/Containers/Data/Application/9D49C358-3C75-4237-B28D-62459E7AA653/Documents/246517.dly error=0x16b4712f0
default	22:47:54.124017+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader setUpArchiveError: error=0x16b4712f0
default	22:47:54.135400+0200	LeCanardEnchaine	[CanardDumper] DlyCoreArchive openArchiveWithType: 2 error=0x16b4712f0
default	22:47:54.318547+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader password: 16a344378b4ac77bc3576d622a4898c0
default	22:47:54.449913+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader getDocumentSize: 11240193
default	22:47:54.456865+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader getDocumentSize: 11240193
default	22:47:54.456923+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader readDataAt: offset=0 withSize=11240193
default	22:47:54.493720+0200	LeCanardEnchaine	[CanardDumper] Backtrace:
0   CanardDumper.dylib                  0x0000000108cb02d0 _ZL62_logos_method$_ungrouped$DlyArchiveReader$readDataAt$withSize$P16DlyArchiveReaderP13objc_selectorii + 84
1   PDFReader                           0x00000001055280dc block_destroy_helper + 26232
2   PDFReader                           0x0000000105528164 block_destroy_helper + 26368
3   PSPDFKit                            0x00000001057f4454 -[PDFCDataProviderAdapter read:offset:] + 24
4   PSPDFKit                            0x000000010586d46c _ZN16djinni_generated12DataProvider9ObjcProxy4readExx + 64
5   PSPDFKit                            0x0000000105dda8dc _ZN4PDFC23DataProviderReadAdapter17ReadBlockAtOffsetEN6pdfium4spanIhLm18446744073709551615EPhEEx + 380
6   PSPDFKit                            0x00000001060afb3c _ZN18CPDF_ReadValidator17ReadBlockAtOffsetEN6pdfium4spanIhLm18446744073709551615EPhEEx + 176
7   PSPDFKit                            0x00000001061197ec _ZN11CPDF_Parser10StartParseEN5fxcrt9RetainPtrI22IFX_SeekableReadStreamEERK...
default	22:47:54.717394+0200	LeCanardEnchaine	[CanardDumper] Saved readDataAt data to /var/mobile/Containers/Data/Application/9D49C358-3C75-4237-B28D-62459E7AA653/Documents/CanardDumps/file.hex (11240193 bytes)
default	22:47:54.762725+0200	LeCanardEnchaine	[CanardDumper] DlyArchiveReader getDocumentSize: 11240193
..... (more readDataAt: and getDocumentSize: calls)
```

Downloading and exporting a PDF

The backtrace confirms the whole chain: PDFium’s `CPDF_Parser::StartParse` pulls the first block through `PDFCDataProviderAdapter`, which lands in `readDataAt:withSize:` with `offset=0` and the full document size. Exactly the frame I was looking for.

A quick sanity check with [`qpdf`](https://qpdf.readthedocs.io/):

```bash
% qpdf --show-encryption ./file.pdf
Incorrect password supplied
R = 4
P = -3880
User password =
extract for accessibility: not allowed
extract for any purpose: allowed
print low resolution: not allowed
print high resolution: not allowed
modify document assembly: not allowed
modify forms: not allowed
modify annotations: not allowed
modify other: allowed
modify anything: not allowed
stream encryption method: RC4
string encryption method: RC4
file encryption method: RC4
```

We can see `R = 4` in the output, indicating RC4-128, a non-empty user password. That’s the PDF 1.4-era standard security handler, and the 32-character string from the log is the password it wants:

```bash
% qpdf --password='16a344378b4ac77bc3576d622a4898c0' --decrypt file.pdf unprotected.pdf
```

And that’s it. A perfectly readable PDF, at the resolution the app actually renders, with none of the screenshot blur.

## The final tweak

The PoC works, but it’s dumb: everything lands in a single `file.hex`, and the password only exists in the logs, so I’m copy-pasting it by hand.. The final version is [CanardDumper](https://github.com/NohamR/Tweaks/tree/main/CanardDumper), and it fixes the workflow:

-   keeps a per-archive context (path, file name, catalog entry);
-   dumps the PDF next to a JSON sidecar containing the password and the issue metadata;
-   dedupes by `filename:size`, because `readDataAt:` is called several times per document;
-   includes the `NSURLSessionConfiguration` hook so it also works in the Simulator.

For the metadata I didn’t parse anything out of the archive. The app keeps its own catalog in `NSUserDefaults`, under `com.immanens.datamanager.CatalogManager.default`, key `local`, and each entry looks like this:

```text
"class" => "DLYDocument"
"fileName" => "246117.dly"
"metadata" => {
    "issue_title" => "5518"
    "number" => 5518
    "display_date" => "2026-08-12"
    "logistic_pub_id" => 2410
    "logistic_doc_id" => 412586
    "pages" => 8
    "expected_size" => 144544381
    ...
}
```

So the tweak just looks up the file name it was opened with and copies the whole entry.

## Decrypting and renaming

The tweak leaves me with pairs of files in `Documents/CanardDumps/`:

```text
246117_16a344378b4ac77bc3576d622a4898c0.pdf
246117_16a344378b4ac77bc3576d622a4898c0.json
```

Downloading and exporting a PDF and its metadata

Two things wrong with those files. The PDF is still encrypted and the name is an internal document id no human can read. The JSON sidecar carries everything needed to fix both:

```json
{
  "archive_path": "/var/mobile/.../Documents/246117.dly",
  "file_name": "246117.dly",
  "password": "16a344378b4ac77bc3576d622a4898c0",
  "saved_at": "2026-08-20 14:06:12 +0000",
  "domain": "com.immanens.datamanager.CatalogManager.default",
  "catalog_entry": {
    "class": "DLYDocument",
    "fileName": "246117.dly",
    "metadata": {
      "display_date": "2026-08-12",
      "issue_title": "5518",
      "number": 5518,
      "pages": 8
    }
  }
}
```

The last step is a small script: read every JSON, run `qpdf --decrypt`, rename the result from the catalog metadata:

```bash
% ./decrypt_canard.py

Processing: 246117_16a344378b4ac77bc3576d622a4898c0.json
  [OK] Le Canard enchaîné - 2026-08-12 - 5518.pdf
```

`qpdf` strips the RC4 layer, and what comes out is a normal, unencrypted PDF with a name an actual person can read.

## Conclusion

Looking back, the funny thing is that there was never really any encryption to crack in the first place. I didn’t break any cryptography. The archive is essentially just a header, a file table and a block shuffle. The PDF itself is encrypted with RC4-128, but the key needed to decrypt it is already stored in the same archive, wrapped in RSA and tied to a device identifier.

But none of that really matters once the document reaches the renderer. If the application can display the PDF, then at some point in the process, it has to reconstruct the original data in a format that PDFium can understand. All I really had to do was find where that happened and dump the resulting bytes.

In the end, the DRM didn’t really prevent access to the document. It just made accessing it outside the application more complicated. The hardest part wasn’t breaking the encryption, but figuring out where the application had already done the work for me:p
