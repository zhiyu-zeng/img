---
title: Can Macs get viruses? How to tell and what to do
source: https://www.eset.com/blog/en/home-topics/device-protection/can-macs-get-viruses/
source_host: www.eset.com
clip_date: 2026-12-22T01:07:08+08:00
trace_id: 6f1d4dfc-24d7-43e5-a77f-5c035cc63513
content_hash: f8977efb34f3c822532443ab2a17cdcf26df688cbd53a4cd8260d9582bb29296
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43d75244-d011-8113-8514-c0993f36809e
ioc: null
---

Yes, Macs can get viruses and other types of malware, just like any other computer. That’s despite Apple’s reputation as one of the most security-conscious manufacturers on the market. It builds multiple layers of protection into macOS. But these protections cannot guarantee that every threat will be stopped. It makes sense to take precautions and understand how to limit the risk, regardless of what type of computer you own.

In a state-sponsored campaign, a group tracked by ESET as [DeceptiveDevelopment](https://www.welivesecurity.com/en/eset-research/deceptivedevelopment-from-primitive-crypto-theft-to-sophisticated-ai-based-deception/) targeted Macs with infostealer malware designed to harvest wallet information, browser data, saved passwords and other credentials. In some cases, the malware even provided hackers with remote access to victims’ machines. [ESET’s latest threat report](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf) reveals a 38% increase in macOS malware detections between H2 2025 and H1 2026.

## Key takeaways

-   Yes, Macs can get infected with malware. ESET has [previously documented](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf) social-engineering attacks involving fake prompts that trick users into running malicious commands.
-   Apple includes built-in malware protections such as XProtect, Gatekeeper, and Notarization. These reduce the risk but can’t guarantee that all threats are blocked.
-   Signs of malware infection may be visible on your Mac. Knowing what to look for and where can help you identify a potential problem.
-   Use a trusted security solution to scan for malware and follow recommended recovery guidance.

## What people mean by “a virus” on a Mac

Virus is often used as a shorthand for any type of malicious code, but the truth is that it’s just one of a number of varieties of malware. [ESET’s break down](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf) of the top malware families in H1 2026 reveals other types:

-   OSX/Mackeeper PUA: A PUA is a “potentially unwanted application.” It’s not necessarily malicious, but may behave in an intrusive way and lead to performance or privacy issues
-   OSX/Ngrok PUsA: A PUsA is a “potentially unsafe application.” This is software that is not intrinsically malicious but could be used for malicious ends
-   OSX/PSW.Agent trojan: [Trojans are malicious programs](https://www.eset.com/blog/en/home-topics/device-protection/trojan-horse-attack-and-what-to-do/) hidden inside other software
-   OSX/CouponPrinter adware: Adware causes unwanted ads to flood your device or machine

Other types of malware include:

-   Spyware, which is designed to monitor your activity and harvest your data and secrets (e.g. passwords)
-   Infostealer, which is a type of Trojan built to extract sensitive data from your device/machine
-   Worm, which self-replicates and spreads across a network
-   Keylogger, designed to record the keystrokes you make
-   Bot malware, which turns your Mac into part of a network of compromised devices use to carry out attacks against others

## Apple cannot check “the app” for malicious software

Sometimes you may [see an alert](https://support.apple.com/en-us/102445) on your Mac saying that Apple cannot verify an app is free of malware. It may say something like: “‘Example App’ Not Opened: Apple could not verify ‘Example App’ is free of malware that may harm your Mac or compromise your privacy.”

Don’t panic. This warning comes from Gatekeeper, a built-in macOS security feature, and it doesn’t necessarily mean your device is infected. It indicates that Apple hasn’t been able to verify the app’s safety. Such warnings can appear if an app comes from an unidentified developer or appears to have been damaged or tampered with. Alternatively, Apple may have revoked the developer's certificate or the app’s notarization approval due to security concerns.

Apple’s advice is to:

-   [Contact the app developer for more information](https://support.apple.com/en-us/103190)
-   Check the App Store for an updated version or search for an alternative app

Only if you’re certain that the app is trustworthy and has not been tampered with should you [override Gatekeeper to open it](https://support.apple.com/en-us/102445#openanyway) (System Settings > Privacy & Security > Open Anyway). Be aware that this exception should only be made for specific apps you’ve verified as safe.

You might also find that an app that worked yesterday displays this warning today when you try to open it. This could happen because Apple has revoked the developer’s certificate or the app’s [notarization approval](https://support.apple.com/en-gb/guide/security/sec469d47bd8/web), even if the app previously passed the notarization check.

## XProtect, Gatekeeper and other macOS protections

Apple provides a [three-layered approach](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web) to macOS malware protection. The App Store review process, along with Gatekeeper and notarization, helps prevent malware from launching. Gatekeeper, notarization and XProtect work together to identify and block known malware. And XProtect can remediate malware that has already run. Here’s a breakdown of what these and other macOS protections do:

|     |     |     |
| --- | --- | --- |
| **Safeguard** | **What it does** | **Scope** |
| **XProtect and its remediation engine** | Automatically checks apps, blocks known malware and removes identified infections using remediation data supplied by Apple. It also uses behavioral analysis to detect unknown malware. | Checks apps when they are first launched, when they change on disk, and when XProtect signatures are updated. The remediation engine periodically checks for infections and acts on updated remediation data. |
| [**Gatekeeper**](https://support.apple.com/guide/security/gatekeeper-and-runtime-protection-sec5599b66df/web) | Checks downloaded apps, plug-ins and installer packages for an identified developer, Apple notarization and signs of alteration. It can block software, display a warning or require user approval before opening. | Applies to software downloaded outside the App Store. Users can override Gatekeeper restrictions unless a device-management service prevents them from doing so. |
| **Notarization** | Apple scans submitted software for known malicious content and issues a notarization ticket that Gatekeeper can verify, even when the Mac is offline. | Developers submit software distributed outside the App Store; Apple can revoke a notarization ticket if an app is later found to be malicious. |
| [**FileVault**](https://support.apple.com/guide/mac-help/protect-data-on-your-mac-with-filevault-mh11785/mac) | Encrypts data on your Mac. On Macs with Apple silicon or an Apple T2 Security Chip, data is encrypted automatically. Turning on FileVault adds protection by requiring the login password to access the encrypted data. | On Macs without Apple silicon or a T2 chip, FileVault must be enabled for data to be encrypted. |
| **Sandboxing** | Restricts an app’s access to data stored by other apps. | Sandboxing is required for Mac App Store apps but can also be used by apps distributed outside the App Store. |
| **App Store review** | Apple reviews apps before accepting them, signs them so that macOS can check whether they have been altered, and can remove them from the App Store if a problem is found. | Applies to apps distributed through the Mac App Store; Apple considers this one layer of its malware protection. |
| [**Safari’s Fraudulent Website Warning**](https://support.apple.com/en-us/102524) | Warns when Safari detects a website suspected of phishing or other fraudulent activity. | A Safari warning and browser setting, not a Mac malware scan. |
| [**Find My**](https://support.apple.com/en-us/102481) | Helps locate a missing Mac, play a sound on it, or remotely lock or erase it. | Find My must be set up before the Mac is lost. Remote locking and erasing requires the Mac to be powered on and connected to the internet. Find My may still show its location when the Mac is offline. |
| [**Security updates**](https://support.apple.com/en-us/101591) | Background Security Improvements provide protection between software updates. Security-configuration updates help identify malicious software and prevent it from being installed. XProtect updates can block known malware from running or remove it. | These updates are installed automatically by default, although some changes take effect only after restarting the Mac. |

### What XProtect checks and when

XProtect checks an app at first launch, after an app changes on disk, and when XProtect signatures are updated. It uses YARA signatures; Apple updates them automatically and macOS checks for those updates daily. An automated remediation engine periodically checks for malware infections and removes those it detects, while a behavioral engine looks for previously unknown malware.

### How to check XProtect and what to run instead

Apple runs automatic XProtect checks. But if you want to run your own Mac scan, check out ESET’s [ESET's instructions.](https://support.eset.com/en/kb3246-run-a-computer-scan-in-eset-cyber-security) You can also read more about how [XProtect uses YARA signatures to detect malware](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web) and how macOS [installs security updates in the background](https://support.apple.com/en-us/101591).

However, it’s important to remember that these multi-layered protections can only do so much to protect your Mac. User judgement is also important, especially when dealing with more sophisticated social engineering tactics like [ClickFix attacks](https://www.eset.com/blog/en/home-topics/privacy-and-identity-protection/fake-captcha-scam-clickfix/). These are designed to trick you into believing there’s something wrong with your Mac and that you need to download something or run a command to fix it. You can tell the difference between these alerts (which appear in a website, browser popup or fake error screen) and legitimate ones, which appear as a macOS system notification and will never tell you to open Terminal and execute commands. (See below, *How a Mac gets infected* for more*)*

## Signs a Mac may be infected

### The Mac is running slow

A Mac running slowly is not proof of a malware infection. It could be due to a lack of free space on your startup disk or resource-intensive apps. Use [Activity Monitor](https://support.apple.com/en-gb/guide/activity-monitor/actmntr1004) to see how much memory your Mac and its apps are using. Quit any apps that aren’t compatible with your Mac or that you’re not using. Consider freeing up space by moving files to another disk, an [external storage device](https://support.apple.com/en-gb/guide/mac-help/mchl027f1d66/27/mac/27), or the cloud, then deleting them from the startup disk. Choose **Apple menu > System Settings > General**, then **click Storage** on the right. Select the storage recommendations you want to use.

Use [Disk Utility](https://support.apple.com/en-gb/guide/mac-help/mchlp1718/27/mac/27) to fix any problems you might have with your disk.

### Pop-ups and warnings that will not close

Just because you encounter a pop-up or warning doesn’t mean you have a virus. It might simply be scareware, which can appear [in a variety of forms](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/fake-virus-alerts/), including fake warnings on websites. Look out for the telltale signs of a scam: urgent language; a listed phone number to call; a countdown clock; browser pop-ups claiming there’s a problem with your Mac; and prompts to install software.

Genuine alerts from your security software or macOS itself are different and should be taken seriously, especially if you’ve just downloaded or run a file.

Here’s how to handle the above:

**For in-page pop-ups or redirects:** Close the Safari tab without clicking on any buttons or links on the page or calling any phone numbers displayed there.

**For recurring push notifications:** Open Safari and go to Settings > Websites > Notifications. Find the suspicious or unrecognized website and change its permission to Deny. To prevent future notification requests, deselect “Allow websites to ask for permission to send notifications.”

**If you clicked without downloading:** Close the page, check your downloads, and scan if you are unsure.

**If you downloaded a file:** Do not open it. Delete or quarantine the file, then run a malware scan.

**If you opened or installed something:** Perform a full system scan.

**For browser-only scareware:** Close the warning or redirect without interacting with it. If unwanted push notifications continue, remove the website’s notification permission. If you opened or installed something, run a malware scan and remove any detected threats.

> **Related article:** [Getting rid of unwanted browser notifications](https://www.eset.com/blog/en/home-topics/privacy-and-identity-protection/remove-browser-notifications/)

![Getting rid of unwanted browser notifications](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/06a2a296eeebfcaa.jpg)

### Apps, extensions and login items you did not add

If you notice something unusual that might indicate your Mac has been compromised, there are three additional areas to check: [Login Items & Extensions](https://support.apple.com/en-gb/guide/mac-help/mtusr003/mac), [Safari extensions](https://support.apple.com/en-gb/guide/safari/sfri32153/mac), and [Device Management](https://support.apple.com/en-gb/guide/mac-help/mh35474/mac) profiles.

#### Login Items & Extensions

(Go to Apple menu > System Settings > General > Login Items & Extensions). Consider the following checks:

-   **Open at Login:** Any applications, documents, folders or server connections you don't recognize?
-   **App Background Activity:** Any unfamiliar applications allowed to perform tasks when they’re not open?
-   **Added Extensions:** Any third-party extensions you don't remember installing?
-   **Network Extensions:** Any unfamiliar VPNs, content filters or networking components?
-   **Endpoint Security Extensions:** Any unfamiliar security-monitoring components?
-   **Drivers:** Any unexpected third-party drivers?
-   **File Providers:** Any unfamiliar cloud-storage or file-sync services?
-   **Finder and Sharing:** Any extensions you don't recognize or need any longer?

The available sections may vary depending on your macOS version and installed software.

#### Safari extensions

(Open Safari, then go to Safari > Settings (or Preferences on older versions) > Extensions).

Consider checking for:

-   **Unfamiliar extensions** you don’t remember installing
-   **Extensions you no longer** actively **use**
-   **Which websites** each **extension can access**
-   Whether **extensions have permission** to operate in private windows
-   Whether **extensions are being shared** across your Apple devices
-   Whether **extensions function** as their developers claim

#### Device management

(Go to Apple menu > System Settings > General > Device Management.)

Configuration profiles can control Mac settings. Consider reviewing the following:

-   Any **profiles you don’t recognize**
-   Any **unusual VPN** connections
-   Any **unexpected network settings**
-   Any **unusual security settings**
-   Whether your **Mac is managed by a third party you don’t recognize**

### Your browser opens unfamiliar websites

If your browser opens an unfamiliar homepage, displays a different search engine, or opens an unusual website when you open a new tab, [it could be a sign](https://www.eset.com/uk/about/newsroom/blog/how-to-check-for-a-virus-on-your-mac/) of infection. But it’s not definitive proof. Review and restore your browser settings as follows:

#### Safari:

For the [homepage and new tabs](https://support.apple.com/guide/safari/welcome/mac): Open Safari, then go to Safari > Settings > General.

Enter your preferred homepage, then choose your preferred option under **New windows open with** and **New tabs open with**.

[For search](https://support.apple.com/guide/safari/search-sfria1042d31/mac): Go to Safari > Settings > Search and select your preferred search engine.

#### Chrome:

For [homepage and startup page](https://support.google.com/chrome/answer/95314?hl=en&co=GENIE.Platform%3DDesktop): Open Chrome, then go to the three-dot menu in the top-right corner > Settings > Appearance. Enable Show Home button and choose the New Tab page or enter your preferred website.

For the startup page: Go to Settings > On startup and select your preferred option, such as **Open the New Tab page**, **Continue where you left off**, or **Open a specific page or set of pages**.

[For search:](https://support.google.com/chrome/answer/95426?hl=en&co=GENIE.Platform%3DDesktop) Go to Settings > Search engine, review the current selection, and choose your preferred search engine if necessary.

### Your Mac is locked and wants payment

This could indicate a ransomware infection, which means cybercriminals want you to pay them in exchange for regaining access to your Mac or data. Check out [our advice](https://support.eset.com/en/kb3569-my-mac-is-locked-by-mac-os-x-lockscreen-ransomwarewhat-do-i-do) for what to do next.

### Somebody else may be using your Mac

Worried your Mac has been hacked? A camera indicator light, slow performance, or an unfamiliar app could mean something isn’t right. But these are not proof that a malicious third party is controlling your computer. One of the most common ways for hackers to gain remote access to your Mac is through a [tech support scam](https://support.eset.com/en/kb7486-protect-your-device-from-support-scam-attempts), which usually begins with a pop-up claiming your machine is infected.

If you think you’ve fallen victim to such a scam, end any remote access session, update your security software, run a malware scan, change your passwords, and enable MFA. The [FTC offers advice on recovering](https://consumer.ftc.gov/articles/what-do-if-you-were-scammed) from tech support scams.

To deal with [scam notifications](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/fake-virus-alerts/): Open Safari and go **to Settings → Websites → Notifications**. Find the suspicious or unrecognized website and change its permission to Deny. To prevent future notification requests, deselect “Allow websites to ask for permission to send notifications.”

If notifications continue, go to **Apple menu > System Settings > Notifications**. Under Application Notifications, select the suspicious website and turn off Allow Notifications. Website notifications can appear even when Safari is not open, so check both Safari’s website permissions and macOS notification settings.

## How a Mac gets infected

### An app from outside the App Store

You download a pirated or cracked app containing hidden malware from [a third-party app store](https://www.welivesecurity.com/2014/02/25/mac-malware-cracked-angry-birds/).

### A prompt presented as a system utility install

You are targeted by a ClickFix attack, a type of social engineering attack that is becoming more common on Macs. They trick you into taking action, supposedly to fix an issue or install a system utility, when in fact you are doing the attacker’s work for them. Across all platforms, detections of [ClickFix attacks](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf) classified under HTML/FakeCaptcha grew 108% from H2 2025 to H1 2026.

### Fake updates and fake support calls

You encounter fake browser pop-ups encouraging you to download something to fix a [nonexistent problem](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/fake-virus-alerts/) or call a support helpline, leading to a [tech support scam.](https://support.eset.com/en/kb7486-protect-your-device-from-support-scam-attempts)

Look for spelling mistakes, unprofessional images, or errors in the pop-up warning as red flags. If the pop-up claims to be from a reputable company and lists a phone number, search for the phone number on a different device to see if it’s legitimate. If not, close the pop-up without interacting with it and restart your computer if necessary.

To manage **Safari notifications** **on macOS**, follow the advice above: Open Safari and go to **Safari > Settings > Websites > Notifications**. Find the suspicious or unrecognized website and change its permission to Deny. To prevent future notification requests, deselect “Allow websites to ask for permission to send notifications.”

If notifications continue, go to **Apple menu > System Settings > Notifications**. Under Application Notifications, select the suspicious website and turn off Allow Notifications. Website notifications can appear even when Safari is not open, so check both Safari’s website permissions and macOS notification settings.

### A link, an attachment or a download

Phishing attacks are a persistent threat. They impersonate trusted entities but often come with malicious links, downloads, or attachments. Find out [more here](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/understanding-phishing-definition-and-tactics/) and consider [**ESET Link Checker**](https://www.eset.com/us/home/link-checker/).

## Practical steps to reduce risk and limit data loss

Note that the following advice can help reduce risk and data loss, but it won’t eliminate either:

-   **Keep your macOS up to date.** The latest version is generally the most secure, so keeping macOS updated is one of the best ways to reduce the risk of compromise. Use [Software Update](https://support.apple.com/en-us/108382) to automatically check for new Apple software. [Go to Apple menu](https://support.apple.com/en-gb/guide/mac-help/mchlpx1065/mac) \> **System Settings** > **General** > **Software Update** > **Automatic Updates** > (ⓘ). To download updates without asking, turn on Download new updates when available. To install macOS updates automatically, turn on Install macOS updates. For [background updates](https://support.apple.com/en-us/101591) make sure "Install system data files and security updates" is turned on.
-   **Treat unsolicited update prompts and virus pop-ups as suspicious.** Only ever install software updates via [Software Update](https://support.apple.com/en-us/108382) (as above) or the developer’s official update mechanism. Any other messages prompting you to update software may be a [social engineering attempt](https://support.apple.com/en-us/102568). And a random browser prompt (e.g., for [Flash Player](https://www.adobe.com/products/flashplayer/end-of-life-alternative.html)) could also be malicious.
-   **Use Safari’s website warning and pop-up controls.** To enable Fraudulent Website Warning, open Safari > Settings > Security, then select “Warn when visiting a fraudulent website.” To [manage pop-ups](https://support.apple.com/en-us/102524), go to Safari > Settings (or Preferences) > [Websites](https://support.apple.com/guide/safari/ibrwe2159f50/mac) \> Pop-up Windows and choose [which websites can display pop-ups](https://support.apple.com/guide/safari/sfri40696/mac). Safari’s Fraudulent Website Warning does more than block pop-ups. It can also identify and prevent you from visiting phishing and other malicious websites.
-   **Check unexpected messages before acting.** [Verify unexpected requests](https://support.apple.com/en-us/102568) through a known, trusted channel before opening links or attachments
-   **Turn on multi-factor authentication (MFA) for important accounts**, including two-factor authentication for your [Apple Account](https://support.apple.com/en-us/102660). The [FTC recommends](https://support.apple.com/en-us/102660) this as a best practice for protecting all important accounts
-   **Keep regular backups.** Consider using [Apple Time Machine](https://support.apple.com/guide/mac-help/use-time-machine-to-back-up-to-multiple-disks-mh40739/mac) to back up your Mac to multiple disks for added protection. Also refer to *Does a backup bring the infection back?*

## Are Macs safer than Windows PCs?

There’s no clear evidence to suggest that they are, despite Apple’s numerous built-in protections. Historically, Macs may have been targeted less frequently by hackers because they had a smaller market share. But there’s no reliable data directly comparing the proportion of Mac and Windows PC users or devices that have been compromised.

[ESET’s latest data](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf) shows a 38% increase in macOS malware detections between H2 2025 and H1 2026, measured as a seven-day moving average. But it doesn’t mention prevalence or compare it directly with PC figures.

## How to check a Mac for malware

### What to do first

Before checking your Mac for malware, take the following precautions based on what happened. If you:

-   Ran or installed something suspicious: Disconnect from the internet and run a full malware scan.
-   Granted remote access to someone: End the remote session.
-   Entered a password after seeing a virus pop-up: Change any exposed passwords from a trusted device and enable MFA.
-   Entered payment details: Contact your payment provider through an official channel.

For browser-only alerts, close the page and follow the steps in *Pop-ups and warnings that will not close*.

### Check the Mac by hand

Use Apple’s documented settings to review [login items/extensions](https://support.apple.com/en-gb/guide/mac-help/mtusr003/mac), [Safari extensions](https://support.apple.com/en-gb/102343) and [Device Management profiles](https://support.apple.com/en-sg/guide/deployment/depc0aadd3fe/web). Use [Activity Monitor](https://support.apple.com/en-gb/guide/activity-monitor/welcome/mac) to check for unusual resource use that may indicate infection. Note that these are only checks, not proof that an unfamiliar item is malware.

### Run a scan using your Mac’s built-in tools

Apple XProtect runs automatic malware checks. But for an additional user-run Mac scan, try **[ESET Cyber Security for macOS](https://support.eset.com/en/kb3246-run-a-computer-scan-in-eset-cyber-security)**, available as part of **ESET HOME Security.**

## How to remove malware from a Mac

### Remove what you can find

Use scan results and trusted vendor instructions to remove detections. If you see unwanted scareware pop-ups, close the page and revoke site permission only for unwanted push notifications. If you installed or ran something suspicious, run a full malware scan and follow the removal instructions for any detected threats.

### What to do when the app will not delete

Use Safe Mode to identify whether software that loads at startup is causing the issue. First, find out which type of Mac you have.

Go to Apple menu > About This Mac. If you see an item labelled *Chip*, followed by the chip’s name, you have a Mac with Apple silicon. If you see an item labelled *Processor*, followed by the name of an Intel processor, you have an Intel-based Mac.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a696cccafbd00a48.png)

Follow the relevant instructions below to start your Mac in Safe Mode.

Press and hold the Option key, then go to Apple menu > System Information > Software in the sidebar. Under System Software Overview, check the value next to Boot Mode:

-   *Safe:* Your Mac is running in Safe Mode.
-   *Normal:* Your Mac is not running in Safe Mode.

### When to reinstall macOS

Apple offers an [erase-and-reinstall procedure](https://support.apple.com/guide/mac-help/erase-and-reinstall-macos-mh27903/mac), but it doesn’t guarantee that this will remove every malware infection. Consider this a last-resort recovery option.

### Does a backup bring the infection back?

Restoring a backup could reintroduce malware if the backup contains infected apps or files. Follow malware scanning and recovery guidance before restoring your apps or files.

## What to do after an infection

-   If you entered a password or suspect that malware may have compromised your account, change your passwords from a trusted device and enable MFA, as [explained here](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/fake-virus-alerts/). The FTC [also offers advice](https://consumer.ftc.gov/articles/malware-how-protect-against-detect-and-remove-it) on recovering from malware infections beyond the fake-alert scenario.
-   If financial or identity information was exposed, review the affected account statements and contact your bank or card provider through an official channel. If your personal information was stolen, visit [IdentityTheft.gov](file:///C:/Users/alexander.wirdzek/Desktop/IdentityTheft.gov) for a tailored recovery plan.
-   For more information, see [the FTC's advice on identity theft](https://consumer.ftc.gov/articles/what-know-about-identity-theft), and ESET’s guide to [what to do if your information is stolen](https://www.welivesecurity.com/en/cybersecurity/my-information-was-stolen-now-what/), and its [recommendations for responding to a personal data breach](https://www.eset.com/blog/en/home-topics/privacy-and-identity-protection/breached-data-response-guide/).

## Tips from ESET expert

> "It’s funny but one of the biggest misconceptions in cybersecurity that still lives on is that Macs don’t get viruses. I’m even impressed that this misinformation has lasted so many years. Although Windows is by far the most popular. Criminals are increasingly targeting Mac users, particularly through social engineering, in the hope they may strike gold.
> 
> Mac users should be aware of unexpected pop-ups and fake software updates asking or anything requesting them to enter commands into Terminal. As with all devices, my advice is to keep Macs updated and only download software from trusted sources. And of course, make sure you have antivirus software installed, as cybercriminals may well be targeting your macOS soon."
> 
> **\- Jake Moore, Global Security Advisor**

## Do Macs need antivirus software?

Apple offers built-in protections for Mac users including XProtect for malware scanning. But a dedicated Mac security product can add a user-run scan.

> **Give your Mac an extra layer of protection**
> 
> Help protect your Mac from viruses and other malware with [**ESET HOME Security**](https://www.eset.com/us/home/protection-plans/), which includes the ESET Cyber Security app for macOS.

![Home Security banner](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cef5dfae87e7fc39.png)

Home Security banner

## The bottom line

Like any internet-connected computer, Macs can get infected with malware. Apple has built in various protections to reduce the risk of that happening, but no protection is 100% effective. Fake updates, social engineering scams, and malicious downloads can all pose a threat. Keep your Mac up to date, be careful what you download, and never assume that Apple’s built-in protections will keep you safe.

## Frequently asked questions

### Can Macs get viruses?

Yes. Macs can be infected with malware, although Apple provides [multiple layers of protection](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web) through Gatekeeper, notarization, and XProtect.

### Can MacBooks get viruses?

Yes. A MacBook can get malware, as can a desktop Mac, although Apple [offers macOS-level protections](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web).

### Can a Mac get a virus from a website?

Yes. A malicious or compromised website can sometimes infect your Mac without you clicking on anything. It can also show you a fake warning, redirect, or [ClickFix-style prompt](https://web-assets.esetstatic.com/wls/en/papers/threat-reports/eset-threat-report-h12026.pdf). The latter is designed to trick you into believing there’s something wrong with your computer and that you need to download or run something to fix it. These alerts can appear on a website, in a browser pop-up, or on a fake error screen, unlike legitimate macOS system notifications. A prompt telling you to open Terminal and execute commands is a major red flag. Remember: a browser warning alone is not proof of infection.

### What does the message “Apple cannot check it for malicious software” mean?

It means Apple could not verify the app is free of known malware; it doesn’t mean malicious software was definitely detected. Apple distinguishes [this warning from alerts](https://support.apple.com/en-us/102445) about an unverified developer, a damaged or altered app, known malware, or revoked authorization. If you see this alert check for an updated or alternative app and contact its developer. Only if you’re certain the app is trustworthy and has not been altered should you consider Apple’s temporary override: System Settings > Privacy & Security > Open Anyway.

### Do Macs have built-in antivirus, and how do I check XProtect?

Yes. [XProtect automatically](https://support.apple.com/guide/security/protecting-against-malware-sec469d47bd8/web) checks apps when they first launch, after they change on disk, and when its signatures are updated. macOS checks for signature updates daily. Apple’s [background-update guide](https://support.apple.com/en-us/101591) lists XProtect-related system data and explains how to review installed updates under System Information > Software > Installations. To run your own malware scan, follow the instructions in the section above: *How to check a Mac for malware*.

### Why does my Mac pop-up say I have a virus?

An in-page pop-up or redirect is not proof that your Mac was scanned or infected. Close the page, and if unwanted push notifications recur, remove notification permissions for that site. If you clicked without downloading, check your Downloads folder. If you downloaded a file, do not open it and run a malware scan. If you ran or installed something suspicious, run a full scan. If you entered a password or payment details, or granted remote access, follow the recovery steps in *What to do after an infection*.

### How do I know if my Mac has a virus?

If your Mac is running slowly, consult [Apple’s user guide](https://support.apple.com/guide/mac-help/if-your-mac-runs-slowly-mchlp1731/mac). For [browser pop-ups](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/fake-virus-alerts/), remember that they can be scareware rather than proof of infection. Compare your symptoms with those listed in *Signs a Mac may be infected* and run a malware scan.

### Does reinstalling macOS remove a virus?

Erasing and reinstalling macOS is a recovery option. Apple’s [support instructions](https://support.apple.com/guide/mac-help/erase-and-reinstall-macos-mh27903/mac) explain the process but do not guarantee that it removes every malware infection.

### Does a Mac need a virus scanner?

Macs have built-in malware protection through XProtect. However, Apple’s documentation describes automatic checks, not the ability to run an on-demand scan. For that, you can use ESET Cyber Security for macOS, which [offers a “Scan now” option](https://support.eset.com/en/kb3246-run-a-computer-scan-in-eset-cyber-security). Additional software is optional, not a requirement for every Mac user.
