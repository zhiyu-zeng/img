---
title: Un iPhone virtuel pour la recherche en sécurité
source: https://matteyeux.com/posts/vphone/
source_host: matteyeux.com
clip_date: 2026-12-18T10:56:31+08:00
trace_id: fed606bd-f660-474f-a796-87ad7081674f
content_hash: 89794661583164560f00c62932654b16eb8feaffe99466e14daf96611e5e4ddf
status: synced
tags:
  - iOS逆向
  - 模拟执行
series: null
feed_source: matteyeux·iOS/macOS安全研究
ai_summary: 利用 Apple Silicon Mac 上的 Virtualization 框架，可以在本地运行一个虚拟 iPhone；iOS 26.1 起，PCC 固件中已包含 `vphone600` 设备，配合开源工具 `vphone-cli` 即可获得带 root SSH、内核/SEP 调试和免漏洞越狱的研究环境。
ai_summary_style: key-points
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 43a75244-d011-8192-96d7-dd0ae3ebaa5f
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 利用 Apple Silicon Mac 上的 Virtualization 框架，可以在本地运行一个虚拟 iPhone；iOS 26.1 起，PCC 固件中已包含 `vphone600` 设备，配合开源工具 `vphone-cli` 即可获得带 root SSH、内核/SEP 调试和免漏洞越狱的研究环境。
> 
> - **来源线索：** 在 PCC（Private Cloud Compute）固件列表里 `grep vphone` 可发现 `DeviceTree.vphone600ap.im4p`、`sep-firmware.vphone600`、`kernelcache.release/research.vphone600` 等文件；分析 DeviceTree 可确认这是一台面向安全研究的虚拟 iPhone，相当于 Security Research Device (SRD) 的虚拟版本。
> - **前置工作：** 它先由 Hyungyu Seo（wh1te4ever）在 X 上演示，并提供了 writeup 与手动 patch 指南；随后 `vphone-cli` 将这个流程自动化，且支持到 iOS 26.3。
> - **一键部署：** 运行 `make setup_machine` 即可自动完成固件下载和 iOS 安装，约需十分钟；可用选项包括 `JB=1`（越狱固件/CFW 路径）、`DEV=1`、`NON_INTERACTIVE=1`、`SUDO_PASSWORD`；还可用 `VM_DIR`、`CPU`、`MEMORY`、`DISK_SIZE` 等变量控制资源配置。
> - **越狱思路：** 它不依赖任何漏洞，而是基于已 patch 的 VM 固件绕过 iOS 的保护；`JB=1` 会自动安装 Sileo（Cydia 的现代替代品），之后即可安装 frida、debugserver、Terminal 等工具。相比 SRD 或真机越狱，这样做的好处是：没有数据丢失风险，不依赖会被 Apple 修复的漏洞链，而且随时可以重启回到干净环境。
> - **调试能力：** 它支持用 LLDB 或 Binary Ninja 进行内核调试，也支持断点、watchpoint；SEP 固件同样可以调试，能力接近黑市上的 dev-fused 原型机。目前仍缺少 iOS Kernel Debug Kit，因此没有符号可用。该 VM 在 Finder 中会被识别为真实 iPhone。

Dans cet article, on va voir comment créer et utiliser un iPhone virtuel sur la dernière version d’iOS. La seule condition requise est un Mac avec une puce Apple Silicon, puisque la virtualisation repose sur le framework `Virtualization` d’Apple.

### Private Cloud Compute

