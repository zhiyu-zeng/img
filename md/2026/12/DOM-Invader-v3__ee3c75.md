---
title: DOM Invader v3
source: https://portswigger.net/research/dom-invader-v3
source_host: portswigger.net
clip_date: 2026-12-11T20:33:18+08:00
trace_id: cf46fdc9-7eb0-4f33-975a-e7150c43893d
content_hash: 955e60c4bd0f13143e107ff0a051c9c4be07e3b91a9fd8d7ee7d0861413c0bce
status: synced
tags: []
series: null
feed_source: PortSwigger Research
ai_summary: null
ai_summary_style: null
images_status:
  total: 19
  succeeded: 19
  failed_urls: []
notion_page_id: 43375244-d011-81e6-acf7-e1e2abc99fea
ioc: null
---

## The next invasion

![Cybernetic DOM Invader fires orange targeting beams at pixel aliens, supported by scanner drones, beneath the title 'DOM Invader v3'](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5f27192900d99d0.png)

DOM Invader has been rewritten from the ground up. Version 3 is a new extension, written in TypeScript, that ships in Burp's browser in place of the original. Everything the original did still works: DOM sources and sinks, web messages, and [prototype pollution](https://portswigger.net/web-security/prototype-pollution) sources and gadgets. Every one of the original test cases passes.

