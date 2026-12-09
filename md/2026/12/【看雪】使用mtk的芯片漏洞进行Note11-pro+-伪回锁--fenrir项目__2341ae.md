---
title: 【看雪】使用mtk的芯片漏洞进行Note11 pro+ 伪回锁--fenrir项目
source: https://bbs.kanxue.com/thread-293836.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-09T18:50:29+08:00
trace_id: db3d8a2c-596e-4861-a54a-7be7884253d9
content_hash: 01126a37faa7aad138482d140babaf382d99e8d5aeb54dc8364400fac05a939f
status: synced
tags:
  - 看雪
  - Android逆向
  - 脱壳与加固
series: null
feed_source: 看雪·Android安全
ai_summary: Fenrir 项目通过 patch lk.img 的 bl2_ext 伪造 MTK 解锁状态，但作者实测直接刷入会变砖；可行方案是刷入不验证 lk 的特殊 preloader 固件来实现伪回锁。
ai_summary_style: key-points:weak
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43175244-d011-811c-96c5-ebcf2113c435
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> Fenrir 项目通过 patch lk.img 的 bl2_ext 伪造 MTK 解锁状态，但作者实测直接刷入会变砖；可行方案是刷入不验证 lk 的特殊 preloader 固件来实现伪回锁。
> 
> - **项目效果：** 解锁机隐藏 BL 解锁状态，证书与开机界面均显示未锁，实现所谓"三绿"，无需伪造 TEE 证书。
> - **原方案争议：** 作者质疑 bl2_ext 位于 lk.img 内、lk 本身应先验签，直接 patch lk 会导致黑屏且无法进 bootloader，只能靠 preloader 级刷写救砖。
> - **可行路径：** preloader 是 lk 的下层验证者，刷入不验 lk 的 preloader 即可加载任意 lk；命令为 `fastboot flash preloader1/preloader2 preloader_xaga.bin`。
> - **适配对象：** 配套 ROM 为 xaga_images_OS2.0.12.0.ULOCNXM_14.0，机型为 Redmi Note 11T Pro+（多型号需自行验证）。
> - **原理要点：** 小米 BL 锁本质是 lk 传给 TEE/Android 的软件标志位，篡改 lk 即可欺骗；MTK 刷写受 SLA 证书与 DAA 代理认证限制，SBC 负责启动链固件安全。
> - **分析技巧：** preloader 为裸机固件，需先从 MTK_BLOADER_INFO 头解析出加载地址（如 0x2000f10）再放入 IDA，字符引用可追踪方为正确。

## 前言

年初的时候,跟一位朋友学习取证的相关的技术,他偶然将把这个项目发给我了,我看了一回发现跟他说的某一些信息不吻合,后来他发现发错项目了.但是根据我的技术直觉,我觉得这个技术很不简单,然后我开始研究整个项目,我发现还是有不少信息的,但是都是在刷机圈子中,看雪上这部分资料较少

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a19e14401fce5b51.webp)

## 项目介绍

### 项目地址

https://github.com/R0rt1z2/fenrir

### 具体作用

在解锁的手机上隐藏BL锁的解锁状态,同时证书也会显示未解锁,开启启动的时候,显示的也是未解锁状态的界面,手机可以三绿.  
它不需要安装伪造的tee证书这些,本身就是隐藏的

### 项目原理

联发科的Boot Chain 有一个bl2_ext组件,这个组件位于lk.img中,当bl解锁的时候,系统会跳过对于bl2_ext 组件的验证,所以bl解锁的手机可以篡改这个bl2_ext组件,同时这个bl2_ext2组件,会将一些关键信息传输到后续的启动组件中,比如解锁状态,验证状态.所以可以在bl2_ext组件对这些都进行更改,实现硬件级别的解锁欺骗

正常的Boot Chain

```

  The "iframe" tag is not supported by your browser.
```

被攻破的Boot Chain

```

  The "iframe" tag is not supported by your browser.
```

具体操作就是在已经解锁的手机上,刷入经过patch的对应的手机的lk.img 分区,这个bl2_ext 位于lk.img这个镜像中，

### 项目的问题

按照这个项目中的描述,只要符合这个项目描述的某些手机,按照这个项目的逻辑操作,就可以达到这个效果,但是事实是,我用的note pro11 T pro+,当场给我干成砖,后来我花钱救砖的

### 注意事项

所以,如果你不是对这个刷机,解锁,救砖,很有研究,那就不要乱玩这个项目,因为真的可能变成砖,也不要听ai tm的瞎jb说,这个部分内容较少，ai的数据不准确，尤其是具体到某一个点

### 问题的分析

