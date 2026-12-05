---
title: FFRIエンジニアブログ
source: https://engineers.ffri.jp/entry/cc2026after
source_host: engineers.ffri.jp
clip_date: 2026-12-05T08:11:47+08:00
trace_id: be5e4da0-c912-4280-8e63-4eb602ea156e
content_hash: 2723ed49ff6578cbf485cc53abde9e12433d8b2dd3053b4c808a7d39b8c9210c
status: synced
tags: []
series: null
feed_source: FFRI Engineers·Windows/SMM
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42d75244-d011-81f7-93c6-c97ce0ea3e78
ioc:
  cves:
    - CVE-2024-36401
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/40f0129d9eb26d40.png)

## はじめに

2026 年 10 月 9 日 15 時から 12 日 15 時までの 72 時間、 [NFLabs.](https://www.nflabs.jp/) とＦＦＲＩセキュリティの共同でサイバーセキュリティコンテスト [FFRI × NFLabs. Cybersecurity Challenge 2026](https://connpass.com/event/400657/) を開催しました。

[connpass.com](https://connpass.com/event/400657/)

今回も多くの学生の方々にご参加いただきました。 本記事ではまずコンテストの簡単な開催報告をした後、最後には皆さんお待ちかね、参加者からご応募いただいた Writeup の中から FFRI Writeup 賞を発表します。

## コンテストについて

本コンテストはよくある Capture The Flag (CTF) と同様に隠されたフラグを探す問題形式ですが、マルウェア解析やペンテストなど実務寄りのジャンルも出題されている点が特徴です。

日本国内の中学校、高等学校、高等専門学校、専門学校、大学・大学院に所属する学生を対象とし、connpass で参加を募集しました。 今年は 118 名から応募いただきました。

今回は 6 ジャンル、計 24 問出題しました。 また、CTF が初めてという方にも解いていただけるよう、ビギナー向けの問題もいくつか用意しました。

-   Welcome (全 1 問)
-   Pentest (ペネトレーションテスト、全 5 問)
-   Web Exploitation (Web 脆弱性攻撃、全 5 問)
-   Malware Analysis (マルウェア解析、全 4 問)
-   Binary Exploitation (バイナリ脆弱性攻撃、全 6 問)
-   Misc (その他のジャンル、全 3 問)

問題は GitHub にて公開しています。参加できなかった方もご覧ください。 リポジトリが 2 つありますが、内容は同一です。

-   [https://github.com/FFRI/FFRI-NFLabs-Cybersecurity-Challenge-2026-Public](https://github.com/FFRI/FFRI-NFLabs-Cybersecurity-Challenge-2026-Public)
-   [https://github.com/nflabs/FFRI-NFLabs-Cybersecurity-Challenge-2026-Public](https://github.com/nflabs/FFRI-NFLabs-Cybersecurity-Challenge-2026-Public)

悪用防止等の観点から、一部の問題は元ソースコード等を非公開にしています。一方で解説については、Welcome 問題以外の全問題について公開しています。皆様の後学にお役立ていただければ幸いです。

-   Writeup 賞 賞金 1 万円 × 4 本 (当社選定 2 本、NFLabs. 選定 2 本)

## FFRI Writeup 賞

NFLabs. および当社でそれぞれ 2 本ずつ選定した、素晴らしい内容の Writeup に Writeup 賞 (賞金 1 万円) を贈呈します。 では、当社選定の FFRI Writeup 賞を発表します！

選定の結果、今回の FFRI Writeup 賞は **mooselove** さんおよび **goroshirow** さんにお送りいたします。おめでとうございます！

[qiita.com](https://qiita.com/MooseLove0308/items/9a1d250a8e30913b547f)

mooselove さんの Writeup は、Binary Exploitation に絞った Writeup でした。タイトルの『初心者向け』に偽りなく、1 から解くための手順や必要な知識が丁寧に説明されています。思考の過程も分かりやすく書かれており、CTF を始めたい方の参考にもなる内容でした。

[zenn.dev](https://zenn.dev/goroshirow/articles/ae8dbe7f62bfd3)

goroshirow さんの Writeup は、Pentest 問題の Writeup でした。失敗した試行を含めた試行錯誤の過程、自分の書いたコードが失敗した理由の考察も良く書かれており、学びのある内容でした。

この他にも、素晴らしい Writeup を多数ご応募いただきました。ありがとうございました。順不同になりますが、以下に受賞 Writeup 含む応募いただいた Writeup を掲載させていただきます。 なお、NFLabs. Writeup 賞は [NFLabs. のブログ記事](https://blog.nflabs.jp/entry/2026/11/30/120000) をご覧ください。

-   goroshirow さん [GeoServerのCVE-2024-36401を攻略する (FFRI × NFLabs. Cybersecurity Challenge)](https://zenn.dev/goroshirow/articles/ae8dbe7f62bfd3)
-   JUCK_28 さん [FFRI × NFLabs. Cybersecurity Challenge 2026 ゆるWriteup](https://zenn.dev/juck28/articles/74c43f18838188)
-   ひゅうさん [FFRI × NFLabs. Cybersecurity Challenge 2026 writeup](https://zenn.dev/hugh_malsec09/articles/b830139a9c5fdf)
-   mooselove さん [【初心者向け】FFRI × NFLabs. Cybersecurity Challenge 2026 Pwn Writeup](https://qiita.com/MooseLove0308/items/9a1d250a8e30913b547f)
-   Saku0512 さん [FFRI×NFLabs CTF 2026 Writeup](https://zenn.dev/saku0512/books/290591fab9d155)
-   てるてるねおんさん [CTFに挑戦！（Copy編）【FFRI × NFLabs. Cybersecurity Challenge 2026】](https://note.com/teruteru_neon/n/n9faefc9893ac), [SOClopped編](https://note.com/teruteru_neon/n/n1f99fc2268f2), [Parrot編](https://note.com/teruteru_neon/n/n0b95291e7e76)
-   haru さん [\[Writeup\] 全部OKでもフラグが取れなかった話 - Spider names](https://zenn.dev/hharu_lab/articles/4d772dae48ab11)
-   ちゃちゃまるさん [【Writeup】FFRI × NFLabs. Cybersecurity Challenge 2026 - Copy](https://zenn.dev/gattoartz/articles/d8f75e5a3ba474)
-   おるさん [FFRI×NFLabs CTF 2026 Writeup - DevServer(Pentest) -](https://qiita.com/29maru/items/73e32a2eec783391060a)
-   minorn124 さん [FFRI×NFLabs.CybersecurityChallenge2026](https://github.com/Fecuw/CTF-Writteup/tree/main/2026/FFRI%C3%97NFLabs.CybersecurityChallenge2026)

## おわりに

FFRI × NFLabs. Cybersecurity Challenge 2026 の開催報告でした。改めて、今回ご参加いただいた皆様に御礼申し上げます。

今回のイベントを通じて、ＦＦＲＩセキュリティや NFLabs. に少しでも興味を持っていただけたら幸いです。

今後もこうしたイベントの開催を検討しています。情報は X [\*1](#fn-1) [\*2](#fn-2) などで随時発信していますので、ぜひフォローして最新の情報をチェックしてください。
