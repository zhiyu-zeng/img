---
title: Stop the STOP CSAM Act
source: https://blog.cryptographyengineering.com/2026/12/11/stop-the-stop-csam-act/
source_host: blog.cryptographyengineering.com
clip_date: 2026-12-12T03:42:56+08:00
trace_id: d7456677-40de-46b5-bb31-6ad80a95d1ff
content_hash: 1d83f7b05ee9a4cbdb254cc607a57dd088fdd6e3753aa861e55571b13fca15ae
status: synced
tags: []
series: null
feed_source: Matt Green·密码工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-817c-bbbb-e31c96750a79
ioc: null
---

*This is a slightly expanded version of a Twitter/Bluesky [thread](https://bsky.app/profile/matthewdgreen.bsky.social/post/3n4efxpzy5s2b), and reads like one. I wanted to put it somewhere more permanent*.

I realize everyone has [bigger things to worry about right now](https://www.nytimes.com/2026/12/09/us/anthropic-ai-encryption-internet-security.html). But while we were all distracted, representatives in Congress have managed to sneak the entire [STOP CSAM bill into the FY2027 National Defense Authorization Act (NDAA) bill](https://rules.house.gov/sites/evo-subsites/republicans-rules.house.gov/files/documents/ndaa27_hr_xml.pdf). This imposes a liability regime that will likely require scanning of all encrypted cloud media.

The bill is a clever end-run around Fourth amendment protections. Today, it’s illegal for the US government to require providers to search their customers’ content without a warrant. This bill cuts around this problem by removing liability protections from providers like Apple, Google and others. The idea is simple: the government can’t *force* providers to scan their customers’ data without turning them into government agents. So instead they’ve found a workaround: simply remove the liability shield. In this new regime, if providers don’t scan content, third parties can sue their business into the ground. The result is the same.

There are minimal exceptions for end-to-end encrypted data in the bill text. You’re a provider who stores encrypted data for people — even for non-shared personal backups — and that data ends up containing CSAM? Tough luck. You now face crippling liability. This approach effectively makes a voluntary scanning regime mandatory.

This is [not the first time](https://www.nytimes.com/interactive/2019/09/28/us/child-sex-abuse.html) we’ve seen Congress flirt with laws like this. In the past they’ve failed. The creative part this time is to move it into the NDAA bill, which is bipartisan and very likely to pass. In one move, the US gains a surveillance architecture other countries will envy.

So what’s wrong with stopping CSAM? By itself, nothing. What this bill will do is force companies to build an AI-based scanning infrastructure that examines every photo in your photo library according to rules that won’t be public, and can be updated in the future. Any match requires the provider to examine the content manually, and then *mandatorily* report content to NCMEC, who triages them and reports to police. It’s worth thinking about how this capability will expand, if you allow it in this case.

This is [not the first time](https://m.washingtontimes.com/news/2020/mar/12/bipartisan-senate-bill-curbing-child-sex-exploitat/) we’ve dealt with this issue. We went through this debate back in 2021 when Apple [announced a plan to scan all iCloud photos](https://www.nytimes.com/2021/08/05/technology/apple-iphones-privacy.html) stored in your camera roll and uploaded to their cloud, a plan that was voluntary at the time. The public [overwhelmingly rejected that plan at](https://www.nytimes.com/2021/08/18/technology/apple-child-abuse-tech-privacy.html) the time, and Apple [abandoned it](https://www.cnn.com/2022/12/08/tech/apple-csam-tool).

So representatives in Congress, seeing that Americans genuinely did not want this thing, just found another way to deliver it to them. This time they’re doing it in a way that they believe keeps their hands clean: use the power of lawsuits to force compliance.

If this bill becomes law, every provider that offers encrypted or private cloud services will be forced to add some kind of scanning system. Most who comply will use AI to monitor your data. It will be the beginning of the US’s era of AI-powered mass surveillance, running on your phone.

There’s still a chance this bill fails, but don’t count on it. The bill is [temporarily held up in the House](https://thehill.com/homenews/house/6272960-house-gop-rebels-block-ndaa-fisa/) over another surveillance bill being considered at the same time, the FISA Section 702 renewal. The STOP CSAM act is getting almost no mainstream attention, because I think most folks don’t even know what’s happening.

Please write to your Senator and representatives. This bill largely comes from the Senate, and now faces a vote in the House. If you’re a constituent of Josh Hawley or Dick Durbin, Amy Klobuchar, Mark Kelly or Chuck Grassley, you have an additional microphone. please use it. But the place that matters right now is the House. There, Mike Rogers and Adam Smith are the people with the most influence over what happens next. But write to your representative, no matter who they are, and let them know what you think.

It’s very possible to stop this. The one thing I was heartened to learn in 2021 is that ordinary Americans [do not like these proposals](https://techcrunch.com/2021/09/03/apple-csam-detection-delayed/). Everyone hates child sexual abuse, but they hate being treated as a potential criminal even more. The folks in Congress who push these ideas genuinely don’t understand this fact. Please tell them.
