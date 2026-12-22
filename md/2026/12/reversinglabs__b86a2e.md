---
title: reversinglabs
source: https://www.reversinglabs.com/blog/spectra-analyze-in-action-decomposing-bubbleloader
source_host: www.reversinglabs.com
clip_date: 2026-12-22T10:56:04+08:00
trace_id: 06a1ea10-1da4-4374-baaf-f66676e366ff
content_hash: 65dc78d090a5b28af180ba348629e62da55df805be839d7f1c38b5130acd3bf7
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 43e75244-d011-8185-ba4e-c068201ae226
ioc:
  cves: []
  cwes: []
  hashes:
    - ad70a492aef847553f771d6fb717541d11e242a83de63f3c0100de76a5ecdff5
  domains: []
  tools: []
  techniques: []
---

Robert Simmons

![Spectra Analyze in Action: Decomposing BubbleLoader](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a6cf0267af483041.jpg)

BubbleLoader is a loader/packer designed to hijack benign software. It does this by adding a malicious patch at the host PE’s entry point address and then inserting a set of PNG resources that work together to contain the next stages and payload. A BubbleLoader trojanized host can be identified by examining the results of Spectra Core’s decomposition of the PE into component parts. For a complete analysis of the most recent BubbleLoader activity cluster, you can review the blog post, [here](https://www.reversinglabs.com/blog/threat-researchers-notebook-bubbleloader).

## PNG with an Overlay

To identify the location of the XOR key and second stage PNGs is to find a PNG resource with an overlay. The best way to find this fast is to look in the Spectra Core extracted files list in “Flat view” display mode. This way you can see the paths of all the extracted files in one table. In the next figure we have identified the PNG with the overlay. The examples shown in this blog are based on the sample with SHA256: **ad70a492aef847553f771d6fb717541d11e242a83de63f3c0100de76a5ecdff5**.

![Finding the PNG with an overlay in Spectra Analyze](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/354699d12a26a200.png)

*Figure 1: Finding the PNG with an overlay in Spectra Analyze.*

Now that we have identified the PNG with an overlay, we want to drill down into the PNG first. We will check the overlay itself soon. With the PNG’s details page open, we observe a few important points. First, we can see that a threat name of “Image-PNG.Format.Malformed” has been assigned to this file. To see exactly how this detection occurred, we click on “How We Caught This” which reveals that a combination of machine learning, Spectra Intelligence, and format unpacking in Spectra Core were each components in the detection. A screenshot of the PNG’s details page is shown in the next figure.

![Details page for the PNG with an overlay showing how this file was detected](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c3c73606166d133b.png)

*Figure 2: Details page for the PNG with an overlay showing how this file was detected.*

To easily search for PNGs with an overlay, a tag is provided. The overlay tag is shown in the next figure.

![Overlay tag in Spectra Analyze](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0afe692ffda93354.png)

*Figure 3: Overlay tag in Spectra Analyze.*

Spectra Analyze also has the capability of displaying the PNG image. This should be used with caution and only images that you know are non-malicious should be viewed in this way. There is a clickthrough warning to remind you of this: “Are you sure you want to view a potentially malicious file?”. An example of this warning is shown in the next figure.

![Warning message before viewing potentially malicious file](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5ee2e6c80fb1b485.png)

*Figure 4: Warning message before viewing potentially malicious file.*

To get there, you click “Preview / Visualizations” and then select the “View Image” tab. After clicking through the warning, you will see the distinctive red to blue gradient BubbleLoader XOR key PNG file. This view mode is shown in the next figure.

![Previewing the distinctive BubbleLoader XOR key PNG](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1287e91bc2002ebe.png)

*Figure 5: Previewing the distinctive BubbleLoader XOR key PNG.*

## Fake PNG in the Overlay

We now want to drill into the overlay itself. So, we select “Extracted Files” and then click on the overlay listed to show the overlay’s details page. How to navigate this is shown in the next figure.

![Navigate to the extracted overlay file](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa4f428bc189febc.png)

*Figure 6: Navigate to the extracted overlay file.*

The first finding to note with regards to the overlay is the Spectra Core format unpacker failure. Not only does this indicate that the PNG is fake, but the specific failures, “chunk IHDR: invalid bit depth” and “chunk IHDR: invalid checksum” are directly indicative of the structure of BubbleLoader’s fake PNG. The XOR encrypted data starts right in the middle of the IHDR chunk leaving it and everything after that offset corrupted from the perspective of a PNG parser. This format unpacker failure is shown in the next figure.

![Format unpacker failure indicative of BubbleLoader](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c00d9688c1f96f02.png)

*Figure 7: Format unpacker failure indicative of BubbleLoader.*

Because BubbleLoader’s XOR key PNG is quite sparse and contains long stretches of null bytes, the XOR encryption fails to actually encrypt regions of the next stage. Therefore, we can use Spectra Analyze’s hex preview mode to observe obviously malicious strings showing through where the XOR encryption failed to conceal them. These strings are shown in the next figure.

![Malicious strings showing through failed encryption](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4113cc1d7d59bb80.png)

*Figure 8: Malicious strings showing through failed encryption.*

## Conclusion

Performing this level of static decomposition enables analysts to rapidly confirm whether a seemingly legitimate executable has been trojanized by BubbleLoader and isolate its hidden stages without waiting on dynamic detonation. Defenders can operationalize these structural artifacts directly within their threat-hunting and detection pipelines. For example, teams can query Spectra Analyze and Spectra Intelligence for files pairing the overlay tag with Image-PNG.Format.Malformed detections, or author custom YARA rules around the predictable IHDR unpacking errors and exposed strings in the overlay. Beyond initial triage, extracting the underlying payload gives security teams early visibility into downstream stages, allowing them to block trojanized software before it executes in production.
