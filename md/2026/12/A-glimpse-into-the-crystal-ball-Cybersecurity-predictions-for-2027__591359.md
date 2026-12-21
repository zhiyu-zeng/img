---
title: "A glimpse into the crystal ball: Cybersecurity predictions for 2027"
source: https://www.eset.com/blog/en/research/predictions-2027/
source_host: www.eset.com
clip_date: 2026-12-22T01:09:07+08:00
trace_id: 53e66a6e-e1a7-49f1-997e-085148893c30
content_hash: efa087d5578e505deea7f214b54f6b9f95b547bf1810e578d20b3dd8f516f346
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43d75244-d011-814a-ab3f-e1eaeb88557b
ioc: null
---

As 2026 draws to a close, the cybersecurity landscape is still grappling with the aftermath of a year of high-impact incidents, from software supply-chain compromises and destructive malware to evolving APT activity, AI-assisted threats, and critical flaws in widely used technologies. Vulnerability discovery is accelerating, too, as technology companies bring AI into research and testing. So what do these shifts mean for the year ahead? Below, ESET experts share what they expect to see in key areas of cybersecurity in 2027.

> **Key points of this blogpost:**
> 
> -   AI agents will become both targets and tools for attackers, threatening software supply chains, connected devices, and even the services people rely on every day.
> -   AI will help APT groups scale their operations and automate routine tasks, while disposable tools and widely available attack frameworks will make attribution more difficult.
> -   Ransomware and infostealer activity are expected to grow in scale rather than through fundamentally new techniques, with AI helping criminals work faster and lowering barriers to entry.
> -   Mobile malware will become more adaptable and difficult to contain as attackers use AI to develop new threats and turn publicly known flaws and legitimate Android features against users.
> -   Geopolitical risk and digital sovereignty will increasingly influence cybersecurity strategy, technology procurement, regulatory requirements, and organizations’ efforts to reduce critical dependencies.

## AI: When autonomy becomes a security challenge

Generative AI has already changed how people create content, write code, and interact with technology. The next major shift will be from systems that respond to instructions to those that can act independently. In 2027, AI agents are expected to take on more and more work, from developing software and handling digital transactions to spotting cybersecurity threats. However, as these systems gain greater autonomy, they will introduce security risks that defenses designed primarily around human users may struggle to address.

![AI Timeline](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/097e3570620cd790.png)

Figure 1. Timeline: How AI is becoming embedded in cyberthreats and their supporting ecosystems

