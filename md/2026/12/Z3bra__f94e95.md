---
title: Z3bra
source: https://z3bra.cat/posts/hacking-mini-game/
source_host: z3bra.cat
clip_date: 2026-12-18T10:51:53+08:00
trace_id: 6134c689-039a-4080-b01c-21b5505320bc
content_hash: c7f6ecd8b5d77259283af7bfcca04d9d2947acd0d0c0dad88478cdc480b01362
status: synced
tags: []
series: null
feed_source: Z3bra·Bootkit/iOS内核逆向
ai_summary: PUBG Mobile 的拳击冠军赛小游戏，其血量与分数都在客户端计算；只要用内核调试器绕过 Lua 引擎的变量写入，就能直接修改分数并登顶欧洲区榜首。
ai_summary_style: key-points:weak
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43a75244-d011-813b-a75a-efe502259c25
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> PUBG Mobile 的拳击冠军赛小游戏，其血量与分数都在客户端计算；只要用内核调试器绕过 Lua 引擎的变量写入，就能直接修改分数并登顶欧洲区榜首。
> 
> - **事件机制：** 2025 年 7 月 12 日上线，玩法为节奏类小游戏：打比赛、完成每日任务换取门票，再依据小游戏分数换取实际奖励，并附有地区排行榜。
> - **初始方案：** 在模拟器上用 Python 每隔几毫秒截图一次，通过比对赛道上的红、绿颜色自动点击；由于物体速度不断变化，脚本需要反复处理暂停与恢复点击，虽然可用，但打到 2 万分仍需连续玩约 30 分钟。
> - **关键陷阱：** 直接修改血量会被一条 MOV 指令立刻覆盖；设断点后发现它被反复命中数千次，因为逻辑由 Lua 解释器执行、变量存放在栈上，所有变量修改都走同一套的 `setglobal` 路径。
> - **可行手法：** 改用条件断点，忽略所有指向血量地址的写入，即可稳定改血量；同一思路改分数后直接拿到欧洲区第一。
> - **后果：** 在榜上维持两天后被版主从排行榜移除，账号本身没有封禁，但昵称被限制并被永久拉黑（“z33bra”无法搜索，也无法注册），作者认为这更像在掩盖证据，而没有着手修复问题。
> - **错过的无限刷 BP：** 每次尝试小游戏都固定给 50 BP，若能找到免票或无限票的漏洞，并转储 Lua 脚本、把 API 调用改为纯请求，就能反复刷奖励；但想到此思路时活动已结束。

My previous post was about creating an iOS cheat using kernel vulnerabilities. If you missed it, go give it a read. No pressure. This writeup is the second part of poking PUBG Mobile with a stick. Less reading, different topic this time, but still interesting. Today I’m gonna to tell you how I hacked an in-game event. Enjoy reading;)

## How It Started

Before we dive in, this whole story happened over a year ago, so I don’t remember every detail perfectly. Some parts will be more like vague flashbacks than actual details. But hey, it will still be interesting.

![image.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1fb1d50e51a00843.png)

On 12 July 2025, PUBG Mobile added a new event called Boxing Championship. It was essentially the same as any previous event, you complete some missions to receive a reward. But one thing was different in this event, it was based on a mini-game. Here is how it worked: play matches, do missions, get tickets, play the mini-game, and based on your score, earn actual in-game rewards. The best part? It also had a regional ranking showing the players with the highest scores.

![image.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a81d170eb0eba0f2.png)

To my surprise, the mini-game was actually skill-based, some sort of rhythm game. Like Guitar Hero, you need to tap at the right time on the good objects and skip the bad ones. So… isn’t that basically begging to be abused?

My first idea was to download the game on an emulator and write a Python script that takes a screenshot every few milliseconds, comparing the colors on the highway to detect red (bad) or green (good) objects. Honestly, it was not that easy to make. The objects move constantly at different speeds. If the script detects a red object on the highway, we should not click while it’s still there, but we also need to start clicking again once it’s gone. Anyway, after some struggling, I ended up with a working solution, you can see it in the video above.

So if it works, can we beat the regional ranking? And here is where things get interesting. The best scored player in the Europe region has a record of 20,000 points. That is roughly 30 minutes of continuously playing. You don’t see it in the video because it only shows the start of the game, but once endless mode begins, the speed of the objects is quite fast. I’m not pointing fingers, but let’s be real, those guys at the top aren’t piano prodigies from birth. They somehow managed to trick this mini-game too. Even today, I’m still curious to know how those guys managed to trick it, but unfortunately, after all this time, I don’t think we will ever get the answer.

## Changing Approach

Anyway, playing for 30 minutes was too long for me. So I went looking for a better trick. I realized the mini-game is fully client-side. Meaning the HP, points, and time are stored and calculated on the device itself. I launched Cheat Engine, attached it to the game, and started scanning for the health value. And… I have found it.

I found the original value for health. Awesome. All I needed to do was change its value, right? …Yeah, that didn’t work. After changing its value, it immediately reverted to normal. It was very similar to changing variables that were being update from the server side.

