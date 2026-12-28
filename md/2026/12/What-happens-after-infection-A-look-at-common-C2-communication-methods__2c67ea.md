---
title: What happens after infection? A look at common C2 communication methods
source: https://securelist.com/tr/how-malware-communicates-with-c2-servers/122579/
source_host: securelist.com
clip_date: 2026-12-28T20:39:34+08:00
trace_id: 99fb27c9-47d5-4234-b155-e95546284e31
content_hash: fd89c81bd63ef2efe36b41b8b0bda9c5a4effd6acf4b2a5a7d5b5e43fbaca0da
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 33
  succeeded: 33
  failed_urls: []
notion_page_id: 44475244-d011-81c5-be1a-f090189090b9
ioc: null
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c9cebf534fc2b50.jpg)

## Introduction

A command-and-control (C2) server is a key part of almost every attack. It lets attackers communicate with the malware, advance the attack, and control the infected host. Attackers use a range of techniques to make C2 traffic harder to detect. In this article, we look at how C2 servers and infected endpoints communicate, from the most common methods to rare and unusual ones. We also give examples of tools that implement each method and show how those methods are used in real-world attacks.

## Reverse connection

A reverse connection is one of the most common ways malware communicates with a C2 server during initial infection. In this setup, the client initiates the connection to the C2 server and keeps it open during long sessions. Attackers use this method because it’s easy to implement. It also helps attackers bypass network restrictions. Because the reverse connection is outbound, it can slip past some security controls, such as firewalls that allow outbound traffic on common ports.

