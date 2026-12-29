---
title: Thoughts on AI in Security Research
source: https://u1f383.github.io/life/2026/12/29/Thoughts-on-AI-in-Security-Research.html
source_host: u1f383.github.io
clip_date: 2026-12-30T00:46:21+08:00
trace_id: 94282746-dd5f-487e-afa0-53ca31c8df2f
content_hash: fd35d11c48ea767b40ad4e8f49605a906f0cf3086decf94b0b1c4b50be05803c
status: synced
tags: []
series: null
feed_source: u1f383·Linux内核/容器
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-8147-bf40-e8a1ab158f1e
ioc: null
---

久久沒有寫文章，今天跟同事討論 AI 的演進後，有感而發因而提筆。

在過去半年，AI 的能力已經超乎當初預期，在漏洞挖掘的能力上已經贏過大部分的資安研究員。原本當初想經營部落格，是希望自己的研究過程能幫助到需要的人，如今一個 prompt AI 就能回答你絕大多數的問題，就算寫文章也大概淪為 AI 的訓練資料，所以從六月底之後就沒再更新。然而，美其名是沒人看文章，更影響我的是潛藏在心裡深處的一個想法： **我的研究，還有存在的必要嗎？**

雖然有三年的資安研究經驗，但我自認為才疏學淺，還有很多技術不懂，並且還有很多的目標想研究。然而，就在這一年之間，各種類型目標的漏洞唾手可得。只要花錢購買最先進的研究模型，任何人都能在任何目標上面用 AI 找漏洞，甚至不需要有相關的背景知識。於是你會開始看到各個社群平台，都有人或公司到處分享自己找到多少洞、拿到多少 bounty，但其實他可能根本不懂裡面的技術細節。而你也會看到背負著過去資安研究精神的一群人，三不五時感慨當初 CTF 有多美好，或者那段需要經過漫長且難熬的日子才能找到漏洞的時光。

有沒有可能，在這個 AI 時代中，沒有技術包袱的人才是優勝者？

雖然樣本數不多，不過就我觀察到的研究員，在資安方面使用 AI 的方法大概可以分成下面幾種：

1.  為了測試 AI 模型能力而以 bounty 為測試目標（比較前瞻 AI 實驗室的模型差異與能力上限）
2.  為了挖 bounty 而想盡辦法優化 AI 挖洞流程（設計 harness，讓 AI 能找更多/更深的漏洞）
3.  為了好玩或需求而叫 AI 分析或調查（逆向韌體、分析惡意程式、破 license 等等）
4.  為了解開問題或探索新的可能性而叫 AI 分析或調查（發現某件事跟自己的認知有差異，詢問原因或是嘗試挑戰）

當然根據目的不同，每個人可能也會有不同的用法。不過，由於模型能力越來越強，以往那種 **“AI 需要資安研究員指導才能找到漏洞”** 的思維正在漸漸崩塌，只要時間夠，AI 挖掘漏洞的效率與成果會遠超過大部分的資安研究員（還有不需要時間休息的優勢），甚至人類的指導還有可能會限制 AI 的發揮。也因此，我猜這陣子網路上絕大多數的研究產出，應該都是透過第二種使用方式，也就是 **讓 AI 夜以繼日地找漏洞**。

那這樣有錯嗎？當然沒有，畢竟找到漏洞確實可以避免被其他有心人士惡意利用，而且還可以得到名聲，甚至是豐厚的 bounty，何樂不為？那為什麼不是所有人都透過這種方式做研究呢？或者為什麼會有研究員看到這樣找漏洞的方式會不以為然呢？

我想這應該跟快樂有關係。快樂的來源可以粗淺地分成： **愉悅（Pleasure）** 與 **充實（Fulfillment）**。前者偏向物質的滿足，也就是：我得到了某個東西，所以我很快樂。這種快樂最直觀也很直接，像是買了想要的手機，或者吃了想吃的大餐，但大多也稍縱即逝，像是新的手機只會興奮前幾天，接著就會忘記而逐漸成為日常。這個現象被稱作 “享樂適應”，表示不論你多開心，最終心情都會回歸到一個基準線。

後者則有所不同，指的是內心的滿足感。這種快樂不全然是舒服的，但是能讓你感受到進步、成長，正在慢慢往你的目標前進。舉例來說，花很多時間準備考試拿到高分的那種快樂，比作弊拿高分的快樂還要更快樂，並且這份快樂也會更加長久，甚至未來還會不斷回味。就算是考得不好，心情很差，最後也會摸摸鼻子（被迫）爬起來繼續努力。

再回過頭看先前提到的問題：有錢、有名聲、能造福世界，為什麼還不做？我想這應該就是追求 **“愉悅”** 還是 **“充實”** 的選擇吧。當沒有太多的技術背景時，通常用 AI 的目標很單純，就是想辦法靠 AI 找洞賺錢。但是只要你體會過沒日沒夜看 code、解 CTF 題，最後找到洞、解開題目的那種快樂充實感，就會想在跟 AI 合作中試圖找尋自我成長的要素，也就是慢慢與 AI 對話，逐步解開問題。然而，身為影響 AI 發揮的唯一絆腳石，找漏洞這種事情當然是不希望有任何人類的介入，否則效率會大幅下降。我猜這就是許多資安研究員在全自動找洞跟慢慢問 AI 之間不斷抉擇，最終讓自己很痛苦的原因。

也許這種甜蜜的經驗，就是 CTF player 一輩子的詛咒吧。