我从看到这个项目以后,我一直有一个疑问,我觉得这个项目太大胆了,又觉得有些荒诞和搞笑,一个最简单的问题就是,lk.img 也是启动引导的一部分啊,怎么可能不验证,而且按照正常的思路来说,一个需要去验证可信度的执行固件,怎么可能设计成先执行,在验证,所以,这个lk.img,理论上应该是先验证的,而这个bl2_ext 是在lk.img 中,直接patch lk可能吗?最后果然出问题了,而问题正是在这里.按照他这个项目的逻辑，在手机解锁以后，我patch使用这个项目patch了对应的lk固件，结果变砖了。

### 解决方案

偶然在酷安上看到很多三绿的方案,还有什么伪回锁,还有b站一些up发的,然后我发散了一下,我发现就是这东西,经过多轮的分析和资料整合,我找到了关键点,就是如何让lk不验证的加载,他的关键在于preoloader固件，preoloader是lk的底层,负责验证lk的,而有一些别人发的preoloader,是不验证lk的,或者说是在解锁的情况下不验证lk，我不知道是哪里来的,但是确实可用,

-   preoloader.bin 文件  
    https://github.com/Thehepta/HeptaManual/releases/tag/xage_preloader
    
-   刷入方式  
    fastboot flash preloader1 preloader_xaga.bin  
    fastboot flash preloader2 preloader_xaga.bin
    
-   配套rom  
    xaga_images_OS2.0.12.0.ULOCNXM_14.0
    
-   手机  
    Redmi Note 11T Pro+，有多款型号，有些可能需要你自己去寻找和验证
    

### 反思(必看)

我看过b战 和酷安上不少博客,确实有新的野路子出来,但是又感觉驴唇不对马嘴,有些地方有明显的错误,但是最后给你一个正确的结论  
我从不认为别人是傻子,我觉得更可能是某些关键的信息其实没有放出来,或者本身的环境就不对,也可能就是要你去花钱刷机救砖的,请谨慎仔细的判断

## 下面是一些技术原理,如果只关心成果的,看到这里就可以了

## 一些你需要知道你知识

### mtk芯片启动链和刷机的关系

这个是官方线刷的脚本,这其中有很多镜像,这有有些我也不知道干嘛的。

```python
fastboot $* flash preloader1       ${SCRIPT_PATH}/images/preloader_xaga.bin || handle_error flash preloader1 error
fastboot $* flash preloader2       ${SCRIPT_PATH}/images/preloader_xaga.bin || handle_error flash preloader2 error
fastboot $* flash vbmeta_ab        ${SCRIPT_PATH}/images/vbmeta.img         || handle_error flash vbmeta_ab error
fastboot $* flash vbmeta_system_ab ${SCRIPT_PATH}/images/vbmeta_system.img  || handle_error flash vbmeta_system_ab error
fastboot $* flash vbmeta_vendor_ab ${SCRIPT_PATH}/images/vbmeta_vendor.img  || handle_error flash vbmeta_vendor_ab error
fastboot $* flash md1img_ab        ${SCRIPT_PATH}/images/md1img.img         || handle_error flash md1img_ab error
fastboot $* flash spmfw_ab         ${SCRIPT_PATH}/images/spmfw.img          || handle_error flash spmfw_ab error
fastboot $* flash mcf_ota_ab       ${SCRIPT_PATH}/images/mcf_ota.img        || handle_error flash mcf_ota_ab error
fastboot $* flash audio_dsp_ab     ${SCRIPT_PATH}/images/audio_dsp.img      || handle_error flash audio_dsp_ab error
fastboot $* flash pi_img_ab        ${SCRIPT_PATH}/images/pi_img.img         || handle_error flash pi_img_ab error
fastboot $* flash dpm_ab           ${SCRIPT_PATH}/images/dpm.img            || handle_error flash dpm_ab error
fastboot $* flash scp_ab           ${SCRIPT_PATH}/images/scp.img            || handle_error flash scp_ab error
fastboot $* flash ccu_ab           ${SCRIPT_PATH}/images/ccu.img            || handle_error flash ccu_ab error
fastboot $* flash vcp_ab           ${SCRIPT_PATH}/images/vcp.img            || handle_error flash vcp_ab error
fastboot $* flash sspm_ab          ${SCRIPT_PATH}/images/sspm.img           || handle_error flash sspm_ab error
fastboot $* flash mcupm_ab         ${SCRIPT_PATH}/images/mcupm.img          || handle_error flash mcupm_ab error
fastboot $* flash gpueb_ab         ${SCRIPT_PATH}/images/gpueb.img          || handle_error flash gpueb_ab error
fastboot $* flash apusys_ab        ${SCRIPT_PATH}/images/apusys.img         || handle_error flash apusys_ab error
fastboot $* flash mvpu_algo_ab     ${SCRIPT_PATH}/images/mvpu_algo.img      || handle_error flash mvpu_algo_ab error
fastboot $* flash gz_ab            ${SCRIPT_PATH}/images/gz.img             || handle_error flash gz_ab error
fastboot $* flash lk_ab            ${SCRIPT_PATH}/images/lk.img             || handle_error flash lk_ab error
fastboot $* flash boot_ab          ${SCRIPT_PATH}/images/boot.img           || handle_error flash boot_ab error
........
........
```

