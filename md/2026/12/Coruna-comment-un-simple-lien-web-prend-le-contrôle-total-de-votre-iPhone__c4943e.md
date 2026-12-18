---
title: "Coruna : comment un simple lien web prend le contrôle total de votre iPhone"
source: https://matteyeux.com/posts/2026-03-06-coruna/
source_host: matteyeux.com
clip_date: 2026-12-18T10:53:44+08:00
trace_id: ec386e18-4d4e-431d-9334-0a391666df9a
content_hash: 6243243526ed9d85c6e168ae2ec1199db3f65479cbd9667abcbeaac11c8aa1e6
status: synced
tags:
  - iOS逆向
  - 漏洞分析
series: null
feed_source: matteyeux·iOS/macOS安全研究
ai_summary: "**TL;DR：** Google 披露的 Coruna 是一套通过访问恶意网页远程攻陷大量 iOS 版本的漏洞利用套件；本文从越狱机上 dump 出 implant，拆解了 WebKit 到内核的完整链条。"
ai_summary_style: key-points
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 43a75244-d011-8137-bf50-ea4d189e43b5
ioc:
  cves:
    - CVE-2024-23222
  cwes: []
  hashes: []
  domains:
    - yvgy29glwf72qnl.xyz
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** Google 披露的 Coruna 是一套通过访问恶意网页远程攻陷大量 iOS 版本的漏洞利用套件；本文从越狱机上 dump 出 implant，拆解了 WebKit 到内核的完整链条。
> 
> - **抓包与取件：** 在越狱的 iPhone X（iOS 16.6）上用 mitmproxy 观察 Safari 加载多个 JS，C2 请求带 User-Agent `PowerManagement configd plugin/161.0.0` 伪装系统组件，且域名已下线；LLDB 附加 `powerd` 在 HTTP 函数下断点，栈上出现魔数 `0xfeedfacf` 即内存中的 Mach-O，可 dump 出 implant 与内核 exploit。
> - **WebKit 阶段：** `group.html` 的混淆加载器按 UA 识别机型、WebKit 版本与 PAC(ARM64e)，从 5 种变体中下载对应的 JSC exploit（CVE-2024-23222 类型混淆）；循环约 10 万次调用 WASM 函数触发 JIT spraying 得到 RWX 区，随后下载以 `0xf00dbeef` 为头的加密配置与 payload。
> - **Shellcode 即迷你 dyld：** 自实现 `load_macho` / `lookup_symbols` / `unload_macho`、系统调用包装，用 `sigaction` 捕获 SIGSEGV（0x1337/0x1338/1339）配合 32KB 匿名 mmap 区重打补丁，避免 JIT/GC 崩溃；支持 PAC 与 `objc_map_images`。
> - **内核利用：** 先做反 VM 与指纹检查（`corelliumd`、序列号 `CORELLIUM`、`hw.model`、开发者/安全研究模式、XNU 版本）；借 IOSurface 泄露内核地址并破坏内部指针，调用 IOKit 选择子 0x10/0x21/0x33 获得内核读写；用 GPU 命令写入 CPU 不可访问的物理内存绕过 PPL，再 patch AMFI 的 `developer_mode_status` 与 `allows_security_research`。
> - **后渗透与观察：** 注入 entitlements 以 `task_for_pid` 拿任意进程 task port、操作 APFS 快照，以 `host_get_special_port` 保留特权通信通道；与 WebKit 部分高度混淆相反，内核 exploit 几乎未混淆，用 LIEF 可恢复符号（508 个），作者测试的多个机型与版本均无崩溃。

Récemment, Google a levé le voile sur [Coruna](https://cloud.google.com/blog/topics/threat-intelligence/coruna-powerful-ios-exploit-kit), un kit d’exploitation sophistiqué visant les iPhone à travers une vaste gamme de versions d’iOS. Cette campagne d’attaque s’appuie sur des chaînes d’exploits pour compromettre les appareils à distance simplement via la visite de sites web piégés.

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4109e3447a88d2cd.svg)

Dans ce billet, je vous propose une vue d’ensemble, accessible mais technique, de l’envers du décor: comment dumper les implants directement depuis un iPhone compromis, décortiquer l’exploit WebKit, analyser le shellcode loader et plonger dans le kernel exploit.

L’objectif: dévoiler étape par étape les grandes lignes de cette chaîne d’attaque, sans prétendre à l’exhaustivité, mais en offrant un aperçu concret des méthodes employées par Coruna pour prendre le contrôle d’un appareil Apple.

