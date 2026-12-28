---
title: How to Export VulnCheck Canary Data to VictoriaLogs
source: https://www.vulncheck.com/blog/vlogs_tutorial
source_host: www.vulncheck.com
clip_date: 2026-12-29T00:04:15+08:00
trace_id: afeb461f-0ff6-418c-b212-602d736122de
content_hash: 5fdde681efc5e15e0bbbbaad01e2c85bf2933a189ba6fd5be83e349e36f0374a
status: synced
tags: []
series: null
feed_source: VulnCheck·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 15
  succeeded: 15
  failed_urls: []
notion_page_id: 44475244-d011-81f3-b011-e1f093543798
ioc:
  cves:
    - CVE-2026-142748
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Join your Local Birdwatchers

Hello Again! [In my last missive](https://www.vulncheck.com/blog/adversarys-perspective), I unleashed a tidal wave of data upon you based on observations in our Canary data. All I did was sort out unique HTTP URLs that were being requested by attackers, and that was enough to kickstart my investigation. *But how did I get there?*

I have several friends and colleagues on social media, and I asked them about logging platforms. Specifically, logging platforms that are as close to free and/or open-source as I could get, since this was going to be a project I would need to spin up locally to support my investigations. Someone had mentioned VictoriaLogs to me. *"Never heard of that one before. Let's go take a look."*

## Intro to VictoriaLogs

VictoriaLogs, by [VictoriaMetrics](https://victoriametrics.com/), is a free,open-source (Apache 2.0 license) logging platform that’s easy to set up. You can install it via a standalone binary, a Docker container, or by compiling from source. The pre-built binaries, written in Go, boast compatibility with a wide range of operating systems and hardware platforms. They claim VictoriaLogs can run on anything from a Raspberry Pi all the way up to multi-host clusters.

They claim compatibility with a wide variety of logging sources, but what's really important to us is the ability for it to import JSON data, the output format for VulnCheck Canary logs. We'll talk more about that in a minute.

## Installing VictoriaLogs

VictoriaMetrics has some [easy to follow instructions](https://docs.victoriametrics.com/victorialogs/quickstart/#how-to-install-and-run-victorialogs) that amount to:

-   wget/curl the correct binary for your OS and hardware platform
-   execute the binary
-   HTTP console is on port 9428/tcp

We'll go a little further than that, because there are some things not covered by the quick start guide (nor could I find them anywhere in the documentation) that need to be addressed to get the most functionality out of VictoriaLogs.

For this tutorial, I spun up a Debian 13 Linux VM in my homelab with the following specs:

-   4 CPU cores
-   8GB RAM
-   300GB Disk Space

![Figure 1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3e8a1257efe11030.png)

> Fig. 1: For those playing along at home, I recommend a host with at least 4 CPU cores, 8GB of RAM and 300GB of disk space to give yourself plenty of breathing room. As always, you can add more resources if this system is going to be a permanent fixture, or choose another OS/Distro that meets your needs/requirements. I'll be operating on the assumption that you're running a Debian-like Linux distro (Ubuntu, Debian, etc.) on x86-64 hardware going forward.

So rather than following the quick start guide, I'm going to run you through another excellent guide I found by Anurag Singh over at [hostmycode](https://www.hostmycode.com/tutorials/install-and-configure-victorialogs-on-ubuntu), with a couple of slight changes to work around some quirks I ran into during my initial installation, so you don't have to deal with them. As it is with almost anything fun on Linux, you'll need `root`, `su`, or `sudo` access to run most of these commands. Log in to your host (I recommend SSH over console access) and run the following commands:

```md
useradd --system --no-create-home --shell /usr/sbin/nologin victorialogs
mkdir -p /opt/victorialogs /var/lib/victorialogs  
chown -R victorialogs:victorialogs /opt/victorialogs /var/lib/victorialogs
```

So far, we're running the same commands as the hostmycode tutorial. The purpose of these commands is to create a `victorialogs` user so we can run the VictoriaLogs service as a non-root user, as it should. These commands create a `victorialogs` user without a home directory, with the user's login shell set to `nologin`. Then we create `/opt/victorialogs`, and `/var/lib/victorialogs` (where the data will live), and grant ownership of those directories to the `victorialogs` user and group.

![Figure 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7af00735b26f2aa7.png)

> Fig. 2: These commands create a restricted `victorialogs` user to run the VictoriaLogs services and grant that user permission to access the directories where the service data will live.

Next, we move to the `/opt/victorialogs` directory, grab the binary installation package and unpack it:

```md
cd /opt /victorialogs  
wget https://github.com/VictoriaMetrics/VictoriaLogs/releases/download/v1.56.0/victoria-logs-linux-amd64-v1.56.0.tar.gz  
tar -xzvf victoria-logs-linux-amd64-v1.56.0.tar.gz
```

**Note:** At the time of publishing (December 2026), version 1.56.0 is the latest and greatest version available. Be sure to check out the [releases](http://github.com/VictoriaMetrics/Victorialogs/releases/) page on the VictoriaLogs GitHub for the latest stable release, as well as for binary packages for different operating systems and hardware platforms as necessary.

![Figure 3](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/006b6febf9643fe4.png)

> Fig. 3: Next, we change directories to `/opt/victorialogs`, grab the latest version from the GitHub releases page for linux-amd64, then decompress the `.tar.gz` file we just downloaded. This will drop the binary `victoria-logs-prod` into `/opt/victorialogs`.

Okay, now we're going to deviate from the hostmycode tutorial ever so slightly. In the `/opt/victorialogs` directory, run the following commands:

```md
mkdir ssl
cd ssl
openssl req -newkey rsa:4096 -x509 -sha256 -days 3650 -noenc -out vl.crt -keyout vl.key
chown -R victorialogs:victorialogs /opt/victorialogs
```

Yup, we're creating a self-signed SSL certificate for the victorialogs web interface. Answer the prompts from the openssl command to generate the certificate `vl.crt` and the key `vl.key`. I'll cover why we generated a self-signed SSL cert a little later. Next, we need to change ownership of all these new files to the victorialogs user and group so the VictoriaLogs user can be access them later.

![Figure 4](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c55a6e3ca48bac1.png)

> Fig. 4: Next, we'll generate a self-signed SSL certificate so the web interface can be accessed over HTTPS. I'll explain why we had to do this later. Trust me, It'll save you some headaches. When we're done, we re-run the `chown -R /opt/victorialogs` to ensure the victorialogs user has access to all of the new files and directories.

Something the quickstart guide never covered that is kind of a big deal is: *How do I daemonize this service so it can survive a reboot?* The hostmycode tutorial covers this with a `victorialogs.service` file, and we'll be modifying it ever so slightly. Using your preferred text editor, create the file `/etc/systemd/system/victorialogs.service`:

```md
[Unit]
Description=VictoriaLogs Service
After=network.target

[Service]
User=victorialogs
Group=victorialogs
ExecStart=/opt/victorialogs/victoria-logs-prod \
  -storageDataPath=/var/lib/victorialogs \
  -retentionPeriod=1y \
  -httpListenAddr=:9428 \
  -tls \
  -tlsCertFile=/opt/victorialogs/ssl/vl.crt \
  -tlsKeyFile=/opt/victorialogs/ssl/vl.key \
  -loggerFormat=json \
  -delete.enable
Restart=on-failure

[Install]  
WantedBy=multi-user.target
```

Then run:

```md
systemctl daemon-reload
systemctl enable --now victorialogs
systemctl status victorialogs
```

The systemd service file above tells victorialogs to run as the victorialogs user and group after initialization. The series of arguments on the `ExecStart` line defines:

-   Where the data is stored (`-storageDataPath=/var/lib/victorialogs`)
-   How long the data should be retained (`-retentionPeriod=1y`)
-   The port that the HTTP/HTTPS service will be listening on for both log ingestion and access to the web interface (`-httpListenAddr=:9428`)
-   We want HTTPS (`-tls`)
-   Where the SSL certificate and key file can be found (`-tlsCertFile`, `-tlsKeyFile`)
-   Generated logs will be in JSON format (`-loggerValue=json`)
-   Finally, enable data deletion in the volume if you want to removeold data before the retention value expires, or if you have duplicate data and need to delete it (`-delete.enable`).

These aren't the only configuration options for the server but, truth be told, the documentation is a bit lacking. If you'd like to know more about what options are available, you're better off running:

`/opt/victorialogs/victoria-logs.prod -h | less`

And reading up on the available options from there. The options I've chosen are just the ones I believe are essential. You're absolutely welcome to modify the service file to better suit your needs.

![Figure 5](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba43025282693ecb.png)

> Fig. 5: Create the `victorialogs.service` file as listed above, then activate the service via `systemctl daemon-reload` and `systemctl enable –now victorialogs`, then check to see if the service is running via `systemctl status victorialogs`. Lights are on; let's go see if anyone is home.

Next up, open your preferred web browser, and point it to:

`https://[victorialogs-system-IP-address]:9428/select/vmui`

If you're using anything resembling a modern browser, you'll get the typical boogeyman warnings about self-signed certificates stealing your potatoes in your sleep, and how you should just say no. But we're *professionals*, and we know better than Mozilla or Google, so we’ll choose the option to proceed anyway.

![Figure 6](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53f6033a4d382c05.png)

> Fig. 6: Okay, now that looks like progress.

### Troubleshooting steps

These aren't all-encompassing, but here are some things to consider if the web interface isn't loading. Start simple, and work your way up.

-   Is the VictoriaLogs host running? Has it, or the hypervisor hosting it, crashed?
-   Do you have network connectivity to the host? Try pinging the host, then use SSH (for Unix-likes) or RDP (for Windows) to verify network connectivity if you're not already connected.
-   Does the `victorialogs` user exist? Does it have permissions to `/var/lib/victorialogs` and `/opt/victorialogs` and ALL of the subdirectories and data underneath?
-   What does `ss -antp` reveal on the victorialogs host? Is port 9428/tcp listening?
-   If you've verified the SSL certificate and key are present, and have correct file ownership, check that your browser is specifically connected to `https://[victorialogs system]:9428`.
-   What does `systemctl status victorialogs.service` tell you? Are there errors? Might need to use `journalctl` to see if there are any more clues if the service failed to start
-   Check that each `ExecStart` argument for `victoria-logs-prod` in `/etc/systemd/system/victorialogs.service` has a backslash (`\`) at the end of the line, except for the very last argument. If there is no backslash, that argument, and all of the arguments after, will not be interpreted by systemd correctly.
-   Check that `-tlsKeyFile` and `-tlsCertFile` are pointing to the correct filenames in the correct location (`/opt/victorialogs/ssl/vl.key` and `/opt/victorialogs/ssl/vl.crt`, respectively)

## VulnCheck Canary Logs

Now, for this next step, I'm gonna assume that you're familiar with the process necessary to grab Canary log backups from the VulnCheck API. If you're not, you might want to make yourself familiar with our documentation:

General Documentation: [https://docs.vulncheck.com/](https://docs.vulncheck.com/) API Documentation: [https://docs.vulncheck.com/api/v3](https://docs.vulncheck.com/api/v3)

I'll give you the lightning start tutorial:

-   Log in to console.vulncheck.com
-   Request [https://api.vulncheck.com/v3/backup/vulncheck-canaries-90d](https://api.vulncheck.com/v3/backup/vulncheck-canaries-90d)
    -   Alternatively: Directly request this same API endpoint, via curl, but use a generated token for the `Authorization: Bearer` header value, per the API documentation.
-   This endpoint generates download links for Canary data from one of several cloud providers, across several availability regions. Select the link closest to your geographic location, then download the 90-day Canary zip file either directly from your victorialogs host or by transfering the resulting zip file to the host. The download links are generated on the fly, and are valid for a limited time.

![ingest](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9c99230ee7c581ab.jpg)

## Ingesting Canary Logs into VictoriaLogs

Now comes the fun part. You have a VictoriaLogs host anda VulnCheck Canary log backup. Now, we have to shovel that data from point A to point B. VictoriaLogs has an API, and as far as I know, it’s the only way to ingest the massive amount of JSON data in the backup file. For this task, I recommend uploading your zip file directly to the VictoriaLogs host, and accessing the ingestion API endpoint directly from localhost. This will rule out any network misbehavior when uploading your logs.

In whatever directory you've chosen to copy the VulnCheck Canary 90-day backup, run the following command:

`unzip -p vulncheck-canaries-90d-1797525984416023112.zip out.json | split -C 32m --filter='curl -k -sS --fail-with-body -X POST --data-binary @- "https://localhost:9428/insert/jsonline?_time_field=timestamp&_msg_field=signature&_stream_fields=dst_country" -o /dev/null && echo "sent chunk $FILE" >&2' - chunk_`

There's quite a bit going on here, so let's break it down: First we're using `unzip` to decompress the `vulncheck-canaries-90d` zip file. We're using the `-p` flag to extract the file `out.json` from the archive and pipe it to stdout. We use a pipe to redirect that to the `split` command. Split cuts the file into 32MB chunks for upload via `curl`. After each chunk upload, we confirm the current chunk uploaded successfully before moving on to the next one. One at a time. Why? If we don't, and the out.json file is large enough that it can't fit in memory, the out-of-memory killer could be invoked and kill the process (or another vital system process, and possibly crash the host). This would result in duplicate data in VictoriaLogs if this process failed. In the curl command, we're telling curl to connect to `https://localhost:9428/insert/jsonline`, with the chunked output as the HTTP POST body. Here are all the URI parameters and what they do:

| Parameter | Value | Meaning |
| --- | --- | --- |
| `_timestamp_field` | `timestamp` | This is the field that VictoriaLogs should parse as a timestamp  <br>for the ingested log lines |
| `_msg_field` | `signature` | VulnCheck Canary logs contain a field named `signature`.  <br>VictoriaLogs needs to map this to its `_msg` key.  <br>We're choosing to tell VictoriaLogs that the \_msg field should  <br>be populated by the value contained in the signature field  <br>for the ingested log lines. |
| `_stream_fields` | `dst_country` | The LogsQL language uses the concept of stream fields to split logs  <br>into unique streams. Think of this key field as a way to cluster activity.  <br>In this case, we're using the Canary log field `dst_country` as a key  <br>that can be used to cluster data into separate streams. Please refer to  <br>[this documentation](https://docs.victoriametrics.com/victorialogs/keyconcepts/#stream-fields) for more details. |

In my experience, a 90-day Canary backup can easily exceed 6GB when fully decompressed. Parsing and sorting that data for querying takes time, so be patient while the command runs and does its thing. When it's done ingesting the data, the terminal prompt will return, and we can go back to the vmui web interface to check whether the data made it in one piece.

### Alternatively, GOTTAGOFAST

We can use GNU parallel to upload the data faster. The order in which the data gets to the VictoriaLogs data store doesn't matter, since we have timestamps to ensure everything is in the correct chronological order when we query it. VictoriaLogs will figure all that out on its own.

If you've already uploaded the data, but want to give this method a try, run this command:

`curl -k -sS -X POST 'https://localhost:9428/delete/run_task' -d 'filter=*'`

This tells VictoriaLogs to create a job to remove entries based on the specified filter. If the filter is just wildcard (`*`), then we're just telling VictoriaLogs to nuke everything. This can take a few minutes to complete. I'd wait about 15-20 minutes to allow the job to complete before continuing. With that out of the way, make sure that GNU parallel is installed on your host (e.g., `apt -y install parallel`), then run the following:

`unzip -p vulncheck-canaries-90d-*.zip out.json | parallel --pipe --block 32M -j4 --joblog ingest.log --halt now,fail=1 "curl -k -sS --fail-with-body -X POST --data-binary @- 'https://localhost:9428/insert/jsonline?_time_field=timestamp&_msg_field=signature&_stream_fields=dst_country' -o /dev/null && echo chunk done >&2"`

Not unlike before, we unzip the 90-day Canary zip file, extract out.json, and redirect the output to standard out. From there, we pipe the output to GNU parallel, where we tell it to accept the piped data (`--pipe`), chunk it into 32MB chunks (`--block 32M`), create a log file called `ingest.log` (`--joblog ingest.log`) to track progress, and to curl up the data 4 (`-j4`) threads at a time. The `--halt now,fail=1` argument tells parallel to halt on failure. If you have a beefier system with more memory and/or more CPUs, you can experiment with modifying the `-j` argument to allow more concurrent upload threads.

## Confirming Data Delivery

Open your preferred web browser, and navigate back to `https://[vlogs_host]:9428/select/vmui`. It's time to make sure our data was ingested correctly.

Now for some reason, the default timeframe for the query interface is set to 5 minutes. That won't do, because we're not streaming this data live from the API. In the upper right corner of the VMUI interface, you'll see a box with a clock logo that says Last 5 Minutes. Click on it, and we're going to change that to Last 1 year, just to make sure we haven't missed anything. We only have 90 days worth of data, but it never hurts to be 100% sure we're not leaving any stones unturned.

After changing the timeframe to one year, an explosion of events should appear on the web interface. "How do I make sure all of the data made it up here?" Well, the center of the web interface has a graph labeled "Hits query.” And under that, there is a “Total value.” This tells us how many log lines VictoriaLogs has ingested into its database for the timeframe we've selected. In the case of the zip file I ingested on my host, that's 4,303,697 lines. Do you wanna do a quick parity check? Back in the terminal on your victorialogs host, you can run:

```md
unzip vulncheck-canaries-90d-*.zip
wc -l out.json
```

![Figure 7](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f9a518a5ea0cb1e2.png)

> Fig. 7: Log back into the vmui web interface on the victorialogs host. The first thing you'll need to do is change the timeframe from Last 5 minutes to something a bit bigger. One year will definitely cover all of the data we've uploaded. Once you've changed the timeframe, under the *Query* input box you’ll see a graph labeled *Hits query*. And under that, is a field labeled *Total*. That value indicates the number of records present in the VictoriaLogs database for the timeframe selected. We can compare that number to the number of lines available in the out.json file from an extracted 90-day Canary backup zip file. The two numbers should match.

### So, why did we bother serving all this over HTTPS?

uring the installation phase, I insisted you set up your VictoriaLogs instance to be served over HTTPS. Why? When you're querying for data in VictoriaLogs, there's a good chance you'll want to copy and paste the results from your queries, individual data records, etc. VictoriaLogs even provides a handy button to copy said data to your clipboard. But, if that data isn't being served over HTTPS, most modern web browsers (at least Mozilla Firefox and/or Google Chrome) will throw an absolute fit over "Secure Contexts" and refuse to copy the data to the clipboard. This is not ideal.

![Figure 8](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/815367f70a989a31.png)

> Fig. 8: *Oh hey, this record is cool, interesting and something I might wanna share with my SOC. Let me just click this convenient icon to dump the whole record to my clipboard and nope! Denied.* Are you seeing this pop-up? It's because Google and Mozilla don't trust you to operate a web browser. That is why we're serving the VictoriaLogs web interface over HTTPS: to prevent this feature from getting in your way.

## Wat do? (So what do I do now?)

Okay, so we have:

-   A working VictoriaLogs instance running as an unprivileged user, complete with a systemd service file for persistence, being served over HTTPS
-   A VulnCheck Canary 90-day backup, ingested into VictoriaLogs
-   We confirmed all the data has made it up successfully

From here, the world is your oyster. There is a great deal that can be done with our Canary logs. The format of the logs is based heavily on Suricata's eve.json output, with some unique data fields and other enhancements added. That is, we're logging Suricata IDS alerts to the Canaries, and we also collect a bunch of contextual data related to those alerts. Request types, URIs, User-agents, recorded payloads, etc.

What's really nice is that if you click the Overview tab at the top of the VMUI interface, right below the Hits query graph is another pane that shows all the available field names in the data we just ingested, and how many records include that field. Let's go over VictoriaLogs' LogQL and some examples of different ways to interrogate all of that data we just ingested.

### VictoriaLogs and the LogQL Query Language

VictoriaLogs uses a query language called the [LogsQL Query Language](https://docs.victoriametrics.com/victorialogs/logsql/). I don't consider myself an expert on this subject, but I know enough to generate queries that let me do statistical analysis and bubble up interesting results. Let's start with something relatively simple: a list of requested HTTP URIs sorted by frequency of appearance. On the Query tab of the VMUI interface, in the Query input box, enter the following:

```md
"http.url":"*"
| stats by ("http.url") count() as hits
| rename _msg as signature, "http.url" as url
| fields url, hits
| sort by (hits desc)
```

Next to the Query input box is a field labeled "Limit". VictoriaLogs limits a query to a certain number of returned records. By default, this is only 50 records. That isn't terribly much, huh? The maximum number of records the web interface will let you return in a single query is 10,000. Obviously, we want as many as we can get, so enter 10,000 into the limit box, then click the execute button. The web interface will warn you that you're asking a lot of your browser to handle 10,000 records returned and to be aware that this may cause performance issues. As always, we accept that risk, because we're *professionals*. You'll be greeted with a mountain of data:

![Figure 9](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad7e305bb6b0129e.png)

> Fig. 9: Input your query into the Query input box, crank up the limit to 10,000, except the warning because we live for chaos, and SWEET GOOGLY MOOGLY THAT'S A LOT OF DATA.

So that's a TON of data to work with. Before we go on to manipulating this data, let's take a step back and analyze the query I had you put in to better understand the LogsQL query language a little better:

From top to bottom, `"http.url":"*"` is "find every record that has an http.url field." Then `| stats by ("http.url") count() as hits` sorts the http.url entries into buckets. Identical records are clustered together into hits. If you're familiar with Splunk’s SPL, this is very similar to | stats count by. Next, `rename _msg as signature, "http.url" as url"` does exactly as it says: the \_msg field is renamed to signature (red herring: the \_msg field isn't even used in this query), and http.url is renamed to just url. Next, `| fields url, hits` tells VictoriaLogs that these are the only fields we care about seeing in the results below. Finally, `| sort by (hits desc)` sorts the URLs encountered by number of occurrences, with the most frequent occurrences at the top, descending.

"my god, that's a lot of IoT botnet stuff. I don't care about entries that start with `/shell?`, `/setup.cgi`, or `/@id/__vite`. How do I fix that? Change the `http.url":"*"` section of the query to:

`"http.url":NOT "/shell?*" OR "/setup.cgi*" OR "/@id/__vite*"`

What if you wanted to look for a set of particular HTTP user-agent strings and see what signatures they're triggering? Let's try this instead:

```md
http.http_user_agent:*
| stats by ("http.http_user_agent", _msg) count() as hits
| rename _msg as signature, "http.http_user_agent" as ua
| fields ua, signature, hits
| sort by (hits desc)
```

This query will generate a list of events sorted in order by signature name and user-agent. To nobody's surprise, NemesIIS is still being sprayed anywhere and everywhere, and nobody is shy about using it. Also, a lot of libredtail out there:

![Figure 10](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/278902bef80102b8.png)

> Fig. 10: A lot of NemesIIS ([CVE-2026-142748](https://console.vulncheck.com/cve/CVE-2026-142748)) traffic, of course. But also, some [redtail botnet](https://isc.sans.edu/diary/31568) traffic. Yup, sounds like the internet alright: Exploiting the flavor of the week, but also, cryptocurrency miners, cryptocurrency miners everywhere.

Let's take a moment to pick on agentic offensive frameworks. Specifically, the newest flavor-of-the-week cyber-apocalyptic threat, [Artex](https://github.com/BaaRai/ARTEX). There are [many](https://www.vulncheck.com/blog/hunting-for-artex) [ways](https://community.emergingthreats.net/t/coverage-for-artex-and-agentic-offensive-frameworks-aofs/3623) to spot Artex in web traffic, but let's focus on user-agents. Let's look for events where the HTTP user-agent contains `artex`, `artx`, `ai-` or `-ai` in its name, case-insensitive:

```md
http.http_user_agent:~"(?i)artx|artex|-ai|ai-" NOT http.http_user_agent:~"(?i)mirai"
| stats by ("http.http_user_agent", _msg) count() as hits
| rename _msg as signature, "http.http_user_agent" as ua
| fields ua, hits
| sort by (hits desc)
```

A query that contains a tilde (~) allows users to do a regular expression search. This portion of the query:

`http.http_user_agent:~"(?i)artx|artex|-ai|ai-"`

searches for artx, artex, -ai, or ai-, while this portion:

`NOT http.http_user_agent:~"(?i)mirai|mai-IN"`

filters results that contain the string mirai, case-insensitive, to filter out user-agents that may be related to mirai variant botnets, and user-agents containing the string "mai-IN" (which showed up quite frequently in my results, strangely enough):

![Figure 11](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f74106bf3f1761eb.png)

> Fig. 11: A lot of interesting results to be seen here for sure. Many adversaries are masquerading as user-agents for various AI services. An interesting choice, considering how there are a nonzero number of internet communities and services actively blocking said user-agents.

So, what do I do if I want to see the LEAST frequent results first? You can change the sort portion of the query to:

`| sort by (hits asc)`

and the most unique user-agent strings will be displayed first:

![Figure 12](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3754339d19e965e2.png)

> Fig. 12: Seeing the most popular and common hits is all well and good, but seeing the unique and/or least frequent hits is where all of the really fun and weird stuff lives. You haven't lived until you've seen an automated attack bot vomit its exploit into the user-agent field by accident. How this happens is anyone's guess, but if I had a nickel for every time I've observed it, I wouldn't have a lot of nickels, but I'd definitely have more than one.

The queries above are a couple of examples to get you started. Feel free to experiment and make things way more complicated to really drill down as needed. For example, a recent [VulnCheck blog post](https://www.vulncheck.com/blog/exploitation-activity-targeting-japan) by Patrick Garrity investigated exploitation flows targeting Japan. What if we wanted to do the same in VictoriaLogs? Try this on for size:

```md
dst_country:="JP" "_msg":*
| stats by (_msg, "http.url", src_ip, src_asn, src_as_name, payload) count() as hits
| rename _msg as signature, "http.url" as url
| fields url, src_ip, src_asn, src_as_name, signature, hits, payload
| sort by (hits desc)
```

This query will show you alerts for Canaries in Japanese IP address space. We're then doing a statistical sort by the signature name, target URL, source IP address, source ASN, Name of the source ASN, as well as a dump of the payload sent (in base64, if there is a payload that was captured), and displaying those results from most to least frequent.

Here's another example: [This blog post by divert.cloud](https://divert.cloud/blog/counter-recon-to-nemesiis-ransomware-key) dumps a HUGE number of IPv4 addresses under the Indicators of Compromise section. "I wonder if the VulnCheck Canary network has seen any of these IP addresses as well." Well, wonder no more:

```md
src_ip:in(164.92.213.82, 45.138.12.45, 34.116.82.72, 64.177.59.177, 104.28.195.187, 34.74.131.106, 45.138.12.46, 165.154.254.133, 34.81.44.74, 23.227.203.213, 45.86.153.230, 185.93.89.154, 45.86.153.225, 77.239.124.139, 107.174.228.78, 196.251.102.210, 51.194.112.237, 129.148.40.20, 50.7.252.67, 20.225.51.143, 139.64.164.31, 38.110.1.132, 103.7.117.179, 5.253.57.10, 64.225.77.89, 85.155.15.128, 45.66.35.33, 80.66.66.66, 209.50.169.200, 64.227.73.36, 103.151.172.25, 146.19.49.222, 157.254.222.237, 212.66.51.249, 45.138.12.168, 92.113.115.73, 217.154.63.180, 34.151.179.211, 45.138.12.42, 85.155.15.120, 34.64.83.133, 188.0.175.173, 45.138.12.48, 150.251.32.249, 5.255.123.137, 45.138.12.24, 107.172.10.154, 179.43.183.154, 104.28.227.186, 43.163.227.71, 103.47.145.180, 47.237.85.58, 35.227.17.230, 188.166.61.193, 45.130.253.214, 48.102.239.2, 172.99.188.26, 34.156.195.149, 45.138.12.178, 34.64.71.235, 185.216.105.148, 45.138.12.47, 45.138.12.44, 167.71.2.78, 23.94.74.244, 69.67.151.204, 178.128.246.40, 51.158.203.95, 134.195.197.192, 188.166.120.117, 78.129.222.175, 80.190.78.249, 45.154.230.199, 146.70.113.106, 34.64.51.134, 104.28.248.88, 212.2.236.21, 192.252.180.116, 2.56.122.244, 176.65.149.163, 185.129.61.4, 180.71.194.241, 146.19.69.62, 34.50.32.246, 218.72.77.7, 46.203.52.95, 35.244.94.157, 85.155.15.47, 34.87.220.44, 57.131.138.212, 130.12.182.25, 195.178.110.18, 104.248.198.37, 79.133.42.141, 45.138.12.62)`
| stats by (_msg) count() as hits
|rename _msg as signature
|fields signature, hits
|sort by (hits desc)
```

Now we have a timeline (courtesy of the hits query graph) as to when they were observed, and a list of signatures they've triggered. By the way, they've been observed utilizing more than just CVE-2026-142748 (NemesIIS):

![Figure 13](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7a3b88c545a4072b.png)

> Fig. 13: While these guys have primarily been spraying CVE-2026-142748 (NemsIIS), it isn't the only vulnerability they've been targeting.

We can further modify this query to display HTTP URLS, user-agent strings, associated payloads, etc. Take this information and apply it to other data sources: What attackers are currently throwing themselves against your infrastructure have been spotted in our Canary network? Are you a member of an ISAAC or another threat intelligence community? Plug in the IoCs you get from other sources, and see what we're seeing from those same adversaries.

#### What do I do if I've hit the 10,000 result limit?

As mentioned above, the web interface is limited to returning only 10,000 line results at a time. You might be led to believe that the "Hits" number displayed in the graph on the results screen is the number of lines returned from your query, but it's not: it is the tally of the stats sorted for the fields we're counting by for the query. The field you are looking for is in the results pane and is labeled "Total logs returned." This query only returns about 206 lines. What happens when the results from my query are much larger? What do I do if I want to see everything? The next time you click "execute" to run a search query, pay attention to the notification pop-up that asks you, "Dude, are you sure you wanna return that much data?" There is a link you can click that allows you to return ALL of the results. Clicking it lets youdownload the results as a.csv or.jsonl file. This requires a little more manual operation than you may like, but from there, you can input the results into a spreadsheet application, etc., to get a 100% complete picture of the results, and/or use them with external data visualization tools or scripts.a

![Figure 14](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d922150bf467b821.png)

> Fig. 14: If you need to ensure you have ALL of the results, or want to export them to a.jsonl or.csv file, the warning notification provides a link to export the complete results of the current query. Those results can then be imported into external tools for further analysis and data visualization.

Alternatively,a [CLI client](https://docs.victoriametrics.com/victorialogs/querying/vlogscli/) and an, [API endpoint](https://docs.victoriametrics.com/victorialogs/querying/#command-line) are available for automation.

I hope this tutorial has been helpful. I plan to write tutorials for other common logging/SIEM platforms, but I'd love to hear from our community if there are particular platforms you'd like to see covered. Until then, happy hunting.

\-Tony