En 2024, Apple présente Apple Intelligence et évoque des serveurs capables de traiter les requêtes trop lourdes pour être exécutées localement sur les appareils: le [Private Cloud Compute](https://security.apple.com/blog/private-cloud-compute/).

Attachée à faire de la protection de la vie privée et de la sécurité des utilisateurs une priorité, Apple propose aux chercheurs en sécurité d’auditer ces serveurs en publiant une partie du code source du PCC, ainsi qu’un outil permettant d’en exécuter une version virtualisée sur Mac: le PCCVRE.

Le [PCCVRE](https://security.apple.com/documentation/private-cloud-compute/virtualresearchenvironment) (Private Cloud Compute Virtual Research Environment) est l’environnement de recherche virtuel proposé par Apple afin de permettre aux chercheurs d’analyser et d’auditer le fonctionnement du Private Cloud Compute (PCC).

C’est d’ailleurs le sujet de mon [précédent article](https://matteyeux.com/posts/2024-11-01-pcc-2/).

### iPhone Research Environment Virtual Machine

À partir d’iOS 26.1, le firmware du PCC utilisé pour tourner sur les serveurs mais aussi en environnement virtuel, contient de nouveaux fichiers liés à un appareil nommé `vphone600`.

```
λ ~ » pzb -l https://updates.cdn-apple.com/private-cloud-compute/0cb00f22e0f7a8b33995b49b2bdca77f781ed6093a09c570ac21b0f012bab908 | grep vphone
     7983 f Firmware/all_flash/DeviceTree.vphone600ap.im4p
  3326030 f Firmware/all_flash/sep-firmware.vphone600.RELEASE.im4p
      734 f Firmware/all_flash/sep-firmware.vphone600.RELEASE.im4p.plist
 14064624 f kernelcache.release.vphone600
 14382432 f kernelcache.research.vphone600
```

En analysant de plus près le DeviceTree, qui est le fichier qui contient une structure de données décrivant le matériel d’un appareil Apple, utilisée par le kernel pour identifier et initialiser les composants, on remarque que ces fichiers correspondent à un iPhone virtuel dédié à la recherche en sécurité.

![DeviceTree vphone600](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/285d9d46b69b242b.png) *DeviceTree listant les composants d’un iPhone virtuel*

En effet, ce firmware contient un équivalent du Security Research Device, proposé à certains chercheurs en sécurité.

Le [Security Research Device](https://security.apple.com/research-device/) (SRD) est un iPhone spécialement modifié prêté par Apple aux chercheurs en sécurité pour analyser iOS avec des accès étendus, tout en conservant des protections empêchant toute utilisation en production.

![Screenshot 1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/135e8a49ef0e7bc1.png) ![Screenshot 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f07ad97e645512df.jpg)

*Security Research Device première génération*

On peut s’y connecter via SSH en tant que root, utiliser n’importe quel entitlement ou downgrade vers n’importe quelle version d’iOS.

Donc avec cette version virtuelle, on pourrait avoir un équivalent du SRD mais avec les capacités du PCCVRE, qui permettent de faire du debugging plus poussé.

Quelques mois après en avoir [parlé sur X](https://x.com/matteyeux/status/2006339694783848660?s=20) (anciennement Twitter), le chercheur Hyungyu Seo a publié un article avec démonstration vidéo d’un iPhone virtuel et quelques jours plus tard [un writeup](https://github.com/wh1te4ever/super-tart-vphone-writeup), suivi d’un [guide](https://github.com/wh1te4ever/super-tart-vphone/blob/main/GUIDE.md) sur comment patcher les composants d’iOS pour faire fonctionner cette machine virtuelle.

> Some demo about running Virtual iPhone using Apple Virtualization framework:[https://t.co/be3rG3zZSE](https://t.co/be3rG3zZSE) [pic.twitter.com/0NOBUlwrIB](https://t.co/0NOBUlwrIB)
> 
> — Hyungyu Seo (@wh1te4ever) [February 21, 2026](https://x.com/wh1te4ever/status/2025108541187719625?ref_src=twsrc%5Etfw)

En suivant le guide, on se retrouvait avec un iPhone virtuel sous iOS 26.1, avec un accès SSH en tant que root et des capacités de debug pour le kernel et le SEP.

![iPhone virtuel sous iOS 26.1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e2addab3130991e6.jpg) *iPhone virtual avec capacités de DEBUG*

Quelques jours plus tard, un nouveau projet sort: [vphone-cli](https://github.com/Lakr233/vphone-cli). Ce projet permet de démarrer un iPhone virtuel avec la dernière version d’iOS, iOS 26.3, et les mêmes capacités de debug et de SSH que le guide.

Avec `vphone-cli`, tout se gère via un Makefile. Plus besoin de patcher manuellement les bootloaders, cet outil le fait tout seul.

La commande `make setup_machine` gère tout, du téléchargement des firmwares à l’installation d’iOS. De plus, il offre la possibilité de préparer le système pour installer Sileo (une version moderne de Cydia) et tout l’environnement de jailbreak, sans exploiter de faille de sécurité.

```bash
➜  vphone-cli git:(main) make
vphone-cli — Virtual iPhone boot tool

LazyCat (AIO):
  make setup_machine                   Full setup through First Boot
    Options: JB=1                      Jailbreak firmware/CFW path
             DEV=1                     Dev firmware/CFW path (dev TXM + cfw_install_dev)
             SKIP_PROJECT_SETUP=1      Skip setup_tools/build
             NONE_INTERACTIVE=1        Auto-continue prompts + boot analysis
             SUDO_PASSWORD=...         Preload sudo credential for setup flow
...
Variables: VM_DIR=vm CPU=8           MEMORY=8192        DISK_SIZE=6
```

La préparation de l’environnement et l’installation de la VM prennent une dizaine de minutes, après quoi vous aurez un iPhone virtuel entièrement fonctionnel. Comme vous pouvez le voir ci-dessous, `vphone-cli` a installé un iPhone virtuel sous iOS 26.3, avec [Sileo](https://getsileo.app/) installé.

![Screenshot 1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2072eeb9553a54ea.png) ![Screenshot 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dbbfaa655f7a71e2.png)

*SpringBoard du vphone avec Sileo*

Cette VM est même reconnue comme un vrai iPhone dans le Finder, ce qui permet de tester des backups ou de synchroniser des données comme avec un appareil physique.

### Secure Enclave Processor

Cet iPhone virtuel fait aussi tourner une version virtualisée du SEP. Pour rappel, le Secure Enclave Processor (SEP) est un coprocesseur dédié à la sécurité, isolé du processeur principal, qui gère les opérations sensibles comme le stockage des clés de chiffrement, l’authentification biométrique (Touch ID / Face ID) ou encore le déchiffrement des données au démarrage.

Avec `vphone-cli`, on a la possibilité de debugger directement le firmware du SEP, ce qui n’était auparavant possible qu’avec des appareils de développement spécifiques.

![test](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d4cf0f7b738b5d03.png) *Debugging du SEP-firmware avec LLDB*

Ces appareils, qu’on appelle des iPhones [dev-fused](https://www.iphon.fr/post/les-dev-fused-des-iphone-prototypes-moins-proteges-recherches-des-hackers-ios) et accessibles uniquement sur le marché noir, offrent des capacités de debug pour le SEP similaires à celles de l’iPhone virtuel.

### Jailbreaking

Comme mentionné précédemment, `vphone-cli` offre la possibilité de préparer l’environnement pour un jailbreak complet, sans exploiter la moindre faille de sécurité. Contrairement à un jailbreak traditionnel sur appareil physique, ici tout repose sur le fait que la VM tourne sur un firmware patché, ce qui nous permet de contourner toutes les protections habituelles d’iOS.

Une fois l’option `JB=1` passée au `make setup_machine`, l’outil se charge de patcher les composants nécessaires et d’installer automatiquement Sileo, le gestionnaire de paquets moderne qui remplace Cydia.

![Screenshot 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/045fab6d80aa9b9f.png)

![Screenshot 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/328c1d2bb3e4f0b7.png)

*Sileo installé sur un iPhone Virtuel*

Depuis Sileo, il est alors possible d’installer n’importe quel outil utilisé dans la communauté jailbreak: frida, debugserver, Terminal, etc.

L’avantage par rapport à un SRD ou un appareil physique jailbreaké est important: pas de risque de perte de données, pas de dépendance à une chaîne de failles corrigées par Apple, et la possibilité de repartir d’un environnement propre à tout moment en redémarrant la VM.

### Debugging

À l’instar du [PCCVRE](https://matteyeux.com/posts/2024-11-01-pcc-2/), cette VM permet d’effectuer du kernel debugging via LLDB ou Binary Ninja. L’ensemble des fonctionnalités habituelles sont disponibles: interruption d’exécution, breakpoints, watchpoints, etc.

![Kernel Debug](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ec116ebc79b18a3e.png) *Binary Ninja: session de debug du kernel*

Malheureusement, Apple ne fournit pas de Kernel Debug Kit pour iOS, ce qui rend plus compliqué le processus de debug en l’absence de symboles.

### Conclusion

Pour conclure cet article, l’arrivée d’un iPhone virtuel, même si ce n’est pas encore officialisé, marque une étape importante pour la recherche en sécurité. Avant, cela nécessitait un SRD, prêté par Apple à un nombre limité de chercheurs. Aujourd’hui, c’est accessible à n’importe qui avec un Mac Apple Silicon.

Entre l’accès root via SSH, le kernel debugging et la possibilité de jailbreaker l’environnement sans exploiter la moindre faille, les possibilités offertes sont considérables.

On pourrait comparer ça à [Corellium](https://www.corellium.com/), car la plateforme permet aussi de déployer des iPhone virtuels depuis des années, mais Corellium supporte bien plus qu’un iPhone. Elle supporte d’autres appareils (Android notamment), permet de déployer un large éventail de versions d’iOS, bien au-delà d’iOS 26.1 et versions ultérieures, et offre des fonctionnalités avancées comme le snapshot ou l’instrumentation réseau.

Le vphone n’est donc pas un remplacement de Corellium, mais plutôt une alternative gratuite et native pour un usage orienté recherche.

Bien sûr, il y a toujours certaines limitations comme l’absence de Kernel Debug Kit pour iOS, mais j’y crois pour le futur.

La direction est prometteuse, et j’ai hâte de pouvoir tester les prochains kits d’exploitation comme [Coruna](https://matteyeux.com/posts/2026-03-06-coruna/) et [DarkSword](https://matteyeux.com/posts/) sur cet iPhone virtuel.

* * *

Liens et sources:

-   [Corellium](https://www.corellium.com/)
-   [vphone-cli](https://github.com/Lakr233/vphone-cli)
-   [super-tart-vphone-writeup](https://github.com/wh1te4ever/super-tart-vphone-writeup)