Voici un aperçu de la chaîne côté userland, de Safari jusqu’à l’exécution du kernel exploit dont on va parler.

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42749d3cf67e7e74.svg)

## Une infrastructure toujours active

L’article de Google inclut des indicateurs de compromission (IOC) permettant d’identifier si un système a été touché par l’attaque.

Dans ce cas précis, Google a publié la liste des sites web utilisés dans la campagne, à partir desquels les appareils pouvaient être compromis.

En analysant ces domaines et en les testant depuis un VPS, il apparaît que certains d’entre eux sont encore accessibles.

*Requête CURL vers l’un des serveurs hébergeant le kit d’exploitation*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/607cea6aa5ffddc8.png)

### Récupération de la chaîne d’exploits

Pour récupérer la chaîne d’exploit, j’utilise un iPhone X jailbreaké sous iOS 16.6. Cela me permet d’obtenir un shell root ainsi qu’un accès à un debugger.

J’en ai également profité pour utiliser [mitmproxy](https://www.mitmproxy.org/) afin d’intercepter les requêtes HTTP envoyées au serveur en question. En se connectant au site web depuis Safari avec le trafic passant par le proxy, on observe que plusieurs fichiers JavaScript sont téléchargés.

Ensuite, des requêtes sont envoyées en boucle vers des serveurs de commande et de contrôle (C2) avec des noms de domaines tels que `yvgy29glwf72qnl[.]xyz/details/show[.]html`. Cependant, ces requêtes n’aboutissent pas car les serveurs sont tous indisponibles, le nom de domaine n’existe plus.

À ce stade, l’iPhone vient d’être infecté.

*Fenêtre MITM pour visualiser les requêtes HTTP*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5ad662bf160f40a7.png)

Les requêtes envoyées vers le serveur C2 utilisent le User-Agent `PowerManagement%20configd%20plugin/161.0.0`, ce qui suggère que le trafic tente d’imiter un composant système lié à la gestion de l’énergie.

*Détail de la requête HTTP vers le C2*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e6fcc69f306a85c9.png)

D’après l’article de Google, on sait que du code est exécuté dans le démon `powerd`. Depuis la console, on observe que ce daemon tente d’établir des connexions vers Internet. Probablement vers le C2 qui n’est plus accessible.

*Console pour analyser les logs de `powerd`*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2434b8514d3b168a.png)

En attachant `powerd` à un debugger, il est possible de placer des breakpoints sur les fonctions effectuant les requêtes HTTP afin de tenter de récupérer l’implant responsable des communications avec le serveur C2.

Pour faire simple, on place un breakpoint sur toutes les fonctions HTTP. Ci-dessous on peut voir qu’on a déclenché le breakpoint sur `CFURLRequestSetHTTPRequestMethod`.

Avec la commande `bt`, la stack révèle des adresses appartenant à une région mémoire inconnue. En inspectant la région, on voit bien la *magic value* `0xfeedfacf`, indiquant la présence d’un binaire Mach-O chargé directement en mémoire.

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5f947f21efdca89f.png)

  
*Commandes LLDB pour récuperer l’implant*

Il ne reste plus qu’à dumper la mémoire pour récupérer l’implant, même si dans cet article on ne l’analyse pas.

Je sais aussi d’après Google, que le kernel exploit qui permet ensuite d’élever les privileges et d’écrire dans la mémoire du noyau est présent dans la mémoire de `powerd`.

En attachant de nouveau le démon `powerd` au débogueur, on observe la création de nombreux threads. En les inspectant, un peu au hasard je dois l’admettre, on finit par trouver le début d’un fichier Mach‑O, identifiable par sa valeur magique `feedfacf`.

*Recherche de l’exploit dans LLDB*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e906bec0de205cb.png)

On peut dumper la mémoire à l’adresse où se trouve le mach-o: `0x102b94000`.

```
(lldb) memory read --force --binary --outfile /tmp/dump.bin -s1 -c 0x200000 0x102b94000
2097152 bytes written to '/tmp/dump.bin'
```

On se retrouve bien avec un Mach-O:

```
dump.bin: Mach-O 64-bit dynamically linked shared library arm64
```

### Analyse webkit

La chaîne d’exploitation commence par la page `group.html`, qui embarque un chargeur de modules JavaScript obfusqué et deux modules pour tout ce qui est lié à la mémoire et à l’identification de l’appareil cible.

