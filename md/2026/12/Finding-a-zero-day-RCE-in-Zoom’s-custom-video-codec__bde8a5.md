---
title: Finding a zero-day RCE in Zoom’s custom video codec
source: https://mrbruh.com/zoom/
source_host: mrbruh.com
clip_date: 2026-12-08T09:48:59+08:00
trace_id: 9065c56a-cb82-4f49-ae6f-08b1b92d492f
content_hash: 0d60d02bc731ff84292e5f409213702402d401fa000c4486c30df1f6b2c42f04
status: synced
tags: []
series: null
feed_source: mrbruh·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 19
  succeeded: 19
  failed_urls: []
notion_page_id: 43075244-d011-81fc-9a64-e47eca76c912
ioc: null
---

TLDR: Found a Zoom zero-day RCE that is still unpatched.

I had recently read A Security’s writeup where they used AI to find a Zoom zero-day RCE in under 24 hours. I thought it’d be funny if a human could do the same and time how long it took for comparison.

I do not recommend anyone else do this, but I ended up working on this for four days straight, starting at 8 am each day and finishing at around 2 am the following morning. In total I estimate I spent about 60 to 70 hours researching. (Yes I have ADHD, Yes this severely burnt me out for several weeks afterwards)

So to start with, I went ahead and loaded the Linux `zoom` binary in IDA Pro. One slight problem: the `zoom` binary was over 300 Megabytes and ended up taking over 3 hours for my poor laptop to finish loading.

![The IDA Pro function list showing 511,697 functions](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/83492fae0eb133d9.avif)

IDA Pro had found 500 thousand functions, I spent a couple hours digging through it but I could feel my remaining brain cells turning to mush by the second. So I decided to work smarter, not harder.

I extracted Zoom for the other three platforms (Windows, macOS and Android) and found that they are all modular instead of being one big monolithic executable.

The nice thing about modular software is that the libraries they use need to “export” the name and location of any functions they intend to use. Zoom’s first-party binaries and libraries export a total of 70 thousand function names and locations across 148 files. This is extremely useful in figuring out what files do what functionality.

Part way through my four day marathon, one of the files I looked at was `zlt.dll`.

I checked the exports and saw several references to a “Decoder” and “Encoder”. Given that Zoom is used for teleconferencing, I figured that `zlt.dll` was either a video or audio codec.

![zlt.dll exports referencing a Decoder and Encoder](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bc007df74a93654b.avif)

So I searched the strings for “codec”, and what do you know, I found a bunch of strings containing stuff like “Width”, “Height”, “Framerate” and reference to a video file format called `.yuv`. So at this point it was pretty clear `zlt.dll` is a video encoder/decoder.

![Codec related strings inside zlt.dll](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1b9be496656d2ca2.avif)

![A description of the YUV video file format](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d09f12c70aa01f9b.avif)

A custom video encoder/decoder made by Zoom is a goldmine for vulnerabilities, it is such a well known issue that in 2025 a $20k bounty was announced if someone was able to make the memory safe (rust) variant of FFMpegs AV1 encoder as quick as the existing C implementation.

To be precise, this seems to be a custom implementation of an H.264 video decoder/encoder written by Zoom in C++.

* * *

So after a bunch more digging, I found a video-decoder-related (virtual) function table that looked like this:

![The zltCDecodeSession virtual function table](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3b641a1108cff26a.avif)

In C++ it would look something like this:

```cpp
class zltCDecodeSession {
public:
    virtual ~zltCDecodeSession();
    virtual int  Init();
    virtual int  Uninit();
    virtual int  Decode(zltFrameIn*, zltFrameOut*); // sub_1800307E0
    virtual int  Dispatch(uint32_t cmd, void* in, void* out);
    virtual int  GetParam(int id, void* out);
    virtual int  SetParam(int id, int* arg);
};
```

If we follow the “Decode” function down the chain, we find something interesting.

![The Decode function calling zltDec\_DecodeInternal](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5fadc61595053b0f.avif)

Decode internal

![Decode internal](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2f201cdd399208ab.avif)

Software decoding

![Software decoding](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bf9524671175105a.avif)

Frame Init

![Frame Init](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/37aff0e37a419150.avif)

There are two different types of “frames” we care about in the FrameInit function, an SPS and SEI frame.

An SPS frame contains metadata for the video frames that follow it, for example it contains the width and height of the video. SEI frames follow an SPS frame and contain additional video metadata such as captions or HDR information.

For any non SPS frames, the width and height are pulled from the last SPS frame and bitpacked into “picDims”.

![Width and height being bitpacked into picDims](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ed20bfa2812d40c.avif)

Further through the function, for SPS frames they hardcode a 5120 byte buffer size. For all other frames, the buffer size is set to `2 * Width * Height` that the previous SPS frame specified.

![The 5120 byte buffer size for SPS frames, and 2 \* Width \* Height for everything else](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9d8bcda06c9a8a03.avif)

This size is then passed into `sub_180097D90` which allocates the memory for the frame to be loaded into.

![The buffer size being passed into sub\_180097D90](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7fa081ca90ad51e3.avif)

![The function signature of sub\_180097D90](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/19c7c1d410a2ab5d.avif)

![convOutSize being assigned to nAllocBytes](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e6263efc105e07e.avif)

![nAllocBytes being passed to malloc](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e4a9d39dd87e886f.avif)

The problem with this is that attackers could trigger a buffer overflow in two separate ways.

1.  Create a SPS frame that is larger than 5120 bytes in size
2.  Create a valid SPS frame stating that the video has dimensions of 1x1, meaning that only a couple of bytes are allocated for the subsequent SEI frame. Then follow that up with a SEI frame larger than the buffer.

