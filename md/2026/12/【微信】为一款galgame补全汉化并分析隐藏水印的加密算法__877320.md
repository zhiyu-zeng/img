---
title: 【微信】为一款galgame补全汉化并分析隐藏水印的加密算法
source: https://mp.weixin.qq.com/s?__biz=MjM5Mjc3MDM2Mw==&mid=2651144998&idx=1&sn=fd125a0c58450d3b1ddbb9b2dabeee34&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T00:55:49+08:00
trace_id: 8ce79b1d-fd3d-4434-825e-974133d6948a
content_hash: 2d0fca65d534d9920ff4c308888c6956db814a34a6e3fa9081522104fec224b9
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·吾爱破解论坛（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81ee-a234-c8a4bcc4ee92
ioc: null
---

**开篇先叠个甲，因为本次题材特殊，故此贴仅讨论程序代码及算法分析，不提供相关资源。**

很显然，笔者不太能够接受这种不完全汉化的情况，于是笔者决定补全这段的汉化。  
**任务1：补全汉化**  
观察游戏汉化补丁，其由数个单独文件夹组成的套娃式结构，经过不断深入，可以发现该补丁为ue4ss模组文件。（打码为游戏名称目录，这里只做技术研讨不提供游戏名称，下同）  
  
进入mods模组文件夹，可以观察到数个文件夹和mods的配置文件。  
  
观察配置文件，在mods.txt中找到了汉化启用的标识，其实目录中的Chinese文件夹也很好的告诉了我们目标所在。  
  
从上到下依次点进文件观察，最终在extra_translations.lua文件中找到了疑似失效的汉化内容，经过和开屏图片内容比对，两者英语内容接近，可以认定这个文件中这一段正是游戏开屏内容的汉化文字。  
同时我们也搞清楚了为啥汉化会失效：游戏作者在某次更新中修改了这部分的英语内容，导致英语文字对不上，致使汉化找不到可供翻译的英文，自然也就无法显示中文了。  
  
知道了这个问题，那还有问题就是，英语内容太长了，先不说打着麻烦，错误率高，这中间的标点符号是否包含空格、游戏显示的文字换行是屏幕放不下了导致的换行还是输入换行符人为换行这些都是未知数。  
我们已经知道了游戏英文为明文，那么就好办了，直接使用逆向工具读取字符串即可，这里笔者使用游戏经典调试软件CheatEngine。  
打开游戏，再打开CheatEngine，挂载游戏进程（要注意的是，此游戏为虚幻4引擎，挂载游戏名称的应用程序是无效的，应挂载包含Win64-Shipping的进程）  
  
设置搜索内容为字符串，搜索内容中的前几个字“This game is a work”（相信应该这段话打错的概率微乎其微吧）。  
  
很容易就搜到了同样的内容，但是怎么显示全呢？只需要双击暂存这个地址后，双击地址栏中的类型，将长度改成最大9999即可  
  
确定后就能看到完整的内容了，因为是直接从游戏读取的，因此不用担心错误问题。  
  
复制这段内容，替换extra_translations.lua汉化文件中的英文字段，同时对中文字段进行修改，可以加入自己喜欢的一些内容，注意格式开头的\[ \[\[、结尾的\]\] \]和缩进格数等固定格式不要修改。  
  
保存文件后，重新安装汉化补丁。虽然说首页内容被完全汉化，但是问题又来了，在汉化的背后，又多出来了一行“XX帅汉化”的水印，明明我们没有在汉化中加这个内容啊，这个究竟是哪里来的呢？带着疑问，开启任务2。  
  
**任务2：寻找汉化水印并分析加密算法**  
继续在Chinese中剩下的几个文件中寻找线索。在main.lua和translations.lua中搜索“XX帅汉化”然而并没有搜索到相关内容，可以确定内容为加密内容。  
  
那应该怎么办呢，在搜索main.lua文件时，笔者注意到了开头变量定义了extra_translations.lua的内容，应该main.lua文件是包含全部汉化应用代码的源码文件。  
  

`local extra_translations = require("extra_translations")`

搜索重心应该放在main.lua文件上，继续往下看，一段可疑代码映入眼帘

  
  

```sql
local runtime_mark = string.char(
    233, 187, 145,
    229, 164, 167,
    229, 184, 133,
    230, 177, 137,
    229, 140, 150
)
local runtime_mark_check = 0
for index = 1, 
#runtime
_mark do
    runtime_mark_check = runtime_mark_check + index * runtime_mark:byte(index)
end
if runtime_mark_check ~= 21130 then
    print("[Chinese] Runtime validation failed.\n")
    return
end
local notice_guard = false
for source, translation in pairs(extra_translations) do
    if source:find("This game is a work of fiction intended for adult audiences", 1, true) then
        translation = translation .. "\n\n" .. runtime_mark
        notice_guard = translation:sub(-
#runtime
_mark) == runtime_mark
    end
    translations[source] = translation
end
if not notice_guard then
    print("[Chinese] Notice validation failed.\n")
    return
end
```

先不管是什么意思，将这段代码删掉，重新安装汉化补丁观察效果，发现游戏回到了最开始状态。

  
  