I was a little disappointed, but I didn’t give up. It didn’t really make sense to me, because a variable like health should be client side. So I attached a kernel-level debugger and started watching what code actually changes this variable. And I found it, a MOV instruction inside some function was continuously overwriting the value at that health variable’s address. What did I do next? I just placed a breakpoint on that MOV instruction to catch the next overwrite attempt. To my surprise, I started hitting the same breakpoint over and over again. Within a couple seconds, my breakpoint hit count raised to a couple thousand. The health variable was not even being touched at that time. I thought, what the hell is going on with this breakpoint count?

Back then, I didn’t understand what I was poking around with, because I would never seen anything like it before. But today, I can solve that mystery. Everything come down to the architectural design PUBG Mobile uses under the hood. You have probably noticed that the game can deliver small updates, new events, crates, skins, and so on, without actually updating the game executable itself. The game must use some sort of modular, flexible way to deliver those updates. Something like the interpreted engine, which allows writing new events and their logic in simple scripts that don’t require recompiling the game executable. The one chosen by the game is Lua.

For those unfamiliar, Lua is an interpreted programming language. Similar to Python, but more for scripting. It uses an interpreter engine available in both C and C++. In addition, it allows calling exported C/C++ routines from within Lua code. This allows the game to ship its executable with a Lua interpreter, export essential C++ functions for rendering (or anything else), and then deliver events or changeable in-game logic purely though Lua script files during small updates. Without needing to recompile the entire game. Awesome.

Returning to the previous point, what was going on with that breakpoint behavior? The answer lies in how the Lua engine actually works. The Lua interpreter is basically a virtual machine that contains functions for interpreting different actions. It reminds me closely the workflow of obfuscation virtual machines. It may be hard to understand, so let’s use an example. The Lua engine holds all variables on a stack (in RAM). When a Lua script changes a variable’s value, it internally calls the `setglobal(name, value)` function, which performs the actual update.

So, back to our example with health variable. The entire mini-game is written in Lua. The health variable is just a Lua variable held on the stack. When the health value changes, the Lua engine executes a function that handles its modification. That’s why, when I tried to place a breakpoint at the piece of code that changes the health value, I ended up catching every variable modification inside the Lua engine, not just the health one.

Now that we understand what we are dealing with… How can we hack it? My solution was simple, place a conditional breakpoint and ignore any write attempt that targets our health address. And it worked.

Wow, now we can’t lose. Awesome, right? But wait, we still need to play for 30 minutes to beat the regional record. If we can change client-side values, why can’t we just change the score itself? That is what I thought, and gave it a try. And it worked.

![image.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/66a3036a1db0ca26.png)

I got myself to first place in the Europe regional rating. Pretty funny, isn’t it?

![image.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1a17b14a6e03970.png)

Obviously, changing the score to something absurd like a string of nines just screams “hey I have hacked that event”. So I didn’t last long before facing consequences, which we will get to next. But for me, it was all fun, I love hacking, that’s it. I believe that with a more realistic score, I could have lasted without any consequences. But where’s the fun in that, right?:D

## Consequences

I was number one in regional rating for two days, until the game moderators stepped in and removed me completely.

![image.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ccf26cdeb8d325bb.png)

My score remained the same, the only difference was that I no longer appeared on the leaderboard. Were those all the consequences of hacking the mini-game? Sadly, no.

After that removal, I was looking at my recent profile visits and found one suspicious account. It was the account of one of the game moderators. How did I know? This account was looking very suspicious, it had hidden some stats that you can’t normally hide. On top of that, the account had a cool-looking nickname, but you couldn’t find it by searching that nickname. His nickname didn’t contain any invisible symbols or anything like that. I don’t remember if this account was searchable by UID, but by nickname, you simply couldn’t find it, nothing showed up. A ghost account. Spooky.

Anyway, a couple of days later, something strange happened. They banned… my nickname. Yeah, you read that right, they banned not my account, but my nickname. I received an email saying my name was restricted. And on top of that, they blacklisted my nickname entirely. Even today, you will not find an account with the nickname “z33bra”, but you also can’t claim it. Their intentions are as unclear to me now as they were back then. It looks like they would rather hide the evidence than actually fix and improve their security. Tencent being Tencent. Priorities, right?

## Infinite Money Glitch

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fa54e2417ea02027.png)

The most interesting part of all this is that I was actually close to creating an infinite money glitch. It all hinged on the fact that after every attempt in this mini-game, you received a 50 BP reward. See where I’m going with this?

If I could find a flaw that allowed me to play this mini-game without a ticket, or find a way to get infinite tickets, I would be able to start it over and over again. Earning a 50 BP reward on every attempt. This may sound difficult to exploit, since each attempt requires at least 30 seconds of play. But I could simply dump the Lua script containing the mini-game logic, extract its API calls, and make it purely request-based. Without needing to actually play anything or do anything manually.

Why didn’t I try that? Because this realization hit me after the event had already closed, which is quite sad. For some reason, I didn’t get that idea back when I was exploiting the score system. I’m not pretty confident it was actually possible, but there was a chance. Unfortunately, now we can only speculate whether it was possible or not…

## End

As always, thanks for reading; I hope it was interesting to read:)

See you next time.