Après avoir identifié le modèle d’appareil, la version de WebKit et la présence ou non de [PAC](https://learn.arm.com/learning-paths/servers-and-cloud-computing/pac/pac/) (ARM64e) à l’aide du User-Agent, le chargeur télécharge depuis le serveur un exploit WebKit/JSC spécifique à la cible (d’après Google, il y a 5 variantes disponibles).

L’exploit chargé va permettre d’avoir des primitives de lecture et écriture dans la mémoire du processus de Webkit `com.apple.Webkit.WebContent` à l’aide d’une confusion de types (CVE-2024-23222).

Le code va exécuter 100 000 fois une fonction WASM pour forcer le compilateur JIT à produire du code natif et abuser d’une confusion de types.

```javascript
for (let i = 0; i < (1316243308 ^ 1316340172); i++) try {
    I()
} catch (i) {}
```

Cette boucle force le compilateur JIT à produire du code natif dans une zone mémoire RWX, technique connue sous le nom de JIT spraying.

Après avoir bypass ASLR, escape la sandbox et contourné l’authentification de pointeurs, l’exploit créé une zone mémoire `RWX` pour y charger un Mach-O.

Le fichier est ensuite exécuté pour communiquer avec le code JavaScript qui va télécharger une configuration et le payload principal, tous deux chiffrés. Le payload est un fichier binaire avec un header `f00dbeef` (little-endian) listant le reste des payloads à télécharger.

```yaml
00000000: efbe 0df0 0100 0000 0000 0700 0300 0000  ................
00000010: 1800 0000 7808 0000 7856 3412 0300 0000  ....x...xV4.....
00000020: 2e2f 0000 0000 0000 0000 0000 0000 0000  ./..............
...
00000110: 0000 0000 0000 0000 0000 0000 0000 0000  ................
00000120: 1300 0000 0000 30f2 6c68 2a65 deb7 cf02  ......0.lh*e....
00000130: 0dd6 40d1 30a2 a73e 9442 ccdd c441 520c  ..@.0..>.B...AR.
00000140: 9516 20a4 1426 05ad 3438 3030 3034 3836  .. ..&..48000486
00000150: 3538 3436 3366 3937 3165 3735 3266 6639  58463f971e752ff9
00000160: 3363 3137 3637 6539 6165 3766 3334 3331  3c1767e9ae7f3431
00000170: 2e6d 696e 2e6a 7300 0000 0000 0000 0000  .min.js.........
00000180: 0000 0000 0000 0000 0000 30f3 230d daa3  ..........0.#...
00000190: 80a7 899e 52be 22cc 926a 4b76 0930 3e14  ....R."..jKv.0>.
000001a0: c3ed 55d5 9049 d3b2 0ee1 2974 6234 3432  ..U..I....)tb442
000001b0: 6162 3131 3362 3832 3966 6638 6337 6266  ab113b829ff8c7bf
000001c0: 3334 6166 6134 6432 6439 3937 3838 3966  34afa4d2d997889f
000001d0: 3330 3866 2e6d 696e 2e6a 7300 0000 0000  308f.min.js.....
000001e0: 0000 0000 0000 0000 0000 0000 0000
...
```

Chaque payload est ensuite téléchargé depuis le même serveur. L’un des binaires, un shellcode ARM64 est d’abord chargé en mémoire, puis il sera chargé d’exécuter les autres modules Mach-O.

### Shellcode

Le rôle du shellcode est de bootstrap la chaîne de chargement de l’implant. Il reçoit une dylib (bibliothèque dynamique), la charge en mémoire, résout les symboles, applique les relocalisations, puis appelle les constructeurs, le tout sans utiliser dyld (le linker dynamique d’Apple).

Le point d’entrée ci-dessous reçoit depuis le code JavaScript une structure qui correspond au contexte pour préparer le mach-o à charger.

```c
void _start(context* ctx)
{
    ctx->load_macho    = load_macho      // offset +0x30
    ctx->lookup_symbol = lookup_symbols // offset +0x38
    ctx->unload_macho  = unload_macho    // offset +0x130
}
```

Le loader embarque aussi quelques wrappers pour des syscalls, pour éviter d’utiliser la libC.

De plus il semble qu’il tente de corriger l’instabilité laissée dans le processus JavaScriptCore après l’exploitation. Ça permet d’éviter que le garbage collector ou le compilateur JIT ne modifie ou tente d’accéder aux zones mémoires altérées et donc de crasher le processus.

Si le processus crash, ça veut dire que l’ensemble de la chaine d’exploitation est finie et cela peut aussi générer un crashlog.

Donc d’abord il va installer un *signal handler* pour le signal `SIGSEGV` via `sigaction`. Ce handler va permettre de justement reappliquer les patches après modification des zones mémoires corrompues. Ensuite en fonction du signal reçu (0x1337/0x1338/1339), le handler peut réappliquer ces corrections si les pages de mémoire sont modifiées.

Le tout fonctionne sans modifier directement les pages signées de JavaScriptCore, mais en s’appuyant sur une zone mémoire anonyme de 32 Ko allouée avec mmap: `mmap(0, 0x8000, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANON, 0, 0);`.

En résumé, ce shellcode est bien plus qu’un simple loader: c’est un mini dyld, capable de charger des Mach-O en mémoire avec aussi le support de PAC et du support de classes ObjC via `objc_map_images`.

Mais sa particularité la plus intéressante réside dans sa capacité à stabiliser le processus **WebContent** après exploitation en patchant les pages de code pour éviter tout crash. On est sur une chaine d’exploitation remarquablement soignée, conçue pour durer dans un processus compromis sans laisser de traces.

### Kernel exploit

Passons à l’analyse du kernel exploit qu’on a dumpé via LLDB. Voici le détail de la chaîne côté kernel:

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8dc3e036656c058a.svg)