On top of that, v3 adds new scans for [DOM clobbering](https://portswigger.net/web-security/dom-based/dom-clobbering), HTML attribute gadgets and URL parameters, and instruments the JSON and XML a page reads. It searches the page's memory, and checks whether an exploit really runs. It also tells you what a page's [Content Security Policy](https://portswigger.net/web-security/cross-site-scripting/content-security-policy) and Trusted Types will do to a finding before you spend time on it. And everything it does can be driven by an AI agent through a command API.

This post walks through what's new. Each section links to the public test cases that show its feature, so you can try it yourself. There are two sets: [DOM Invader's test cases](https://portswigger-labs.net/dom-invader/) , and [its prototype pollution test cases](https://portswigger-labs.net/dom-invader-prototype-pollution/) . Open them in Burp's browser with DOM Invader switched on.

DOM Invader v3 ships in [Burp 2026.12.1](https://portswigger.net/burp/releases/professional-community-2026-12-1).

DOM Invader feature showreal

## Finding DOM XSS, and proving it

The core of DOM Invader hasn't changed: inject the canary into a source, and DOM Invader shows you every sink it reaches. V3 takes it a step further and allows you to confirm a vulnerability.

![A DOM XSS finding: the canary in element.innerHTML, with its Defences verdict, Confirmed, and Exploit, Confirm and Show](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b06eb4a5ef310c52.png)

Confirm opens the finding's exploit in a background tab and waits for its payload to run. The payload's alert carries a number only that run knows, so a confirmation can't come from anything else. The finding is then marked Confirmed, Not confirmed (it didn't run in time: it may need a click, or the value is encoded or blocked), or Can't confirm. Exploit gives you the proof of concept, with the payload the sink needs: a script that loads a URL gets `data:,alert(1)`, since a `javascript:` URL doesn't run there. Show scrolls to the element and highlights it.

Try it: [augmented-dom-innerhtml](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-innerhtml/?x=) , with your canary in?x=. [augmented-dom-jquery](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-jquery/) and the other augmented-dom- test cases cover more sinks.

### Will CSP or Trusted Types stop it?

Every sink that can lead to script now has a Defences verdict. It says what the frame's Content Security Policy and Trusted Types do to the canary in that sink:

-   Not blocked: nothing in the policies stops it.
    
-   Restricted: possible with more work. An example is HTML injection where inline scripts and handlers are blocked, so you'd look for script gadgets or [dangling markup](https://portswigger.net/web-security/cross-site-scripting/dangling-markup).
    
-   Blocked: for example, `eval` without `'unsafe-eval'`.
    

Hover over a verdict for the reasons.

![Two sinks on a page with a nonce-based CSP: eval is Blocked (seen), and element.innerHTML is Restricted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3a44457cb6bfe476.png)

The policy comes from the frame's response headers and its tags. DOM Invader also records every violation the browser actually reports. When the browser blocks a sink's own call, as with the `eval` here, the verdict becomes Blocked (seen).

Try it: [augmented-dom-eval-csp](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-eval-csp/?x=) , with your canary in?x=. Its [CSP](https://portswigger.net/web-security/cross-site-scripting/content-security-policy) blocks the page's own inline script, so nothing reaches eval, but the violation shows in the DOM tab's Blocked by the browser list.

### Where requests go

A URL parameter that chooses where a page sends its API requests is as dangerous as one that reaches `innerHTML`. Point it at your own server, and you control the responses the page trusts, often well away from where any WAF is looking. v3 flags these request sinks without the debugger: `fetch`, `XMLHttpRequest`, `WebSocket`, `EventSource`, `navigator.sendBeacon`, and the base URL of new URL(path, base). Each one comes with a note saying what to do next.

![URL.base: the canary is the base URL the page builds its API URLs on, with a note explaining how to exploit it](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/da5cc3e0bd06e406.png)

DOM Invader also hooks newer HTML sinks: `setHTMLUnsafe` on elements and shadow roots, a shadow root's own `innerHTML`, and `srcdoc` set through `setAttribute`. It hooks newer URL sinks too: `object.data`, `embed.src` and `base.href`.

## URL parameters

### Possible flows

DOM Invader only reports a sink when the canary reaches it. So a page doing this, loaded with?returnPath=/, showed nothing until you thought to put the canary in returnPath:

`$('#backLink').attr('href', new URLSearchParams(location.search).get('returnPath'))`

v3 watches for the page's own URL parameters reaching sinks as they are, on a normal load, and lists them as possible flows. Test it reloads the page with that parameter set to the canary. If it really reaches the sink, you get an ordinary finding, with its exploit.

Try it: [augmented-dom-innerhtml?x=summer sale](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-innerhtml/?x=summer%20sale) , as in the screenshot below: no canary needed.

![Possible flows: the URL parameter x (summer sale) reaches element.innerHTML, with Test it](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f7325a1305ee74ff.png)

### Scan every parameter

Scan URL parameters goes further: it tests every parameter at once. After the page loads, hidden frames load it again, each with one parameter set to the canary. That covers every query and hash parameter in the URL, plus the parameters the page asks URLSearchParams for that aren't there. Each parameter that reaches a sink is listed as a gadget, with an exploit that sets just that parameter.

![Gadgets: the URL parameter ?x reaches element.innerHTML, with Exploit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f7d41d9a76ddacd.png)

Two options make the scan sharper:

-   Interesting sinks only (on by default): a parameter is only reported where it reaches a sink that can lead to script, or a URL with the parameter at the start.
    
-   Follow the canary with `'"<>\`: each parameter is sent as the canary, the characters, and the canary again. DOM Invader then tells you what became of each character on the way to the sink:
    

-   As it is: shown in red.
    
-   Encoded: shown with what it became, such as `"` or `%22`.
    
-   Removed: struck through.
    

![A parameter reaching element.innerHTML with all five characters as they are; above it, the possible flow, marked tested](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4725d5035354c349.png)

The backslash comes last, on purpose. A page that escapes quotes but forgets backslashes shows `\'` escaped and `\` as it is. That's exactly the case where `\'` can be turned into `\\'` to break out of a JavaScript string.

Try it: turn on Scan URL parameters in the popup's Attacks section, with Follow the canary with `'"<>\` under Configure…. Then load [augmented-dom-innerhtml?x=summer sale](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-innerhtml/?x=summer%20sale) or [augmented-dom-eval-urlsearchparameters?x=1](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-eval-urlsearchparameters/?x=1) .

## Gadgets

DOM Invader now looks for three kinds of gadget, and lists them all in one Gadgets section at the top of the DOM tab, each with the sinks it reaches.

### Prototype pollution

Sources are found as before. Scan for gadgets then finds the properties the page reads from `Object.prototype`, pollutes them in hidden frames, and shows which reach a sink.

![Two prototype pollution sources in the query string, with Test and Scan for gadgets](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c73ba4eeaf71096e.png)

![The gadget Object.prototype.html reaching element.innerHTML, with Exploit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/622c35861a21a0fd.png)

You can add your own pollution techniques, alongside the eight built in, as templates such as `x[__proto__][property]=value` or `config={"__proto__":{"property":"value"}}`. They're tried in the query string and the hash, and used by the gadget scan and exploits too.

Try it: turn on Prototype pollution in the popup's Attacks section, then load [prototype-pollution-query-string](https://portswigger-labs.net/dom-invader-prototype-pollution/testcases/prototype-pollution-query-string/) or [prototype-pollution-hash](https://portswigger-labs.net/dom-invader-prototype-pollution/testcases/prototype-pollution-hash/) to find sources. For gadgets, load [prototype-pollution-query-string-gadget](https://portswigger-labs.net/dom-invader-prototype-pollution/testcases/prototype-pollution-query-string-gadget/) and choose Scan for gadgets on its source. [The prototype pollution test cases](https://portswigger-labs.net/dom-invader-prototype-pollution/) have more, including gadgets in fetch headers and pages behind CSP and X-Frame-Options.

### DOM clobbering

The original DOM Invader clobbered globals in the page itself, making every undefined global a proxy, which broke a lot of sites. v3 only records which undefined globals the page reads, then clobbers them in hidden frames, a few at a time. For each one that reaches a sink, it gives you the Markup that clobbers it with a payload for that sink.

Try it: turn on DOM clobbering in the popup's Attacks section, then load [augmented-dom-innerhtml-dom-clobbering](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-innerhtml-dom-clobbering/) or [augmented-dom-script-dom-clobbering](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-script-dom-clobbering/) .

![DOM clobbering: window.html reaches element.innerHTML; its markup is an anchor with id html](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3eb71c0bd323a50c.png)

### HTML attributes

This one is new. Pages often read an attribute and pass it on:

-   `script.src = el.dataset.src`;
    
-   `$(el).attr('data-html')` into `.html()`;
    
-   `document.querySelector('div[data-src]')`.
    

If your HTML injection is sanitised (DOMPurify keeps `data-*` attributes) or can't run script under CSP, you still control those attributes. They're script gadgets.

HTML attributes records every attribute name the page reads, and every attribute it looks for in a selector. It then loads the page again in hidden frames with those attributes set to the canary. Where a selector finds nothing, it plants an element that matches. For each attribute that reaches a sink, Markup gives you the element to inject. It includes the classes and attributes the selector needed, and keeps any prefix or suffix the selector checks for.

![Four HTML attribute gadgets; the markup for data-src is a div with class module and data-src set to data:,alert(1)//.js](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7814ba98da97b91b.png)

Try it: turn on HTML attributes in the popup's Attacks section, then load [html-attribute-gadgets](https://portswigger-labs.net/dom-invader/testcases/html-attribute-gadgets/?x=hello) , which has the four gadgets in the screenshot. [augmented-dom-gadgets](https://portswigger-labs.net/dom-invader/testcases/augmented-dom-gadgets/) has another, behind DOMPurify.

## JSON and XML

A lot of DOM XSS starts on the server: an API response with a user's bio in it, written into `innerHTML`. With Record JSON and XML on, the Data tab lists the JSON and XML the page reads, from `JSON.parse`, `Response.json()`, `DOMParser` and `responseXML`. Every property path is listed, with its type and a sample.

![The Data tab: a fetched profile's paths, with profile.bio reaching element.innerHTML and profile.website reaching a link's href](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c3b9e626320487fd.png) HERE

There are two ways to test those properties:

-   Scan loads the page again in hidden frames, with the canary added to one property at a time. It's put at the end of the value in one frame and at the start in another, because a URL sink only matters when you control the start. The Sinks reached column shows the result.
    
-   Instrument appends the canary to the chosen properties on every page of the site, from the next load. That follows the data everywhere the application uses it.
    

Try it: turn on Record JSON and XML in the popup's Attacks section, then open the Data tab on [data-json-fetch](https://portswigger-labs.net/dom-invader/testcases/data-json-fetch/) (the profile in the screenshot), [data-json-parse](https://portswigger-labs.net/dom-invader/testcases/data-json-parse/) or [data-xml-feed](https://portswigger-labs.net/dom-invader/testcases/data-xml-feed/) , an RSS feed parsed with DOMParser.

## What's in memory

The Memory tab finds URLs the page holds in JavaScript memory: API endpoints, sockets and routes that may never appear in the DOM or the network log. It reads every live object's strings, the variables in the page's closures, and its scripts. It finds absolute URLs, and relative paths resolved against the page, grouped by host.

![Memory: six URLs, including /admin/export and /admin/users, two API endpoints and a WebSocket URL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8b7bd65e0f2d13c0.png)

Find in memory searches the same places for the canary. It shows where a value from a source went, even if it never reached a sink: into application state, a cache, a closure.

![The canary held in an object's query property, a closure variable, and the script](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4ba5ba0b2a7b3260.png)

## Web messages

Messages work as before, and are now intercepted on more channels:

-   BroadcastChannel s;
    
-   MessagePort s, from MessageChannel or a SharedWorker 's port;
    
-   dedicated workers, and the page's service worker.
    

They're analysed like window messages: the canary is injected, the sinks it reaches are found, and you can edit and resend them. Origin spoofing shows each listener a fake origin, as you can see in this test case. That tests whether the listener checks where its messages come from properly.

![The Messages tab: messages from a spoofed origin, one marked High, carrying the canary with a secret](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e93d6e363f5fa7e1.png)

Try it: turn on Intercept web messages in the popup, then load [postmessage-innerhtml](https://portswigger-labs.net/dom-invader/testcases/postmessage-innerhtml/) or [postmessage-cross-domain-secrets](https://portswigger-labs.net/dom-invader/testcases/postmessage-cross-domain-secrets/) . [The test cases](https://portswigger-labs.net/dom-invader/) have many more postmessage- cases: JSON data, origin checks, sandboxed frames.

All listeners uses the debugger to list every message listener on the window and on each channel, with its script and line. It flags the ones DOM Invader can't intercept.

## Using Chrome's debugger

Where a page script can't do something, DOM Invader can now use Chrome's debugger, as DevTools does:

-   Stack traces open each frame in the Sources panel. Map to original sources maps them through the page's source maps.
    
-   Break here pauses the page at a frame next time that line runs, at the start of the statement making the call, even on a single-line minified bundle. For a finding from one of the hidden scan frames, it pauses in a scan frame instead.
    

![A finding's stack trace, with Map to original sources and Log it in the page's console](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6e8efcf037d6c048.png)

Three modes keep the debugger attached:

-   Instrument workers: reports sinks inside the page's workers.
    
-   Find the canary in requests: reports requests carrying the canary in their URL, body or headers, which finds client-side path traversal.
    
-   Fire real events: sends real, trusted clicks and key presses, for pages that ignore synthetic ones.
    

## One set of controls for every scan

The parameter, prototype pollution, DOM clobbering and HTML attribute scans, and data scans, all load the page again in hidden frames. What those frames need is set once, under Settings in the popup's Attacks section:

-   Requests per second: 5 by default. Lower it for sites that rate-limit or block bursts.
    
-   Removing Content-Security-Policy and X-Frame-Options: so the frames load on pages that refuse to be framed. The headers are only removed while a scan is on, and the popup says when they're being removed.
    

![The popup's Attacks section: the scans, and Settings with requests per second and the two header switches](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8f967fb178e80880.png)

The hidden frames are also hidden from the page itself. They sit in a closed shadow root the page can't see into, so a session recorder or an analytics script can't copy, record or interfere with them.

## Built for agents

Everything in this post can be done by an AI agent, through the same command API the popup and panel use. An agent connects over the Chrome DevTools Protocol, and the API tells it what to do:

-   tasks.list gives the jobs DOM Invader does: DOM XSS, scanning URL parameters, prototype pollution, DOM clobbering, HTML attribute gadgets, web messages, JSON and XML, memory, and reading the code behind a finding.
    
-   tasks.get gives a job's playbook: the settings it needs and the steps in order.
    
-   Findings come with nextSteps: the commands that act on each one, best first.
    

`const api = (command, params) => worker.evaluate((c, p) =>   self.domInvader.call(c, p), command, params);   await api('settings.forTask', {task: 'dom-xss'});   await page.goto('https://target.example/?q=burpdomxss');   const [{tabId}] = await api('tabs.list', {url: page.url()});   await api('findings.wait', {tabId, until: 'complete'});   const {findings} = await api('findings.list', {tabId, interesting: true});   await api('findings.confirm', {tabId, findingId: findings[0].findingId});`

An agent can also pause the page at a finding and read the code and variables there, without DevTools, to work out how to exploit it. We measure how well agents find their way through the API with a benchmark: Claude doing eleven DOM Invader jobs, put to it in plain words, scored on what the API actually returned.

### DOM Invader in Burp AT

DOM Invader v3 was built to be driven by agents as well as people, and Burp AT shows what that looks like. We gave it a single prompt: use DOM Invader to find JSON data that reaches a sink on our [data-json-parse](https://portswigger-labs.net/dom-invader/testcases/data-json-parse/) test case. Burp AT put the lab in scope, opened Burp's browser on it, and then worked through DOM Invader's command API the way its playbook for JSON data describes. It turned on JSON and XML recording with `settings.forTask`, reloaded the page, and read back what DOM Invader had recorded: one JSON document, fetched from settings.php, with three string properties. Anything that changes state needs your say-so, so Burp AT stopped to ask before each step that acts on the page.

![Burp AT asking to run DOM Invader's data.scan on the recorded JSON, with Approve and Reject](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e0ef8c0f6c13dc4.png)

Then it ran DOM Invader's data scan, which reloads the page in hidden frames with the canary added to one property at a time. Within a short amount of time it had the answer. `settings.greeting` reaches `insertAdjacentHTML`, and `settings.onReady` reaches `setTimeout` as a string, which Burp AT rightly rated the more dangerous of the two, because it runs as JavaScript with no HTML parsing in between. settings.theme goes nowhere. That's the same result you'd get by hand in the Data tab. Here, though, nobody had to know which tab to open, which properties to tick or what to reload: you ask the question, and Burp AT works out how to use DOM Invader to answer it.

![Burp AT's summary: settings.greeting reaches insertAdjacentHTML and settings.onReady reaches setTimeout, both exploitable; settings.theme reaches no sink](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/006dcd6e159c6cbc.png)

## Real world bugs

While testing DOM Invader, I found DOM XSS on two domains belonging to a well-known car manufacturer. It spotted my canary reaching innerHTML from a URL parameter, then uncovered something interesting: the parameter controlled where the site loaded its JSON files from. Pointing it at my own server let me inject malicious JSON, execute JavaScript and bypass the WAF completely.

## Try it

DOM Invader v3 is in Burp's browser: open it, click the DOM Invader extension, and switch it on. [DOM Invader's test cases](https://portswigger-labs.net/dom-invader/) and [its prototype pollution test cases](https://portswigger-labs.net/dom-invader-prototype-pollution/) are a good place to see each feature at work. We'd love to hear what it finds for you. It's available in the [2026-12-1 release](https://portswigger.net/burp/releases/professional-community-2026-12-1).

[Back to all articles](https://portswigger.net/research/articles)