#### preloader

preloader 就是启动链的第一个启动的镜像,启动preloader的是brom,可以看前面的流程图,而preloader1 和preloader2 就是 preloader(ai告诉我他们是ab分区的产物),有很多手机强制解锁的方案基本都是这地方出问题了,他具备最底层对核心的芯片级刷写方案的。

#### LK

镜像中的lk_ab,这个是ab分区的,指的其实就是lk进行,它也叫little linux,preloader执行完了,就会去执行他。

在刷写的时候,我们只需要刷新一个lk.img就可以了。lk中还包含，tee镜像,bl2_ext镜像,还有一些别的。

fastboot 协议,以及手机bootloader,其实都是lk来进行来支持的,如果lk刷写出问题,或者刷写的lk镜像过不了签名验证,那么就会黑屏,无法进入bootloader,这个时候,只能进行preloader 级别的刷写来救砖。

### 厂商和解锁刷机

手机解锁，其实有两种方式，只不过我们接触的比较多的往往是bl解锁，因为这个比较通用，而且开放给大众，还有一种是芯片级别的解锁，这种方式往往不开放给大众。他的原理其实就是一种数据写入的限制，只要解开这些写入限制都算解锁，而我说的这两种限制其实是通过解锁方式和厂商进行区分的

-   底层芯片刷写解锁：手机的读写以及限制其实本身还是芯片硬件，所以只要这部分可以读写就行了，所以芯片厂商在这个方面进行了防御，有很多的项目，利用各种芯片漏洞强行解锁。对应的就是这个，他们对应的固件是brom 和 preloader
-   BL解锁：ome厂商像小米这种,是从soc厂商购买的,他们是在芯片厂商之上又加入了一套他们自己的bl锁,这部分的开发逻辑主要位于lk.img中.他们的解锁是本身提供给大众的可选功能。

### 对应的解锁工具

-   小米公司提供解锁工具，属于oem厂商提供
-   google 手机可以直接fastboot解锁，他们和小米的差别其实就是没有进行线上关联和检测而已。本质解锁逻辑一样
-   spflash,联发科芯片级别解锁工具，这个工具是联发科官方的工具，有点像给一些开发者，或者买他们芯片的人用的，芯片厂商方案
-   mtkclient,开源的，类似于spflash 的工具,同时具备的芯片漏洞攻击利用的能力，就是利用漏洞放大刷写能力，因为spflash刷写会有安全限制，他其实是芯片厂商的解锁方案
-   像高通这种厂商也是有自己单独的芯片级别的刷写工具,以及对应的攻击相关工作

### mtk刷写模式

-   borm刷写：brom提供的刷写模式,比如spflash 一定可以使用这个模式刷写,但是因为有一些验证,必须刷入官方正版镜像,同时必须需要证书,这个有sla的
-   preloader刷写：这个模式好像是一个调试模式,但是有些开启的preoloader文件泄漏出来了,他会开启一个vcom接口,让你可以直接使用spflash刷写,绕过sla,可能是一个debug模式，目前被禁

### splfash 和 SLA以及证书

sla又叫串行链路认证，使用spflash 刷机的时候,经常需要你选择一个证书，比如 auth_sv6.auth,auth_sv5.auth,目前好像是v6 了,v5好像没有sla ，忘记了，这个证书就是用来进行sla认证的  
sla主要用来进行刷机权限的限制,也就是说,不是所有人都有芯片级别的刷机权限的,你刷的时候,必须有这个证书,brom才让你刷写  
另外，SLA在国内被人处理了,具体我没研究具体怎么做的,但是如果你想用这种方式救砖,直接去买认证好了,证书好像买不到了,具体啥情况我不是行业内的人不清楚。  
买的时候一定要问清楚要怎么搞,尤其是你没有搞过，一定要问清楚。或者你可以先清楚你自己手机需不需要SLA,有ai这个事情不是很难

### DDA

DAA 又叫下载代理认证，正常启动不会触发这个逻辑的，只有当我们使用芯片级别刷写的时候，比如使用spflash 进行brom刷的时候，首先需要同一个签名的DA文件，进行下载代理。有过这方面的漏洞，也能强行解锁后者刷机。

### SBC

这个又叫 安全启动控制 SBC (Secure Boot Control)，DAA 和SLA 是用来限制刷机的，而SBC是确保启动链路的固件是安全的

### BL解锁导致 tee 方面出问题