不過我目前暫時取得一個平衡：在不想要特別研究的目標就 AI 全自動找洞，在想深入了解架構原理的地方就慢慢問，搞清楚了再繼續往下看，但我也不知道能維持這個運作模式到什麼時候，就慢慢觀察逐步調整吧～

## English version (translated by GPT)

It’s been a long time since I last wrote an article. After discussing the evolution of AI with my colleagues today, I felt compelled to put some of my thoughts into writing.

Over the past six months, AI’s capabilities have exceeded my initial expectations, surpassing most security researchers in vulnerability discovery. When I first started this blog, I hoped that sharing my research process could help those who needed it. Nowadays, with just a single prompt, AI can answer the vast majority of your questions. Even if I write an article, it will probably end up as nothing more than training data for AI. That is why I haven’t updated my blog since the end of June. However, while I tell myself that no one reads my articles anymore, what has affected me more is a thought buried deep inside me: **Does my research still need to exist?**

Although I have three years of experience in security research, I consider my knowledge and skills rather limited. There are still many technologies I do not understand and many targets I want to research. Yet, over the course of this past year, vulnerabilities in all kinds of targets have become readily accessible. As long as one is willing to pay for the most advanced research models, anyone can use AI to find vulnerabilities in virtually any target, even without relevant background knowledge. You now see individuals and companies across various social media platforms sharing how many vulnerabilities they have found and how much bounty money they have earned, even though they may not understand the underlying technical details at all. Meanwhile, you also see a group of people who carry the spirit of traditional security research, occasionally reminiscing about the good old days of CTFs or the long and grueling days they had to endure before finally discovering a vulnerability.

**Could it be that, in this era of AI, those without technical baggage are the ones who come out on top?**

Although my sample size is relatively small, based on my observations of security researchers, the ways they use AI in security research can roughly be divided into the following categories:

1.  Using bug bounty targets to evaluate AI models (comparing the capabilities and upper limits of models from frontier AI labs).
2.  Optimizing AI-driven vulnerability discovery workflows to earn bug bounties (designing harnesses that enable AI to find more vulnerabilities or uncover deeper ones).
3.  Asking AI to analyze or investigate something for fun or out of necessity (reverse-engineering firmware, analyzing malware, cracking software licenses, etc.).
4.  Asking AI to analyze or investigate something to solve a problem or explore new possibilities (noticing something that contradicts one’s understanding, asking why, or attempting to challenge it).

Of course, depending on their objectives, people may use AI in different ways. However, as models become increasingly capable, the conventional belief that **“AI needs guidance from security researchers to discover vulnerabilities”** is gradually falling apart. Given enough time, AI’s efficiency and results in vulnerability discovery will far surpass those of most security researchers, with the additional advantage of never needing to rest. Human guidance may even limit AI’s potential. For this reason, I suspect that the vast majority of research output we have recently seen online comes from the second approach: **letting AI search for vulnerabilities day and night**.

Is there anything wrong with that? Of course not. After all, discovering vulnerabilities can indeed prevent them from being maliciously exploited by others, while also bringing recognition and potentially substantial bug bounty rewards. Why not? So why doesn’t everyone conduct research this way? And why do some security researchers look at this approach to vulnerability discovery with disapproval?

I think it has something to do with happiness. The sources of happiness can roughly be divided into two categories: **pleasure** and **fulfillment**. The former leans toward material satisfaction: I obtained something, and therefore I am happy. This kind of happiness is the most intuitive and immediate, such as buying a phone you have always wanted or enjoying a meal you have been craving. However, it is often short-lived. The excitement of getting a new phone may only last for a few days before you gradually forget about it and it becomes part of your everyday life. This phenomenon is known as “hedonic adaptation,” which means that no matter how happy you are, your emotional state will eventually return to a baseline.

The latter, however, is somewhat different. It refers to a sense of inner satisfaction. This kind of happiness is not necessarily comfortable, but it allows you to feel that you are making progress, growing, and gradually moving toward your goals. For example, the happiness of earning a high score after spending a great deal of time preparing for an exam is greater than the happiness of getting the same score by cheating. It also lasts much longer, and you may even find yourself fondly looking back on the experience in the future. Even if you perform poorly and feel terrible about it, you will eventually have to swallow your disappointment, pick yourself back up, and keep trying, whether you like it or not.

Returning to the earlier question: if you can earn money, gain recognition, and benefit the world, why wouldn’t you do it? I think it ultimately comes down to the choice between pursuing **pleasure** and pursuing **fulfillment**. When you do not have much technical background, your goal in using AI is usually quite straightforward: find a way to make money by having AI discover vulnerabilities. But once you have experienced the joy and fulfillment of spending days and nights reading code or solving CTF challenges, and finally discovering a vulnerability or solving a challenge, you will want to look for opportunities for personal growth when working with AI. In other words, you will want to engage in a gradual dialogue with AI, working through problems step by step. However, with humans being the very stumbling block that limits AI’s potential, human involvement is naturally undesirable in vulnerability discovery, as it would significantly reduce efficiency. I suspect this is why many security researchers constantly struggle to choose between fully automated vulnerability discovery and slowly working through problems with AI, ultimately causing themselves a great deal of pain.

Perhaps this sweet experience is a lifelong curse for CTF players.

For now, though, I have managed to strike a temporary balance: for targets that I am not particularly interested in researching, I let AI discover vulnerabilities fully autonomously. For areas where I want to gain a deeper understanding of the underlying architecture and principles, I take my time asking AI questions, making sure I understand everything before moving on. I do not know how long I will be able to maintain this way of working, but I guess I will just keep observing and gradually adapt along the way.