Par défaut j’utilise la vue “Triage Summary” de Binary Ninja pour avoir un aperçu du binaire que je reverse. On peut voir qu’on a très peu d’informations et aucun symboles. Tout comme le shellcode, sauf que là c’est un fichier Mach-O, on devrait pouvoir avoir plus d’infos.

*Binary Ninja: vue de triage*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d6715ec308f1774.png)

En fait, vu que c’est un dump en mémoire il y a une difference d’offsets par rapport au fichier sur disque. Mais les strings liées aux symboles importés sont bel et bien présentes dans le binaire.

A l’aide du module Python [LIEF](https://lief.re/) on peut recuperer la liste et re-symboliser le binaire pour avoir une meilleure lisibilité dans Binary Ninja. J’ai écrit un [petit script](https://github.com/matteyeux/coruna/blob/main/kernel_exploit/symbolicate.py) qui permet de corriger ce souci.

```yaml
$ uv run symbolicate.py
resolved 508 symbols from indirect table
__LINKEDIT fileoff :  0x4c000
LC_DYLD_CHAINED_FIXUPS: dataoff :  0x4c000
LC_DYLD_EXPORTS_TRIE: dataoff :  0x4d6a0
LC_SYMTAB: symoff :  0x4daf0, stroff :  0x4f390
LC_DYSYMTAB: indirectsymoff :  0x4eba0
LC_DATA_CODE: dataoff :  0x4daf0
508 symbols
saved to dump_symbolicated.bin
```

Rechargeons le nouveau binaire dans Binary Ninja et voilà! La table d’import est visible et cela rend le reverse plus simple.

*Binary Ninja: vue de triage avec les imports*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f57ef3e25608e586.png)

#### Analyse

Avant de tenter quoi que ce soit, l’exploit effectue plusieurs vérifications anti‑VM ainsi que du fingerprinting de l’appareil:

-   Vérification de la la présence de `/usr/libexec/corelliumd` et que le numéro de série de l’appareil n’est pas “CORELLIUM”. Si c’est le cas, cela signifie que l’exploit tourne sur une VM, l’exploit va donc abandonner.
-   Check du `hw.model` via sysctl pour identifier le matériel.
-   Vérification des modes dévelopeur et “security research”, sûrement pour detecter un [Security Research Device](https://security.apple.com/research-device/).
-   Analyse la chaîne de version du noyau XNU pour gérer des offsets ou gadgets spécifiques à la version.

*Binary Ninja: check de Corellium*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f0edb6546a783c8e.png)

Ensuite l’exploit doit avant tout récupérer des primitives de lecture et d’écriture dans la mémoire du noyau.

Pour cela il va abuser du sous-système IOSurface en créant un objet `IOSurface` dont l’adresse noyau est *leakée* dans la réponse d’IOConnectCallMethod.

À partir de cette adresse, il corrompt des pointeurs internes de l’objet en question, puis déclenche des sélecteurs IOKit (0x10, 0x21, 0x33) via `IOConnectCallMethod` pour forcer le noyau à déréférencer les pointeurs corrompus, permettant ainsi d’avoir nos primitives de lecture et d’écriture dans le noyau.

Ensuite, pour s’attaquer à la partie de la signature de code gérée par AMFI, l’exploit doit contourner une protection appelée **Page Protection Layer (PPL)**.