-   表现形式  
    手机bl解锁以后,很多的银行,刷脸,支付,等等可能都会出现问题,比如,提示你有风险,或者是直接闪退,
-   原因  
    主要问题是在bl解锁以后,tee状态发生改变
    -   第一种是tee显示已解锁:硬件密钥认证还是可用的
    -   第二种是tee硬件密钥直接不可用了,这个主要是软件层面出问题
    -   第三种是tee 硬件熔断,比如三星手机,一旦发生硬件熔断是不可逆的

国内的手机主要是第一种和第二中,比如小米手机,新的澎湃系统当解锁以后tee不可用,跟发生了硬件熔断一样,但是其实是软件处理的,只有在恢复BL锁以后,tee才会恢复正常

-   rpk 密钥认证目前没有研究

### 为什么可以从硬件层面隐藏bl锁

这部分的代码我没有具体分析,从结果来看,小米的bl锁属于软件bl锁,是一个软件标志位,在启动lk的会将这个软件标志位传入tee 和android 中，所以我们可以通过篡改lk镜像,达到修改传入tee 和android中解锁标志位的能力  
高通的手机应该也可以这样,比如前段时间的gbl漏洞,因为没有对应型号的这个手机,这个方面目前没有研究了。但是其实这些不是关键问题，关键问题在于安全启动链被攻击，而且解锁本身是一个软件的标示，没有独立的二次验证能力，只能依赖安全启动传入。  
这些其实懂得人都懂，不必我废话。

### 关于preloader 的分析

这个二进制文件是一个固件二进制，是一个裸机文件，直接扔到ida中，有些信息是无法解析的，所以你需要一个偏移  
https://bbs.kanxue.com/thread-289860.htm 这里有可博客，可以看下他的分析，具体我不多少了，我说一下，如何寻找偏移。虽然没有偏移也可能分析出来，甚至分析出偏移来但是往往这些要费些力气的。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/65ac8d9679e8616b.webp)
  
这个程序的偏移地址是0x2000f10，这个程序是通过preloader 的二进制固件的某些特定格式分析出来的

可以看解析工具的解析，这是我根据网上的一些资料写了一个解析的工具，但是这解析出来的内容其实是比较少的，有些可能是某些的格式还未开源或者泄露，解析会出问题。  
在这些解析中，有一个偏移gfh_info load_addr:0x2000f10，这个就是他加载的地址,  
这部分网上资料还是有的，可以看MTK_BLOADER_INFO

```python
Found MTK_BLOADER_INFO header at offset 0x796DC!
gfh_info sig_length:0x66c
gfh_info load_addr:0x2000f10
gfh_info jump_offset:0xf0
Found AND_ROMINFO_v header at offset 0x31C!
rom_emi_dev2_ptr mt6895
rom_emi_dev3_ptr aris
m_identifier:MTK_BLOADER_INFO_v51
m_filename:preloader_aristotle.bin
m_version:V116
m_chksum_seed:0x33448822
m_start_addr:0x700090
m_bin_identifier:MTK_BIN
m_num_emi_settings:0x9
MTK_BLOADER_INFO_v51 : 0 start
MTK_BLOADER_INFO_v51 : 1 start
MTK_BLOADER_INFO_v51 : 2 start
MTK_BLOADER_INFO_v51 : 3 start
MTK_BLOADER_INFO_v51 : 4 start
MTK_BLOADER_INFO_v51 : 5 start
MTK_BLOADER_INFO_v51 : 6 start
MTK_BLOADER_INFO_v51 : 7 start
MTK_BLOADER_INFO_v51 : 8 start
```

如果你的加载地址是正确的，最显著的特征就是ida中的字符引用是可以追踪的，反之如果有问题，那么是无法追踪的。

ida分析的代码和源码是基本一直的  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e335cefb27b4345.webp)

```c
#ifdef MTK_SECURITY_SW_SUPPORT
    /* get security policy of current partition */
    pal_log_err("[%s] partition name = %s\n", MOD, cur_part_name);
    sec_policy_idx = get_policy_entry_idx(cur_part_name);
    img_auth_required = get_vfy_policy(sec_policy_idx);
    pal_log_err("[%s] img_auth_required = %x\n", MOD, img_auth_required);
#endif

    /* retrieve partition header. */
    if (blkdev_read(bdev, src, sizeof(img_hdr_t), (u8*)hdr, part->part_id) != 0) {
        return -1;
    }

    ret = get_part_info((u8 *)part_hdr, &maddr, &dsize, &mode, 1);
    if (ret) {
        pal_log_err("[%s] image doesn't exist\n", MOD);
        return ret;
    }
```

## 最后

在这方面研究不多，想挖这方面的漏洞，不知道有没有大佬带我一下  
preloader 是从酷安上找到的，但是博客找不到了，没法放连接了，望大佬见谅