The software supply chain is among the first places where this shift will be felt. We expect an **increase in sleeper agents hidden in popular software packages**: dormant malicious components that activate in response to a trigger and spread through legitimate development workflows before anyone notices. Automated supply-chain attacks of this kind will become a daily occurrence rather than a headline. In 2026 alone, ESET Research documented numerous such compromises, including [ScarCruft’s attack on a gaming platform](https://www.welivesecurity.com/en/eset-research/rigged-game-scarcruft-compromises-gaming-platform-supply-chain-attack/) and [OceanLotus’s compromise of software used by Vietnamese stock investors](https://www.welivesecurity.com/en/eset-research/oceanlotus-external-espionage-domestic-targeting/), both of which show how attackers can turn trusted distribution channels into a Trojan horse.

![supply chain attacks](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5796aaa54c2c5ac.jpg)

Figure 2. How software supply-chain attacks spread

The same automation will carry the threat beyond software development to everyday connected devices. Home routers, security cameras, and other Internet of Things (IoT) devices are particularly attractive targets because they often combine weak security with widespread deployment. By simplifying vulnerability discovery and exploitation, **AI-powered tools will enable cybercriminals to compromise large numbers of poorly secured devices** with minimal manual effort. Hijacked en masse, these devices will feed adaptive botnets that are hard to take down and can be used to knock services offline with distributed denial-of-service (DDoS) attacks, disrupt physical security systems, or cover the tracks of criminals and state-sponsored hackers.

The con will also run the other way, with AI agents themselves as the mark. As agents become key players in e-commerce, buying and selling on behalf of consumers and businesses, **“how to scam a robot” will emerge as a new line of attack**. Social engineering will no longer target people alone but also the autonomous systems acting on their behalf.

For defenders, the problem is not just what an agent says it is doing but what it actually does. An assistant that opens files, runs code, and contacts outside services can cross boundaries that traditional security controls were not built to watch. That puts behavioral monitoring, sandboxing, endpoint detection and response (EDR), and extended detection and response (XDR) technologies back at the center of the game. The old rule of “trust, but verify” applies: Instead of taking an agent’s word for what it is doing, security solutions will need to watch its actual behavior, flag suspicious activity, and step in when necessary. ESET has already begun addressing these challenges with [AI Agent Security and AI Behavioral Monitoring](https://www.eset.com/us/about/newsroom/products/eset-launches-b2b-ai-security-features-canada-global/), technologies designed to help protect organizations against malicious AI components and potentially harmful autonomous actions.

![Download ESET AI Technologies (PNG)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/79b15724191f5e0c.png)

Figure 3. Current ESET AI Technologies stac k

Autonomy on both sides of the fight also creates new ways for things to go wrong. Most attacks will remain human-led, but 2027 is expected to bring the **first major incidents in which disruption caused by AI spills into the physical world**, hitting critical services such as electricity or water supply. Another scenario is an AI-driven attack meeting an AI-driven defense in a runaway loop that burns through resources until it becomes, in effect, a global DDoS attack on cloud infrastructure. Even safeguards can backfire: As kill switches and AI panic buttons spread through security software and everyday apps, **organizations are likely to shut down entire environments over suspected rogue-agent activity**, disrupting the very operations they were meant to protect.

Meanwhile, AI will keep speeding up the race between finding vulnerabilities and fixing them. ESET expects **AI labs and security companies to release specialized models for “high-velocity patching,”** helping developers fix newly disclosed critical flaws before attackers can exploit them. But that race has two runners: The same tools help threat actors find weaknesses and build attacks faster, putting skills that once required deep expertise within reach of far more people. In 2027, how quickly organizations can identify, assess, and fix vulnerabilities will play an even bigger role in how exposed they are to cyberattacks.

**Cryptography will face the toughest test of all**. AI is expected to help researchers uncover mathematical shortcuts or long-overlooked weaknesses that challenge established security assumptions and some widely used standards, such as [elliptic-curve cryptography](https://www.sciencenews.org/article/ai-internet-security-encryption-data). At the same time, **the** **AI hype cycle will spin faster**, making it harder to tell real breakthroughs from exaggerated claims. A headline announcing that a new frontier model has cracked widely used encryption is likely to cause alarm long before independent researchers establish what the technology can actually do. Banks, governments, and businesses will therefore need to separate credible advances from marketing claims while preparing – and even speeding up – their efforts to strengthen their cryptographic protections if necessary.

## APT groups: More operations, blurrier lines

State-sponsored hackers will lean on AI as well. Fully autonomous campaigns by advanced persistent threat (APT) groups are unlikely to become the norm in 2027, but by automating routine tasks, such as scouting a target’s defenses, finding a way in, and sifting through stolen data, **these groups will be able to launch more relatively simple operations with fewer resources**. Automation will also free up their most experienced operators to develop new tools and refine their tactics, techniques, and procedures (TTPs), making some campaigns more sophisticated. **Attribution will get harder**, too: Disposable AI-generated toolsets and widely available attack frameworks will blur the lines between individual nation-state groups, as well as between state-aligned and financially motivated actors.

![Attack sources from Q2-Q3 2026 APT Report](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/668742ba515fb381.png)

Figure 4. Attack sources from ESET’s APT Activity Report Q2-Q3 2026

Turning to specific actors, **China-aligned groups are expected to maintain their strategic focus on espionage** rather than disruptive operations. Telecommunications, semiconductors, advanced technology, energy, transportation, and other critical infrastructure sectors will remain attractive targets, both for long-term monitoring and for potential pre-positioning ahead of a future conflict. In South America, their activity is likely to hold steady, and major changes to their targeting or intelligence priorities appear unlikely unless a significant geopolitical shift occurs.

**Russia-aligned groups** **will likely keep targeting Ukrainian organizations for sabotage and espionage** for as long as the war continues. Beyond Ukraine, **they are expected to expand their operations against European organizations** in line with Russia’s broader geopolitical objectives. Their cyber activity will also become more closely intertwined with information warfare.

**Belarus-aligned activity is expected to grow and fall further into step with Russia’s targeting priorities**, and these groups will turn more often to wipers, malware designed to destroy data. The trend is already visible: In 2026, ESET saw Belarus-aligned operations increasingly reflect Russia’s intelligence priorities and documented what is assessed to be the [first destructive cyberattack by a Belarus-aligned actor](https://web-assets.esetstatic.com/blog/en/papers/threat-reports/eset-apt-activity-report-q2-2026-q3-2026.pdf), aimed at a Ukrainian manufacturing company linked to the transportation sector. That convergence, however, should not be mistaken for direct operational collaboration between Belarus- and Russia-aligned groups, which ESET experts do not expect to take hold in 2027.

**North Korea-aligned actors**, meanwhile, **are likely to remain early adopters of tools that support financially motivated operations**, including automated penetration-testing frameworks such as ARTEX, an open-source tool that uses multiple cooperating AI agents to carry out an attack from start to finish. Several of these groups, including Onyx Sleet and Pearl Sleet, [reportedly incorporated ARTEX into their operations in 2026](https://www.microsoft.com/en-us/security/blog/2026/11/25/what-defenders-need-to-know-artex-agentic-ai-framework-threat-actors-abuse/). **They will also step up their activity against Ukrainian targets** as Pyongyang’s involvement in the war deepens, extending a trend that ESET observed in 2026 and that is driven partly by North Korea’s military cooperation with Russia and its interest in drone technology.

**Iran-aligned activity in Europe is also likely to increase**, particularly against internet-exposed IT and operational technology (OT) systems, including programmable logic controllers (PLCs). Even unsophisticated probing, if carried out systematically, will uncover poorly secured internet-facing devices and lead to more serious compromises and disruptive attacks.

![apt activities](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/277fc5e6b173d9ce.jpg)

Figure 5. Geopolitical cyberthreat trends in 2027

## Ransomware and infostealers: Same playbook, bigger scale

For **ransomware**, 2026 was a year of scale. The number of ransomware victims publicly claimed on dedicated leak sites kept rising, putting the year on track to surpass 2025, and **2027 is likely to set another record**. Although these figures come from ransomware operators and do not necessarily represent independently verified attacks, some leading groups reported a pace of activity that would once have appeared exceptional. Yet higher volumes do not necessarily mean greater sophistication: ESET Research identified no fundamentally new ransomware methods in 2026. Instead, attractive economics and AI-accelerated ransomware-as-a-service (RaaS) operations carried established techniques to more targets while lowering the barrier to entry.

![ransomware & infostealers](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f6730ff256e8a64.jpg)

Figure 6. AI-driven scaling of ransomware and infostealers

The entry points remain familiar: known but unpatched vulnerabilities, weak or leaked passwords, and misconfigured environments. The broader cybercrime-as-a-service ecosystem fuels this growth by giving ransomware affiliates ready-made malware and tooling, entry into compromised networks, and other specialized services. These include malware-as-a-service (MaaS) offerings and initial access brokers, as well as techniques such as [ClickFix](https://web-assets.esetstatic.com/blog/en/papers/threat-reports/eset-threat-report-h12026.pdf), a form of social engineering that uses fake error messages or verification prompts to trick users into running malicious commands. By generating additional infections and compromised systems, such techniques can expand the pool of access available to ransomware operators and other cybercriminals.

![ClickFix from H1 2026 TR](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6774b5ecc49912e7.png)

Figure 7. Fake warning displayed by the malicious extension to run a scan and initiate the CrashFix execution chain (image source: Huntress )

Ransomware operators will also keep trying to disable security tools. By H1 2026, ESET Research was tracking more than 100 EDR killers used in the wild to disable, freeze, or blind security software before the main payload is deployed. In 2027, **tampering with endpoint protection will become an even more routine stage of ransomware intrusions**, reinforcing the need for layered defenses.

As with APT operations, fully autonomous AI ransomware is unlikely to become the norm in 2027. A more plausible development is the growing use of AI for specific tasks, including researching victims, writing and adapting scripts, identifying valuable stolen files, improving operator portals and interfaces, and supporting communications during extortion. In other words, **AI is more likely to accelerate individual stages of established ransomware operations** than to carry out complete attacks on its own – although cases similar to the [first fully automated ransomware operation](https://www.sysdig.com/blog/jadepuffer-agentic-ransomware-for-automated-database-extortion) are expected to arise.

**Infostealers show the same trend**. Instead of carefully crafted delivery tools, they are increasingly turning to cheaper, lower-quality AI-generated ones churned out in bulk. Individual threats are not expected to get any more sophisticated, but criminals can produce, tweak, and distribute them much faster.

## Mobile malware: Smarter, stealthier, harder to contain

Mobile threats are heading in a similar direction. In 2027, ESET expects **a growing wave of custom-built Android malware developed with AI assistance**, potentially accompanied by new MaaS offerings. An early sign came in 2026, when we discovered [PromptSpy](https://www.eset.com/blog/en/research/promptspy-ushers-in-era-android-threats-using-genai/), the first known Android malware to use generative AI in its execution flow. For now, though, AI-powered malware remains rare in the wild, so this is an emerging risk rather than an established trend.

More malware is expected to arrive bundled with publicly known exploits that briefly give it full control of an Android phone. Even if a reboot later takes control away, it can be enough to hide from security apps, grant the malware sensitive permissions, or capture the screen without the user’s approval. **Banking trojans are likely to go further**, abusing a legitimate developer feature, the Android Debug Bridge (ADB), to switch on powerful settings such as Accessibility Services and take over the victim’s device.

![Mobile threats](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6c4ce9fceb48d439.png)

Figure 8. How the Android threat landscape is changing

As the supply of known Android flaws grows, promptly updating devices and apps remains one of the most important defensive steps for organizations and individuals alike. Updates close known vulnerabilities before they end up in widely available exploit kits, while simply rebooting a compromised device can remove temporary root access gained through exploits that do not establish persistence. Organizations should also restrict sideloading, keep an inventory of mobile operating system versions, and set deadlines for installing critical security updates on managed devices.

## Geopolitics: Digital sovereignty moves from debate to action

Not every risk in 2027 will be technical. **The push for strategic autonomy is likely to gain momentum** as organizations reassess their reliance on major technology providers. High-profile outages, geopolitical uncertainty, and declining confidence in vendor assurances will encourage businesses and governments to diversify suppliers and reduce critical technology dependencies. Geopolitical risk will weigh more heavily not only on cybersecurity strategy but also on procurement, regulatory compliance, third-party risk assessments, and decisions about which digital partners can be trusted.

**Digital sovereignty is also expected to move beyond policy debate toward more concrete legislative and regulatory action**, which will clarify requirements around foreign investment, operational resilience, procurement, data jurisdiction, and trust in digital infrastructure. As AI agents gain access to sensitive systems and participate in consequential decisions, regulators will face growing pressure to define accountability, security standards, and governance frameworks, even as technological development continues to outpace rulemaking.

At the national level, **competition in cyberspace is likely to become more overt and more deeply embedded in security strategies**. Governments will increasingly pursue offensive operations, active defense, and the preemptive disruption of adversaries’ capabilities. Together with hybrid warfare and threats to critical infrastructure, these pressures are likely to increase governments’ efforts to control strategic supply chains and digital infrastructure and improve cyber preparedness.

## A year of disruption

Taken together, these predictions point to a year of disruption. In the threat landscape itself, the change is mostly one of pace: Ransomware, infostealers, and state-aligned operations will keep relying on familiar techniques, but AI will let attackers deploy them faster, more cheaply, and at greater scale. The bigger shake-up will come from AI agents, whose impact is likely to reach from the foundations of the internet all the way to the power, water, and everyday services people take for granted.

Nor will the upheaval stop at security. AI-built operating systems and low-cost, open-source alternatives to expensive software suites are expected to challenge long-standing monopolies, and some people will use AI to reclaim corners of the internet, much as hobbyists built their own online spaces in the 1990s. For organizations and individuals alike, that makes the fundamentals more important, not less: Patch promptly, limit access, vet every supplier and AI add-on, and plan for disruption before it arrives.