## Exploitation

Now to be completely honest, this is where my skills start to run dry. Binary exploitation is by far my biggest weakness.

In CTFs I have been able to find the vulnerable code, but I never seem to be able to turn that into a shell. So I at this point, turn to a Chinese LLM model to help PoC this so I can report it to Zoom.

![A meme about getting the Chinese LLM to do it instead](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/07fd47c6f765ff30.avif)

What the Chinese model (no not Alice Huang) came up with was actually pretty smart. After the video frame in loaded in the buffer, is it then parsed by a subsequent function.

What you could do is overwrite the vtable that pointed to that function’s location with the location of malicious shellcode, which you could also embed in the malicious video frame.

After the buffer is overflowed with our malicious payload, it gets “parsed” but execution instead jumps into our malicious shellcode. Once that happens, you could do anything such as launching calculator, or installing remote access software onto their system.

GLM managed to create a shoddy proof of concept that would load Zoom into memory and then jump execution to the decoder function with a malicious video frame as the input. This would reliably run shellcode and lead a Linux command of my choice to run.

![The proof of concept corrupting the parser vtable and executing the payload](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/859d18fc90d410bc.avif)

![The marker file appearing once the payload had run](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9628a3862a0777c2.avif)

## Live proof of concept

The obvious next step is to trigger this live, and remotely from a different device. This, unfortunately, is where issues started to occur.

This specific path to trigger the vulnerable decoder requires a setting called “Scalable Video Coding” to be enabled. This is where anyone in the meeting can upload multiple different video “layers”.

Each layer has a different video quality, such as 1080p, 720p and 360p. Other clients in the meeting can choose which video quality they want to receive. This allows for flexibility, as some people may have better or worse internet connections than others.

The problem is that Zoom’s servers decide if, per client, the multi-layer path is enabled. There is almost zero transparency on what is required for Zoom to enable this.

My best guess is that it depends on the quality of your internet connection, and how powerful your computer is.

I spent about two weeks all up, and even with the help of the LLMs I was not able to get Zoom to enable SVC in a real meeting. I assume it was because my laptop had a pretty weak iGPU or because my internet is really slow.

*I did not realise this until writing this up, but Zoom on macOS does not require SVC to be enabled for the vulnerable parser to be used. It’s still not of any use though as I don’t own a Mac and am not going to buy one just for this.*

## Reporting

I reported this four months ago in August, and given that I wasn’t able to trigger this remotely I was not expecting a bug bounty payout. Or even if I did, I was not expecting to get the full $50k payout.

So anyhow, I reported this and basically showed that I could get remote code execution locally by injecting a malicious video frame into the decoder function. But I couldn’t do it remotely because of the SVC bit not being enabled, and asked Zoom for what the requirements were to enable it and if they could tell me I would return with a full proof of concept.

Zoom responded two months later.

`Client does not have an overflow issue. The POC invokes the encoding interface directly via a hook, thereby bypassing the pre-encoding stream check;`

(and closed the report as Informative - Closed)

In short, Zoom was saying that this buffer overflow was not exploitable because the attacker does sanitisation before encoding the video to make sure that it’s not corrupted in any way.

The problem is that this does not matter in the slightest, as any real attacker can just bypass or disable any client side sanitisation.

I confirmed that there was no sanitisation that I had missed on the victim’s end, and there is nothing that would prevent a custom crafted video frame from reaching them.

So I responded to Zoom explained the above, and asking again for the preconditions for the multi-layer video codec to be enabled (they did not respond the first time).

They ghosted me for another month, so I asked again and also said that I would be writing this up since they had closed the report and were not planned to fix this issue.

They responded to me within 48 hours saying I needed approval for my writeup, while again ignoring the other parts of my message. So clearly they were reading my messages but did not care enough to respond.

![Zoom demanding approval before publication](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dac749cdae65daab.avif)

## Conclusion

Even if there was sanitisation when receiving and parsing video frames (which there isn’t), I still consider it bad practice to leave a buffer overflow in your video decoder. If it’s not exploitable now, it may be exploitable in a year or two when other parts of the code change, so it’s just a ticking time bomb.

While I understand Zoom not being willing to pay out a bug bounty, I still think that their unwillingness to communicate or fix these issues to be unprofessional and somewhat concerning.

At the time of writing, this vulnerability is still present in the latest version of Zoom for Android, Linux, MacOS and Windows.

At a minimum, I hope that this knowledge will empower you to make the choice on if you wish to continue to use software that has deliberately unpatched vulnerabilities live in it.

## Reference Material for further research

**macOS zlt 7.2.5.90525:**

-   0xE48D8 - Header rewriter (zltCBsHeaderConvert)
-   0xDBF80 - Uncapped copy

**Windows zlt.dll 7.2.5.51704:**

-   0x180098CB0 - Header rewriter (zltCBsHeaderConvert)
-   0x180097F00 - Uncapped copy

**Android libzlt.so 7.2.5.45052:**

-   0x8ADEC4 - Header rewriter (zltCBsHeaderConvert)
-   0x8B6BE0 - Uncapped copy

## Disclosure Timeline (DD/MM/YYYY)

-   14/08/2026 - Started research
-   17/08/2026 - Found the buffer overflow vulnerability
-   18/08/2026 - Reported it to Zoom
-   05/10/2026 - Zoom responds and closes report
-   05/10/2026 - Follow up message sent to Zoom
-   19/10/2026 - Follow up and intent to publish sent
-   20/10/2026 - Zoom responds and says I need permission to publish
-   XX/12/2026 - Writeup published

## Donations

If you would like to support me, consider buying me a coffee here.

[https://ko-fi.com/mrbruhh](https://ko-fi.com/mrbruhh)