那么很显而易见的，这段代码正是问题所在，这里分为两种模式进行处理。  
**简单模式：修改代码去除水印，不需要分析算法，只需要简单的删除替换操作**  
通过观察代码可以得知，这个“XX帅汉化”加密后应该就是变量runtime_mark的值。阅读代码可以看到在补丁读取到extra_translations.lua文件内容后，将内容定义为extra_translations变量，随后对比文字开头是否符合游戏原版英文开头的“"This game is a work of fiction intended for adult audiences"字样，若符合则显示为变量extra_translations的内容，同时加入"\\n\\n"的换行符后，额外加入runtime_mark水印，即可实现开篇中的汉化内容后被莫名其妙的追加上相关文字的效果。  
值得注意的是，此段代码加入了校验，先用 #runtime \_mark获取字符串长度，然后用translation:sub(- #runtime \_mark)截取整段开篇内容的末尾字符串，并和runtime_mark进行比较，如果内容为runtime_mark则显示全部内容，否则拒绝加载汉化，相关代码如下：  

```sql
local notice_guard = false
for source, translation in pairs(extra_translations) do
    if source:find("This game is a work of fiction intended for adult audiences", 1, true) then
        translation = translation .. "\n\n" .. runtime_mark
        notice_guard = translation:sub(-
#runtime
_mark) == runtime_mark
    end
    translations[source] = translation
end
if not notice_guard then
    print("[Chinese] Notice validation failed.\n")
    return
end
```

若要去除水印，则只需删除.. "\\n\\n".. runtime_mark追加水印后将校验notice_guard设置为true即可去除。相关代码如下

  

```sql
local notice_guard = false
for source, translation in pairs(extra_translations) do
    if source:find("This game is a work of fiction intended for adult audiences", 1, true) then
        translation = translation
        notice_guard = true
    end
    translations[source] = translation
end
if not notice_guard then
    print("[Chinese] Notice validation failed.\n")
    return
end
```

修改后，重新安装补丁，汉化恢复正常。

  
  
**进阶模式：分析加密算法并自定义水印内容**  
既然已经知道了runtime_mark变量为水印”XX帅汉化”的内容，那么是怎么得到的呢？  
变量runtime_mark使用了string.char() 函数，通过十进制数字逐个构造字符，相关代码如下  

```cs
local runtime_mark = string.char(
    233, 187, 145,
    229, 164, 167,
    229, 184, 133,
    230, 177, 137,
    229, 140, 150
)
```

这就是为啥我们看不到这段文字，因为被拆成了 UTF-8 格式，使用工具验证一下，结果完全一致。

  
  
既然刚刚看到了代码会校验追加内容，那么这个水印本身有校验吗？答案是肯定的，代码如下：

```perl
local runtime_mark_check = 0
for index = 1, 
#runtime
_mark do
    runtime_mark_check = runtime_mark_check + index * runtime_mark:byte(index)
end
if runtime_mark_check ~= 21130 then
    print("[Chinese] Runtime validation failed.\n")
    return
end
```

这段代码的意思是，使用加权求和算法，以runtime_mark转换成UTF8的字节值乘以所在位置进行计算总和，相关公式如下：  
**c  
x=Σa×b  
a=1**  
解释：x=校验值。a=字节所在的位置，且从 1 开始。b=当前位置对应的 UTF-8 十进制字节值，c=字符串总字节数。  
以这个水印为例，计算结果如下：

最终结果21130，符合代码中runtime_mark_check值，证明算法正确。runtime_mark_check值定义及判断代码如下： `if runtime_mark_check ~= 21130 then` print("\[Chinese\] Runtime validation failed.\\n")     `return` `end`

如果我们想把追加内容变成“吾爱破解52”，则先修改runtime_mark值为：

得到校验值15772，将该数值替换原本值21130，最终代码如下：

```perl
local runtime_mark = string.char(
    229, 144, 190,
    231, 136, 177,
    231, 160, 180,
    232, 167, 163,
    53, 50
)
local runtime_mark_check = 0
for index = 1, 
#runtime
_mark do
    runtime_mark_check = runtime_mark_check + index * runtime_mark:byte(index)
end
if runtime_mark_check ~= 15772 then
    print("[Chinese] Runtime validation failed.\n")
    return
end
```

重新安装汉化补丁，成功生效

最后，我们将本次程序所用的算法进行总结，即可成功编写出keygen，用于和此类型有关的水印及动态校验码的生成。这里使用的是python进行编写，经测试一致，代码及效果如下：

```python
def encode_utf8(text: str) -> list[int]:
    return list(text.encode("utf-8"))
def calculate_checksum(byte_list: list[int]) -> int:
    return sum(index * byte for index, byte in enumerate(byte_list, start=1))
def main() -> None:
    print("=" * 48)
    print("       中文 UTF-8 编码及校验值生成工具")
    print("=" * 48)
    while True:
        try:
            text = input("请输入字符串（输入 exit 退出）：")
        except (EOFError, KeyboardInterrupt):
            print("程序已退出。")
            break
        if text.strip().lower() == "exit":
            print("程序已退出。")
            break
        if not text:
            print("输入不能为空，请重新输入。")
            continue
        byte_list = encode_utf8(text)
        checksum = calculate_checksum(byte_list)
        print("=" * 48)
        print("转换结果")
        print("=" * 48)
        print(f"原始字符串：{text}")
        print("UTF-8 十进制字节：")
        print(", ".join(map(str, byte_list)))
        print("加权校验值：")
        print(checksum)
        print("=" * 48)
if __name__ == "__main__":
    main()
```

以上仅供讨论软件攻防技巧学习使用，如有需要还请大家支持正版软件！

www.52pojie.cn

微信扫一扫  
使用小程序