PPL est un mécanisme de sécurité du kernel qui empêche la modification directe de certaines pages mémoire critiques, notamment celles liées aux politiques de signature de code. Même avec l’exécution de code dans le kernel, ces pages restent protégées et ne peuvent normalement être modifiées que par un service interne de ce système.

Sans entrer dans les détails (car ce bypass mérite un article à lui seul), il utilise des commandes spéciales du GPU pour écrire directement dans une zone de mémoire physique où le CPU n’a pas accès. Et va ensuite remapper la mémoire pour que le CPU puisse la lire sans pour autant la modifier.

Suite à ça, l’exploit patch en mémoire AMFI afin d’activer le **Developer Mode** via le flag `developer_mode_status`, ainsi que le mode **Security Research** via le flag `allows_security_research`.

Avec ces mécanismes activés, il devient possible d’exécuter du code non signé et d’injecter des bibliothèques dynamiques dans les processus du système, ce qui peut ensuite être utilisé pour déployer l’implant final.

*Binary Ninja: Activation des flags via AFMI*

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/308b7a40e2e91934.png)

#### Post-exploitation

Une fois les primitives **kernel R/W** obtenues et les protections d’AMFI contournées, l’exploit met en place plusieurs mécanismes permettant de prendre le contrôle total de l’iPhone qui seront sûrement utiles pour que l’implant prenne le relais.

La première étape c’est l’injection d’entitlements qui permet de:

-   obtenir le **task port** de n’importe quel processus via `task_for_pid`
-   interagir directement avec certains services IOKit
-   manipuler des snapshots APFS ou des images disque

L’exploit monte également la partition système en lecture seule dans `/private/var/MobileSoftwareUpdate/mnt1`, pas sûr de comprendre pourquoi il fait ça, sûrement lié à l’implant.

En parallèle, il y a plusieurs interactions avec des services du SEP qui sont effectuées via le KeyStore.

Ensuite pour que l’implant puisse garder ses privilèges et ne pas relancer l’exploit il y a un “special port” spécifique utilisé. Ça permet aussi à l’implant d’avoir un canal de communication IPC via `host_get_special_port` avec le kernel pour lancer des commandes privilégiées.

Dans l’ensemble, la partie post-exploitation sert vraiment à préparer le terrain pour l’implant avec un maximum de privilèges.

### Conclusion

Pour conclure, on a une chaîne d’exploitation complète de WebKit jusqu’au kernel, le tout très stable et sans crash.

Pour cet article, j’ai testé la chaîne sur plusieurs appareils et différentes versions d’iOS. Elle a toujours abouti avec succès, sans provoquer de crash d’aucun processus système sur les iPhone testés.

Chaque étape, de l’exécution de code dans WebKit, à l’obtention des privilèges kernel, jusqu’à la post-exploitation et l’injection d’entitlements est soigneusement orchestrée pour préparer l’environnement d’un implant.

Un point intéressant: alors que la partie WebKit est obfusquée, l’exploit kernel reste étonnamment lisible et non-obfusqué.

Pendant l’écriture de l’article, [Clément Lecigne](https://x.com/_clem1) a publié sur [VirusTotal](https://www.virustotal.com/gui/file/76ff8216c64ad0549169c9e1f28e0804f8249174e53d2a6ccb586e619158c4aa) l’implant et les modules mentionnés dans la liste d’IOC du post de Google, ça mériterait aussi un article dédié, merci à eux.

Merci aussi à Trenchant pour cette chaîne d’exploits qui, grâce à [plusieurs événements malencontreux](https://techcrunch.com/2026/03/10/us-military-contractor-likely-built-iphone-hacking-tools-used-by-russian-spies-in-ukraine/), nous fournit une pépite à analyser.

Dans les sources je laisse des articles et une vidéo qui traitent du même sujet que je vous conseille vivement de regarder.

* * *

Liens et sources:

-   [Dumps et scripts de la chaine](https://github.com/matteyeux/coruna)
-   [I Infected my iPhone with Russian Spyware. Here’s What I Found.](https://www.youtube.com/watch?v=XQvZ2mLnZVI)
-   [Coruna: Inside the Nation-State-Grade iOS Exploit Kit We’ve Been Tracking](https://iverify.io/blog/coruna-inside-the-nation-state-grade-ios-exploit-kit-we-ve-been-tracking)
-   [Coruna: The Mysterious Journey of a Powerful iOS Exploit Kit](https://cloud.google.com/blog/topics/threat-intelligence/coruna-powerful-ios-exploit-kit)
-   [Inside Coruna - Web Script IOS Exploit](https://cside.com/blog/inside-coruna-web-script-ios-exploit)