[![Reverse connection flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/10af992758ccbb1d.png "1_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28082923/1_EN.png)

Reverse connection flow

As the diagram shows, the infected client initiates communication with the C2 server. The connection can start as soon as the malware runs or after a delay.

### Framework examples

Let’s look at the network traffic a reverse connection generates. For this example, we’ll use a staged reverse TCP payload from the Metasploit C2 framework.

[![Sample network traffic from a reverse connection](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/64c36e7c8e4fdb98.png "how-malware-communicates-with-c2-servers2")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28083046/how-malware-communicates-with-c2-servers2.png)

Sample network traffic from a reverse connection

A telltale sign of a reverse connection is that the traffic specifies which shell will be used for communication. You can use this information to write detection rules that spot this kind of activity on the network. Here’s what that looks like in the [Kaspersky Anti Targeted Attack (KATA)](https://www.kaspersky.com/enterprise-security/anti-targeted-attack-platform?icid=gl_sl_post-kata_sm-team_839dfa6f6cbc16e1) interface:

[![Reverse connection detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a4c1ab9f8c7b8cdc.png "how-malware-communicates-with-c2-servers3")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28083121/how-malware-communicates-with-c2-servers3.png)

Reverse connection detection in KATA

### Attack examples

As noted earlier, attackers commonly use this method to communicate with C2 servers. The [Hacking Cat group’s attacks](https://securelist.ru/tr/hacking-cat/117062/) are one example (article in Russian). In its campaigns, the group used a classic reverse shell written in Go. The attackers used the shell to connect to the C2 server over WebSocket.

The group later developed this basic reverse shell into a more advanced tool called Gorilla RAT, which kept the same C2 address. The Gorilla RAT agent multiplexes TCP tunnels over a single WebSocket session, forwarding the operator’s connections to services on the victim’s internal network, such as RDP. The same channel transfers files as Base64-encoded payloads in JSON messages and carries commands for controlling the infected system through VNC. In effect, this behaves like a bind connection (covered next): the outbound channel is just the transport the operator uses to reach services running and maintained on the target host.

## Bind connection

A bind connection, where the malware binds to a socket, is a less common way to communicate with a C2 server because of certain limitations. Here, the malware sets up everything needed to communicate with the server: it opens ports, creates sockets, and keeps them active. The attacker then initiates a connection to the victim’s system. Attackers rarely use this method because it often requires configuration changes on the victim’s system, which makes the activity easier for security tools to detect. NAT is another limitation because it can block inbound connections from outside the network.

[![Bind connection flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/34a43411dfcfb5cd.png "2_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28083732/2_EN.png)

Bind connection flow

As the diagram shows, once the malware starts, it runs the server side of the connection on the target host. The attacker then connects, establishing a session.

### Framework examples

Let’s look at the network traffic this communication method generates. As before, we’ll use a bind TCP payload from the Metasploit C2 framework.

[![Sample network traffic from a bind connection](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/668eba231f52cf3e.png "how-malware-communicates-with-c2-servers5")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28083827/how-malware-communicates-with-c2-servers5.png)

Sample network traffic from a bind connection

When you analyze the network traffic, you can spot telltale artifacts in requests that show a bind connection is being set up. You can use this information to write a detection rule that spots similar activity on the network. Here’s what that looks like in the KATA interface:

[![Bind connection detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8c35adc7f24d93ec.png "how-malware-communicates-with-c2-servers6")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28083940/how-malware-communicates-with-c2-servers6.png)

Bind connection detection in KATA

### Attack examples

Firewalls and NAT often block bind connections in modern enterprise environments, so attackers adapt the technique. For example, they turn to traffic tunneling. This makes it possible to emulate bind connection logic without triggering perimeter defenses.

The [4BID group](https://securelist.com/tr/hacktivists-broaden-attack-geography/120115/) is a case in point: it used Dev Tunnels, a tool designed to securely expose developers’ local servers to the internet.

Here’s how the compromise worked: the attackers used custom scripts to check whether the tool was already on the system and download it if needed. When Dev Tunnels started, it generated a unique authorization code and a link for signing in through a browser. Both were saved to a text file on the compromised machine.

In its final and most important step, the script automatically opened ports and created the tunnel. This gave the attackers reliable, direct access to the compromised host from outside the network, with the connection disguised as legitimate Microsoft traffic. In effect, it worked like a classic bind shell.

## Beaconing

Beaconing is one of the most common ways agents communicate with a C2 server. What sets beaconing apart is that the agent checks in periodically, typically at fixed or randomized intervals. The server usually queues tasks, and the agent retrieves them the next time it connects. This way, the operator doesn’t have to connect right after infection. The server may be unreachable at that point, either because it has been blocked or because it’s deliberately kept offline to lower the odds of the payload being detected.

The following diagram shows how this type of communication works.

[![Beaconing flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/65b8fa352bf060fc.png "3_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084059/3_EN.png)

Beaconing flow

As the diagram shows, the infected host sends requests to the server at regular intervals. Once the server is available, it responds to the host and communication begins.

### Framework examples

Let’s see how beaconing shows up in network traffic. For this example, we’ll use a basic HTTP agent from the AdaptixC2 framework. To make the pattern easy to see, we’ll start with a basic listener configuration: a fixed check-in interval, no detection evasion techniques, and no operational security (OPSEC) measures.

[![Example of beaconing over HTTP](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/33496f30b438ada6.png "how-malware-communicates-with-c2-servers8")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084147/how-malware-communicates-with-c2-servers8.png)

Example of beaconing over HTTP

The agent checks in with the C2 server to retrieve its assigned tasks and send back any results it has collected. This exchange lets the operator control the agent through a series of separate check-ins.

When check-ins occur at fixed intervals, they form a clear pattern. If the requests also share the same structure, that pattern can indicate beaconing.

[![Example of beaconing at four-second intervals](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4dc4875f62da64c3.png "how-malware-communicates-with-c2-servers9")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084250/how-malware-communicates-with-c2-servers9.png)

Example of beaconing at four-second intervals

Regular timing alone doesn’t prove that traffic is malicious. Legitimate applications can behave the same way when they send periodic requests to signal that they’re still running.

To make the timing less regular, agents can use jitter, a setting that randomly varies the delay between requests. Instead of waiting for a fixed period, the agent picks a delay within the configured range. This makes it harder to detect beaconing by comparing request intervals.

[![Requests with jitter](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2284cd960c5fb5e9.png "how-malware-communicates-with-c2-servers10")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084349/how-malware-communicates-with-c2-servers10.png)

Requests with jitter

Jitter changes the timing, but other signs of automated communication can remain. So it’s worth looking at check-in intervals alongside other signals, such as how long the activity lasts and how much data is transferred. If you have access to the HTTP content, you should also examine the structure of requests and responses. Together, these observations help you judge how suspicious the communication is, even when the intervals aren’t identical.

[![Beaconing detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2f055c64af60edec.png "how-malware-communicates-with-c2-servers11")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084424/how-malware-communicates-with-c2-servers11.png)

Beaconing detection in KATA

### Attack examples

In addition to AdaptixC2, attackers often use the better-known Cobalt Strike framework, whose agent also beacons when communicating. One example is the [Notepad++ supply chain attack](https://securelist.com/tr/notepad-supply-chain-attack/120106/), which used Cobalt Strike Beacon. This is a lightweight, asynchronous post-exploitation agent that gives operators control over a compromised system. Its architecture is built around communication between the target machine and a central C2 server. Beacon spends most of its time asleep. It wakes up periodically to check the server for queued tasks, runs them, and sends back the results. To complicate analysis, the jitter setting makes connection intervals unpredictable.

A key feature of Beacon is its support for Malleable C2 profiles, which offer flexible ways to encode and disguise network traffic so it resembles legitimate requests to popular services. Beacon carries out operations entirely in memory. It can inject code into legitimate Windows processes and run Beacon Object Files (BOFs), small pieces of C code that execute without accessing the disk or creating new processes. This gives the agent a wide range of capabilities while keeping it stealthy and leaving few artifacts on the system.

## Living-off-the-land C2

How often the agent checks in matters, but so does the infrastructure that carries the C2 traffic. Another option is to route C2 traffic through legitimate third-party services while keeping the beaconing traits described above.

Living-off-the-land C2 (LOLC2) is a technique that uses legitimate third-party services to communicate with a C2 server. That way, seemingly harmless services become part of the attackers’ C2 infrastructure.

Which platform attackers pick depends on whether the agent can reach it and whether it lets them post and read data. Messaging apps, file storage services, collaborative development platforms, and other services can all serve this purpose. Attackers use built-in features such as messaging, file storage, posting, and API access to deliver tasks to the agent and return results to the operator. An API makes the exchange easier to automate, but it isn’t required. Depending on the setup, the service can support either one-way or two-way communication.

In one scenario, the operator and agent exchange data through content posted on the service. The operator posts a task, and the agent reads and executes it. The agent then posts the result for the operator to retrieve later. The C2 server still controls the agent, but the agent doesn’t need to connect to it directly: tasks and results pass through the platform’s built-in features.

[![LOLC2 communication flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72ef3093402f0fd2.png "4_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084545/4_EN.png)

LOLC2 communication flow

### Framework examples

To show how this method works, we’ll use the Mythic framework and the Athena agent with the GitHub C2 profile. We’ll cover only the basics of this LOLC2 method. For a detailed analysis of this and other profiles, see the [article on the Mythic framework](https://securelist.com/tr/detecting-mythic-in-network-traffic/120035/).

The GitHub profile uses two of the platform’s built-in features for communication between the agent and the Mythic C2 server: issue comments and files in a designated repository. GitHub stores these messages and uses webhooks to notify the profile’s server-side component of new events. This turns the platform into a single C2 channel linking the agent and the Mythic server.

The profile uses two issues to exchange messages through comments: one for messages from the agent and the other for messages from the profile’s server-side component. The comments contain the messages that the agent and the Mythic server process.

[![Example of a Mythic agent communicating with a C2 server through GitHub](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e918aa521d562d0.png "how-malware-communicates-with-c2-servers13")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084711/how-malware-communicates-with-c2-servers13.png)

Example of a Mythic agent communicating with a C2 server through GitHub

[![Decoded agent message, with the AES-encrypted portion following the UID](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a59107eb15a30d78.png "how-malware-communicates-with-c2-servers14")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084738/how-malware-communicates-with-c2-servers14.png)

Decoded agent message, with the AES-encrypted portion following the UID

At first glance, this activity can look like normal repository use and raise no suspicion. To detect this kind of communication, you need to look at several signals together: the sequence of requests to the same repository, the characteristics of the objects created, and the structure of the messages exchanged. Individual signals can also occur in legitimate activity, but together they can indicate that a specific C2 profile is in use.

The example below shows how KATA detects LOLC2 activity.

[![LOLC2 detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e93988db0644811.png "how-malware-communicates-with-c2-servers15")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28084809/how-malware-communicates-with-c2-servers15.png)

LOLC2 detection in KATA

### Attack examples

Besides GitHub, attackers often use Telegram for LOLC2: the messaging app has extensive features for building bots. Firewalls also rarely block traffic to Telegram servers because the app is widely and legitimately used at work. Attackers often exploit this.

One example is [recent activity by the Armored Likho group](https://securelist.ru/tr/armored-likho-campaigns-with-busysnake-rat-and-kharon-rat/116658/) (article in Russian). The attackers created BusySnake RAT, a tool that communicated with its C2 server through Telegram. In the cases we investigated, the malicious payload was delivered through DLL sideloading: a legitimate process was forced to load a modified library that decrypted embedded configuration data and launched the stager.

After setting up the environment, the stager launched a Telegram bot in polling mode. To prevent takeover or analysis by researchers, the bot strictly filtered incoming messages: it checked each request’s `user_id` against the hardcoded `ADMIN_ID` in its configuration. Only if the check passed would the bot accept the `/start` command or arbitrary text messages, treating them as instructions to run in the compromised host’s command shell.

## Dead drop resolver

Attackers can use a legitimate service not only to transmit commands and results but also to publish the address of their C2 infrastructure. This technique is known as a dead drop resolver (DDR). The attacker posts the C2 server address on a legitimate third-party service. The address can appear anywhere on the service: in a post, a comment, a profile status, or a file in a Git repository. The agent retrieves the address from the resource, decodes or decrypts it if needed, and uses it to connect to the C2 infrastructure.

This way, the legitimate service tells the agent where to find the C2 server. By changing the published data, the attacker can redirect agents to different infrastructure without updating their executables.

The following diagram shows how this works.

[![Dead drop resolver communication flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b77aa47b4b636e9.png "5_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085039/5_EN.png)

Dead drop resolver communication flow

As the diagram shows, once the malware starts, it requests information from a legitimate third-party service, then begins communicating with the C2 server.

### Framework examples

Let’s look at the network traffic from a sample that uses a dead drop resolver. We’ll trace how the agent retrieves the C2 address from a legitimate service and then communicates with the C2 infrastructure.

In this example, GitHub Gist serves as the dead drop resolver: a file hosted on the service provides the address the agent uses to connect to the C2 infrastructure. The agent already knows which resource to query for the C2 server address.

In network traffic, communication with the DDR shows up as a sequence of requests from the agent. A request to GitHub Gist alone doesn’t reveal what the downloaded content is for. But when the same agent then connects to the address in the response, it ties the two stages together and reveals the intermediate resource’s role.

[![Retrieving the C2 server address](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b4c5316aa14bdfb5.png "how-malware-communicates-with-c2-servers17")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085404/how-malware-communicates-with-c2-servers17.png)

Retrieving the C2 server address

In this case, the ngrok URL points to an external tunnel that the agent can use to connect to the C2 server. Once the agent has the tunnel endpoint address, it starts beaconing as described earlier: it sends requests to the C2 server at set intervals.

[![Agent beaconing](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4ecdb008095eb938.png "how-malware-communicates-with-c2-servers18")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085440/how-malware-communicates-with-c2-servers18.png)

Agent beaconing

In short, what sets this approach apart is how the agent obtains the C2 address. After that, communication follows one of the patterns described earlier in the article.

The malware uses an intermediary service to look up its C2 address, but its message structure and communication patterns remain the same. For example, KATA detects activity from a Havoc agent that uses DDR based on indicators specific to the framework.

[![Dead drop resolver detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/38d4517edb3eb0cb.png "how-malware-communicates-with-c2-servers19")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085507/how-malware-communicates-with-c2-servers19.png)

Dead drop resolver detection in KATA

### Attack examples

[PassiveNeuron’s](https://securelist.com/passiveneuron-campaign-with-apt-implants-and-cobalt-strike/117745/) activity is a clear example of DDR in action. In the 2024 samples, the NeuralExecutor implant read C2 server addresses directly from a hardcoded configuration. In the 2025 versions, the attackers switched to resolving those addresses dynamically through external resources to make their infrastructure more resilient.

In the updated setup, the malware retrieved the contents of a text file from a public GitHub repository. To locate the data, the algorithm scanned the file for two unique string delimiters: `wtyyvZQY` (the start marker) and `stU7BU0R` (the end marker). The malware extracted the string between the markers, decoded it from Base64, and then decrypted it with AES to obtain the C2 server’s current IP address or domain.

## Peer-to-peer connection

A running agent doesn’t always have the internet access it needs to communicate directly with the C2 server. However, it may be able to reach another host on the same network that runs an agent with access to the C2 server. A peer-to-peer connection lets the agent communicate through an intermediary host instead of connecting directly to the C2 server.

This communication method is often used to control botnets. In this setup, only one node on the network needs a connection to the external C2 server. The other hosts connect to that node and pass commands along the chain. Attackers use this setup to control multiple hosts without exposing all infected machines to detection at once.

[![Peer-to-peer connection flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0185982f6cd1038a.png "6_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085637/6_EN.png)

Peer-to-peer connection flow

### Framework examples

To show how this works, we’ll use a flat network with the following setup:

-   The Mythic C2 server is at 192.168.70.134.
-   Host 1 is at 192.168.70.136.
-   Host 2 is at 192.168.70.133.

Both hosts run the cross-platform Poseidon agent, but the key point is that Host 2 doesn’t communicate directly with the C2 server. We’ll also leave Mythic’s default AES-256 encryption off in this example so we can see the data sent over the network.

The agent on Host 2 waits for a connection from the parent agent on Host 1, which relays traffic between Host 2 and the C2 server.

[![Starting the agent on Host 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7fb5330a8191ffdb.png "how-malware-communicates-with-c2-servers21")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085737/how-malware-communicates-with-c2-servers21.png)

Starting the agent on Host 2

Before establishing the P2P connection, the parent agent needs to connect to the C2 server. In our example, it connects over HTTP.

[![Network traffic between Host 1 and the C2 server](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a5de92e855294c7c.png "how-malware-communicates-with-c2-servers22")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085809/how-malware-communicates-with-c2-servers22.png)

Network traffic between Host 1 and the C2 server

When the agent successfully communicates with the C2 server, we see a block of Base64-encoded data in the network traffic, a pattern typical of Mythic agents. Decoding the data reveals the agent’s familiar message structure.

```
513e38d5-b224-49e9-acbd-dcc032f7eab9{"action":"get_tasking","tasking_size":-1}
```

In this setup, Host 1 communicates directly with the C2 server. Host 2 waits for the agent on Host 1 to connect so it can communicate with the C2 server through that agent. To set this up, we use the C2 server to initiate a connection from the agent on Host 1 to the agent on Host 2.

[![Initiating the peer-to-peer connection](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0b33038ec4f93518.png "how-malware-communicates-with-c2-servers23")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085857/how-malware-communicates-with-c2-servers23.png)

Initiating the peer-to-peer connection

Once the peer-to-peer connection is established, the agent on Host 1 connects to the agent on Host 2 over TCP.

[![Network traffic from the peer-to-peer connection](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b09486e6f7ea1f1e.png "how-malware-communicates-with-c2-servers24")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085925/how-malware-communicates-with-c2-servers24.png)

Network traffic from the peer-to-peer connection

This lets Host 2 communicate with the C2 server through the agent on Host 1. Attackers can use this setup to run commands, collect data, or perform other operations. All communication takes place without a direct connection between Host 2 and the C2 server.

The network traffic again shows a familiar block of Base64-encoded data. Once decoded, it looks like this:

[![Agent communication with the C2 server through an intermediary agent](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e8ec37ca617ab7b.png "how-malware-communicates-with-c2-servers25")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28085952/how-malware-communicates-with-c2-servers25.png)

Agent communication with the C2 server through an intermediary agent

You can use these artifacts to write a detection rule. Here’s what a KATA alert looks like:

[![Peer-to-peer agent detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/78f5abfffdb03293.png "how-malware-communicates-with-c2-servers26")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090024/how-malware-communicates-with-c2-servers26.png)

Peer-to-peer agent detection in KATA

### Attack examples

Attackers use a compromised perimeter host as a bidirectional proxy gateway. In some cases, this lets them bypass strict firewall and internal network segmentation rules because the trusted process itself initiates the key outbound connections from inside the network rather than from outside.

In modern targeted attacks, however, P2P communication has evolved from simple message exchange into a sophisticated way to redirect traffic, known as pivoting. For example, the [Storm-2603](https://securelist.com/storm-2603-fileless-toolshell-attack/121467/) group exploited Microsoft SharePoint vulnerabilities to deploy a fileless web shell directly in the memory of an IIS worker process. The web shell’s main component is a custom module called `G.cs` that runs in memory.

Rather than opening conventional reverse shells, the module intercepted HTTP requests and dynamically opened direct TCP connections to arbitrary hosts on the victim’s internal network, such as domain controllers or internal database servers.

The malicious module linked the sockets for the new internal TCP connection to the HTTP read and write channels. This let it relay traffic in both directions between the attacker and the target. To keep tunnel throughput high and avoid disrupting the legitimate web service carrying the tunneled traffic, the malware programmatically changed the.NET `ThreadPool` settings to raise the limits on concurrent operations. This gave the attackers interactive access to deeply isolated infrastructure segments while making all their P2P activity look like legitimate traffic from a trusted web application.

## Traffic proxying

We’ve looked at how agents communicate without a direct connection to the C2 server. This can also be viewed as request proxying, but indirect communication doesn’t always require agents. Traffic proxying means routing data between a compromised host and a C2 server through an intermediary proxy server or a chain of proxies.

On the infected host, only connections to the proxy server’s address are visible. There are no direct connections to the C2 server.

The key feature of this approach is that it hides the actual address of the attacker’s C2 infrastructure from network monitoring tools. This setup makes it harder to identify the C2 infrastructure through network traffic analysis because the observed destination address doesn’t necessarily belong to the attacker. Legitimate proxy services, cloud platforms, and common network protocols complicate detection even further.

[![Proxy communication flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c59c77bf24ca5d91.png "7_EN")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090134/7_EN.png)

Proxy communication flow

Let’s look at some common ways attackers use proxies for this.

### Domain fronting

This technique disguises network traffic by using one domain name at certain stages of connection setup and a different one as the actual destination of the HTTP request.

Classic domain fronting relies on a content delivery network (CDN) or another intermediary HTTP service. The client specifies one domain when establishing the TLS connection, but the HTTP request can specify a different domain in the `Host` header (HTTP/1.1) or the `:authority` pseudo-header (HTTP/2). If the intermediary allows this mismatch, it can route the request to another resource on the same CDN, where the attacker’s infrastructure actually sits.

Modern CDN providers often restrict or block classic domain fronting altogether. Domain fronting can also be detected by checking for mismatches between the TLS Server Name Indication (SNI) extension and the HTTP `Host` header, and by analyzing HTTP traffic patterns, certificates, and connection behavior.

So domain fronting isn’t a universal proxying technique: whether it works depends on the provider’s routing behavior and policies.

[![Example of domain fronting in network traffic](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eacd49bddd2ebeea.png "how-malware-communicates-with-c2-servers28")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090244/how-malware-communicates-with-c2-servers28.png)

Example of domain fronting in network traffic

The screenshot shows a DNS lookup for one domain. Once the IP address was returned, the HTTP `Host` header specified a different domain hosted at that same IP address, so the HTTP request went to the second domain.

Security solutions can effectively detect domain fronting by looking for the mismatches described above. The example below shows how KATA detects this traffic.

[![Domain fronting detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d455df6a07ba4ece.png "how-malware-communicates-with-c2-servers29")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090332/how-malware-communicates-with-c2-servers29.png)

Domain fronting detection in KATA

### SOCKS

SOCKS is a network proxy protocol that relays traffic between a client and a remote resource through an intermediary server. Unlike an HTTP proxy, SOCKS operates at a lower layer and isn’t tied to a specific application protocol.

The most common versions are SOCKS4 and SOCKS5. SOCKS5 supports TCP connections, UDP datagrams, and several authentication methods.

SOCKS doesn’t encrypt traffic on its own, so data confidentiality depends on additional protocols.

[![HTTP-over-SOCKS5 connection setup and initial data transfer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e0c78606126f4190.png "how-malware-communicates-with-c2-servers30")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090411/how-malware-communicates-with-c2-servers30.png)

HTTP-over-SOCKS5 connection setup and initial data transfer

The screenshot below shows the structure of the first packet in a SOCKS5 handshake.

[![First packet in a SOCKS5 handshake](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e7f9625e84876337.png "how-malware-communicates-with-c2-servers31")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090432/how-malware-communicates-with-c2-servers31.png)

First packet in a SOCKS5 handshake

You can use this packet structure to write a rule that detects SOCKS5 connections.

[![SOCKS detection in KATA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2a20c8a521b79388.png "how-malware-communicates-with-c2-servers32")](https://securelist-media.kasperskycontenthub.com/wp-content/uploads/2026/12/28090457/how-malware-communicates-with-c2-servers32.png)

SOCKS detection in KATA

### Attack examples

[Recent activity by the Arra Ghouls group](https://securelist.ru/tr/new-cyber-threat-arra-ghouls-attacks-russian-organizations/117588/) (article in Russian) shows how attackers use proxies to hide the real address of a C2 server. Instead of connecting directly to the primary C2 server, the Arra RAT backdoor routed its traffic through an intermediary proxy. The proxy acted as a buffer: it accepted the outbound connection from the victim’s system and transparently forwarded it to the actual Havoc C2 server, which listened on internal port 4444. This completely hid the real IP address of the attackers’ infrastructure from direct scans.

The setup worked by encapsulating multiplexed TCP traffic in HTTP requests. To keep the connection stable, the Trojan opened an outbound TCP channel to the proxy server with a 10-second timeout, using URI endpoints such as `/tunnel/push?id={client_id}` and `/tunnel?id={client_id}`. All control traffic between the agent and the server was also encrypted, so conventional firewalls and proxies couldn’t read it through deep packet inspection or man-in-the-middle interception. As a result, the victim’s network monitoring tools saw only seemingly legitimate HTTP traffic to the redirector’s external IP address.

## Conclusion

We examined the main ways C2 servers communicate with infected hosts, from conventional approaches that are easy to implement to more complex and sophisticated techniques.

As we’ve seen, the evolution of command-and-control methods directly reflects advances in defenses. In the early days of cybercrime, attackers could get by with a simple reverse connection on a nonstandard port. Today, a successful attack means blending in with legitimate network traffic, using cloud services and messaging apps, and even adopting decentralized architectures that eliminate direct contact with the attacker’s infrastructure.

Here are the key findings from our research:

1.  No single C2 communication method works in every situation. Attackers choose an approach based on the malware they’re using and the characteristics of the target infrastructure.
2.  Modern attacks use hybrid setups. Attackers rarely rely on a single method. Combining techniques makes the C2 channel harder to detect and block. One example is using legitimate web services as dead drop resolvers before switching to living-off-the-land techniques.
3.  The line between malicious and legitimate activity is blurring. When attackers send commands through popular cloud platforms, CDNs, messaging apps, and enterprise protocols, traditional signature- and reputation-based network detection becomes ineffective.

Security professionals therefore need to move beyond perimeter defenses to deeper behavioral analysis. To detect modern C2 channels, you need to watch for behavioral anomalies, analyze encrypted traffic with TLS inspection, monitor DNS queries, and flag unusual communication between internal hosts.

Understanding how each of these methods works is the first and most important step toward effective detection and response. It helps security teams build a sound defense strategy and respond to incidents promptly.
