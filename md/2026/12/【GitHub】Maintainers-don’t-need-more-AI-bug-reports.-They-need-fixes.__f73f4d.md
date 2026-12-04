---
title: 【GitHub】Maintainers don’t need more AI bug reports. They need fixes.
source: https://blog.github.com/open-source/maintainers/maintainers-dont-need-more-ai-bug-reports-they-need-fixes/
source_host: blog.github.com
clip_date: 2026-12-05T03:16:23+08:00
trace_id: 6021bfb3-b230-4fe3-9397-007e9f3d2171
content_hash: e69e623aed915a0befd99ff50acaa1666aa975255c8c5493fd795d4f58b15160
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42c75244-d011-81c3-a932-fb687667e9f7
ioc: null
---

AI has made finding potential vulnerabilities fast and cheap. Fixing them still takes human judgment, and in open source, that work falls to maintainers. Many are already flooded with AI-generated security findings, including duplicates and reports that aren’t vulnerabilities at all. Another raw scan doesn’t help them. Anyone pointing a new model at a project should ask its maintainers first and come with fixes, not just findings.

Maintainers are under intense pressure from this flood of reports. As Christian Grobmeier, a maintainer of Log4j, has put it, the [AI defending open source has to be better than the AI attacking it](https://youtu.be/t74ClffSUW0?si=WYa9E6mKPSVhOW1O&t=1815).

AI shouldn’t add to maintainers’ workload. So, with maintainers, GitHub and Microsoft ran a pilot together: could AI help maintainers ship fixes instead of handing them more findings?

GitHub and Microsoft are using [Codename MDASH](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-overview), Microsoft’s multi-model agentic scanning harness, to find and fix security vulnerabilities in widely used open source software, strengthening the foundation that much of the world’s code is built on.

## The process

Our pilot had two goals: send only findings that matter, and never send a maintainer an unverified finding. Here’s how it worked:

1.  **Find.** [Codename MDASH](https://www.microsoft.com/en-us/security/blog/2026/05/12/defense-at-ai-speed-microsofts-new-multi-model-agentic-security-system-tops-leading-industry-benchmark/), an AI system from Microsoft Security, scanned each project using Microsoft’s [MAI Cyber model](https://microsoft.ai/models/mai-cyber-1-1-flash/) and suggested fixes for what it found.
2.  **Filter.** An [AI triage agent from the GitHub Security Lab](https://github.blog/security/ai-supported-vulnerability-triage-with-the-github-security-lab-taskflow-agent/), built on tailored Copilot skills, removed duplicates, checked validity, and focused on high-impact bugs, so maintainers never had to review raw scan results.
3.  **Verify.** [Researchers from Microsoft FORGE Lab](https://forge-blog.github.io/) checked every remaining finding by hand.
4.  **Report privately.** Reports reached maintainers through GitHub private vulnerability reporting, with a proof of concept and a suggested fix.
5.  **Fix.** Maintainers decided what to fix, how to fix it, and when.

Reports and fixes stayed on GitHub, where maintainers already work.

The result: Codename MDASH, using Microsoft’s MAI Cyber model, flagged thousands of possible issues across the six projects. After AI triage and hand review by seven Microsoft FORGE Lab researchers, maintainers received 99 private reports. As of November 15, they had fixed 55, and 14 of those fixes were already in a release.

![Logos for AutoGPT, Caddy, Express, FastMCP, ImageMagick, and Netty.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/95f7fca54c4cee20.png)

![Infographic titled ‘Codename MDASH Pilot: The Result.’ It shows 9,791 possible issues flagged across six open-source projects, leading to 99 private reports sent to maintainers after AI triage and human review—about one report for every 100 raw findings.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f659d115253909d6.png)

## What we learned

These lessons come from what the six projects fixed and what their maintainers chose to share. Six projects is a small sample, so read them as early lessons.

### 1\. Fixes matter more than findings

Fixing is where maintainers spend their time. So every report arrived already checked, with a suggested fix to review, adapt, and merge. Maintainers started from a well-scoped patch, not a raw finding.

The first fixes shipped about a week after the initial scan. Caddy’s maintainers fixed all 22 of the reports they received in a week or less. Maintainers used the suggested fixes, some as written and some with changes.

AutoGPT’s maintainers had recently shipped a new check, and it was broken. The report landed three days later and pointed at the right line. They took the fix further than the suggested patch, wrote it within a day, and had it in production less than a week later.

> Finding vulnerabilities is no longer our bottleneck. Fixing them is the hard part, and that depends on maintainers.
> 
> — Netty maintainer

### 2\. Codename MDASH, with researcher review, gave maintainers high-quality findings with fixes

Maintainers got a short list, not a flood. Express maintainers said the reports cut through the noise. Caddy maintainers said they surfaced obscure bugs and filled gaps that earlier reports had missed. For FastMCP, the scan went beyond what AI scanners had given them before. ImageMagick, maintained by a two-person team, received 22 reports.

AI did the finding, researchers did the checking, and maintainers stayed in charge.

One ImageMagick report looked like a kind of issue the maintainers had seen before. Its summary showed it wasn’t and pointed to the exact lines of code. They were able to push a fix in 15 minutes.

> Normally, a security advisory would take us around 30 minutes to 1 hour on average to read, understand, and make a fix. It is a huge difference.
> 
> — ImageMagick maintainer

> Codename MDASH was able to find unknown, obscure security bugs in our project with succinct reports, and it filled in gaps from some prior reports that hadn’t been noticed.
> 
> — Caddy maintainer

### 3\. Open source still has gaps to close

The pilot worked because people did careful work at every step, and that work doesn’t scale yet. Seven researchers spent about two days per project checking findings by hand. Meanwhile, low-quality reports still reach maintainers every day.

For open source, fixes need to be delivered via private vulnerability reporting (PVR). Maintainers need to run CI/CD tests on private forks to verify those fixes. And to close the gap between defenders and attackers, maintainers need access to cyber-capable models to verify a proof of concept, before and after the fix.

> The Codename MDASH scan provided unique insights into the security of our project above and beyond what AI scanners have provided us in the past
> 
> — FastMCP maintainer

## Why it matters

If you’re a maintainer, this approach changes what a security report costs you. A checked, private report that comes with a suggested fix takes less of your time. You shouldn’t have to triage a scanner’s output. That’s the sender’s job.

If you use AI to find vulnerabilities in open source, maintainers’ feedback points to this standard:

-   Check every finding before you send it, against what the project already knows and against its threat model and security policy.
-   Report it privately.
-   Include a suggested fix. Let maintainers set the pace.

> Features are easier and easier to ship, but in the future maintaining software will probably come down to who cares enough to manage the security.
> 
> — AutoGPT maintainer

> Codename MDASH is very useful for cutting through the noise of vulnerability reports.
> 
> — Express maintainer

## What you can do today

-   If you maintain any open source project, turn on [private vulnerability reporting](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/configure-for-a-repository) so researchers can report security issues to you without making them public. If your project is on GitHub, turn on core security features in about two minutes with  
    [`gh-secure`](https://gh.io/gh-secure).
-   If you build on open source, turn on [Dependabot alerts](https://docs.github.com/code-security/concepts/supply-chain-security/dependabot-alerts) so you know when a dependency you use needs a security update.
-   If you send AI-generated vulnerability reports to open source projects, hold them to the standard above before you send them.
-   Repositories using GitHub code security can use [agentic autofix](https://docs.github.com/en/enterprise-cloud@latest/code-security/concepts/code-scanning/autofix-for-code-scanning#using-agentic-autofix) to help automatically remediate their alerts with Copilot

## What happens next

1.  **Fixes, where maintainers already work.** GitHub is bringing these lessons into private vulnerability reporting and security advisories, where GitHub Security Lab is already investing to reduce the burden of low-quality reports on maintainers.
2.  **MAI Cyber 2.** Today Microsoft announced [MAI Cyber 2](https://aka.ms/introducing-mai-cyber-2-flash). The Codename MDASH pilot ran on the earlier MAI Cyber model. GitHub and Microsoft will keep working together to help secure open source.
3.  **Closing the gaps, starting with the [GitHub Secure Open Source Fund](https://github.com/open-source/github-secure-open-source-fund).** We’re working with Microsoft to scale researcher review without cutting corners. GitHub will offer every alumni project AI security scans, with findings checked before they’re reported privately. Alumni also get [GitHub Copilot Max](https://github.com/features/copilot/plans). We’ll bring this support to future sessions of the Fund.

Everyone downstream benefits from this system. When a maintainer publishes a security advisory on GitHub and it’s reviewed for the GitHub Advisory Database, Dependabot can alert the repositories that depend on that package. That’s the idea behind the GitHub Secure Open Source Fund: 216 projects so far, with more than 300 maintainers fixing more than 4,000 vulnerabilities in software downloaded more than 20 billion times a month.

## Thank you

To the maintainers of AutoGPT, Caddy, Express, FastMCP, ImageMagick, and Netty: thank you for your time, your trust, and your feedback. Thank you also to the Codename MDASH team at Microsoft Security, the MAI Cyber team, the researchers of Microsoft FORGE Lab, and GitHub Security Lab.

Maintainers do the fixing. Our job is to make sure they never do it alone.

*Hear from maintainers about their experience with Codename MDASH. 👇*

## About the GitHub Secure Open Source Fund

All six projects in this pilot are alumni of the [GitHub Secure Open Source Fund](https://github.com/open-source/github-secure-open-source-fund), which gives each project $10,000 through GitHub Sponsors, plus security training and a supportive alumni community.

The GitHub Secure Open Source Fund, powered by [GitHub Sponsors](https://github.com/open-source/sponsors), funds open source projects that underpin the digital supply chain, catalyze innovation, and are critical to the AI stack. Want your company to help secure the open source it depends on? Become a funding partner through the Fund page. [Learn more about the Fund or apply](https://github.com/open-source/github-secure-open-source-fund).

![GitHub Secure Open Source Fund slide: ‘Fund one. Protect millions of users.’ It reports 216 projects improved their security, with 300+ maintainers, 20+ billion monthly downloads, 4,000+ vulnerabilities fixed, 850+ secret leaks prevented or resolved, and 1,500+ vulnerable dependencies updated. Figures are from a February 17, 2026 program report and current program data.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d3ef6fac3caa898a.png)

Through the Fund, maintainers receive security training and [Azure](https://azure.microsoft.com/en-us) credits from [Microsoft for Startups.](https://www.microsoft.com/en-us/startups) That support sits alongside [Microsoft’s European Security Program](https://blogs.microsoft.com/on-the-issues/2025/06/04/microsoft-launches-new-european-security-program/) and its [Secure Future Initiative](https://www.microsoft.com/en-us/trust-center/security/secure-future-initiative), whose principle is security above all else. Most organizations are downstream in the same way. If your software depends on open source, do the same: back the maintainers you rely on.

### All alumni of the GitHub Secure Open Source Fund

**AI, machine learning, and intelligent systems**

[ACI.dev](https://github.com/aipotheosis-labs/aci) • [AlbumentationsX](https://github.com/albumentations-team/AlbumentationsX) • [ArviZ](https://github.com/arviz-devs/arviz) • [AutoGPT/GravitasML](https://github.com/Significant-Gravitas/gravitasml) • [CAMEL-AI](https://github.com/camel-ai/camel) • [Caracal](https://github.com/Garudex-Labs/Caracal) • [CocoIndex](https://github.com/cocoindex-io/cocoindex) • [Code-Graph-RAG](https://github.com/vitali87/code-graph-rag) • [CodeCarbon](https://github.com/mlco2/codecarbon) • [Cognee](https://github.com/topoteretes/cognee) • [Deep Agents](https://github.com/langchain-ai/deepagents) • [DIPY](https://github.com/dipy/dipy) • [DocsGPT](https://github.com/arc53/DocsGPT) • [FastMCP](https://github.com/PrefectHQ/fastmcp) • [Jupyter](https://github.com/jupyter) • [LadybugDB](https://github.com/LadybugDB/ladybug) • [LangChain](https://github.com/langchain-ai/langchain) • [Matplotlib](https://github.com/matplotlib/matplotlib) • [n8n-MCP](https://github.com/czlonkowski/n8n-mcp) • [Nasiko](https://github.com/Nasiko-Labs/nasiko) • [NumPy](https://github.com/numpy/numpy) • [Ollama](https://github.com/ollama/ollama) • [ONNX](https://github.com/onnx/onnx) • [OpenBB Platform](https://github.com/OpenBB-finance/OpenBB) • [OpenClaw](https://github.com/openclaw/openclaw) • [OpenCV](https://github.com/opencv/opencv) • [OpenMetadata](https://github.com/open-metadata/OpenMetadata) • [OpenSearch](https://github.com/opensearch-project/OpenSearch) • [PageIndex](https://github.com/VectifyAI/PageIndex) • [pandas](https://github.com/pandas-dev/pandas) • [Pydantic](https://github.com/pydantic/pydantic) • [PyMC](https://github.com/pymc-devs/pymc) • [Ruby-OpenAI](https://github.com/alexrudall/ruby-openai) • [Scenic](https://github.com/BerkeleyLearnVerify/Scenic) • [scikit-learn](https://github.com/scikit-learn/scikit-learn) • [SciPy](https://github.com/scipy/scipy) • [Serena](https://github.com/oraios/serena) • [TokenOps](https://github.com/theagentplane/tokenops) • [TraceRoot](https://github.com/traceroot-ai/traceroot) • [Zeus](https://github.com/ml-energy/zeus)

**Build systems, supply chain, and release tooling**

[Apache Airflow](https://github.com/apache/airflow) • [Babel](https://github.com/babel/babel) • [Bluefin](https://github.com/ublue-os/bluefin) • [bootc](https://github.com/bootc-dev/bootc) • [Browserslist](https://github.com/browserslist/browserslist) • [Changesets](https://github.com/changesets/changesets) • [Colima](https://github.com/abiosoft/colima) • [Concourse](https://github.com/concourse/concourse) • [Cucumber](https://github.com/cucumber) • [CycloneDX Python Library](https://github.com/CycloneDX/cyclonedx-python-lib) • [Flux](https://github.com/fluxcd/flux2) • [Foundry](https://github.com/foundry-rs/foundry) • [Gitoxide](https://github.com/GitoxideLabs/gitoxide) • [golangci-lint](https://github.com/golangci/golangci-lint) • [GoReleaser](https://github.com/goreleaser/goreleaser) • [hardhat-deploy](https://github.com/wighawag/hardhat-deploy) • [Jenkins](https://github.com/jenkinsci/jenkins) • [JReleaser](https://github.com/jreleaser/jreleaser) • [Jupyter Docker Stacks](https://github.com/jupyter/docker-stacks) • [NixOS/Nixpkgs](https://github.com/NixOS/nixpkgs) • [node-lru-cache](https://github.com/isaacs/node-lru-cache) • [oapi-codegen](https://github.com/oapi-codegen/oapi-codegen) • [PostCSS](https://github.com/postcss/postcss) • [PyPI/Warehouse](https://github.com/pypi/warehouse) • [rimraf](https://github.com/isaacs/rimraf) • [Task](https://github.com/go-task/task) • [Termux](https://github.com/termux) • [Terra](https://github.com/terrapkg/packages) • [Turborepo](https://github.com/vercel/turborepo) • [Warpgate](https://github.com/warp-tech/warpgate) • [webpack](https://github.com/webpack/webpack) • [zizmor](https://github.com/zizmorcore/zizmor)

**Core programming languages, runtimes, and foundational libraries**

[Apache Commons](https://github.com/apache/commons-parent) • [Apache Groovy](https://github.com/apache/groovy) • [Byte Buddy](https://github.com/raphw/byte-buddy) • [core-js](https://github.com/zloirock/core-js) • [CPython](https://github.com/python/cpython) • [FS2](https://github.com/typelevel/fs2) • [Gleam](https://github.com/gleam-lang/gleam) • [Himmelblau](https://github.com/himmelblau-idm/himmelblau) • [htmx](https://github.com/bigskysoftware/htmx) • [LLVM](https://github.com/llvm/llvm-project) • [modernc.org/sqlite](https://github.com/modernc-org/sqlite) • [NAPI-RS](https://github.com/napi-rs/napi-rs) • [Node.js](https://github.com/nodejs/node) • [Pkl](https://github.com/apple/pkl) • [Pyodide](https://github.com/pyodide/pyodide) • [Rustls](https://github.com/rustls/rustls) • [termcolor](https://github.com/termcolor/termcolor) • [time-rs](https://github.com/time-rs/time)

**Developer tools and productivity platforms**

[AirQo](https://github.com/airqo-platform) • [API Dash](https://github.com/foss42/apidash) • [ArduPilot](https://github.com/ArduPilot/ardupilot) • [AssertJ](https://github.com/assertj) • [AsyncAPI Initiative](https://github.com/asyncapi) • [Bevy](https://github.com/bevyengine/bevy) • [Bootstrap](https://github.com/twbs/bootstrap) • [calibre](https://github.com/kovidgoyal/calibre) • [Charset Normalizer](https://github.com/jawah/charset_normalizer) • [Cheerio](https://github.com/cheeriojs/cheerio) • [Ciphey](https://github.com/bee-san/ciphey) • [Cobra](https://github.com/spf13/cobra) • [CodeRunner](https://github.com/instavm/coderunner) • [CSS Declaration Sorter](https://github.com/Siilwyn/css-declaration-sorter) • [DataJourney](https://github.com/sayantikabanik/DataJourney) • [Diesel](https://github.com/diesel-rs/diesel) • [DIGIT](https://github.com/egovernments/DIGIT-Core) • [Electron](https://github.com/electron/electron) • [ERPNext](https://github.com/frappe/erpnext) • [fabric.js](https://github.com/fabricjs/fabric.js) • [GitPython](https://github.com/gitpython-developers/GitPython) • [Hoppscotch](https://github.com/hoppscotch/hoppscotch) • [ImageMagick](https://github.com/ImageMagick/ImageMagick) • [jQuery](https://github.com/jquery/jquery) • [js-yaml](https://github.com/nodeca/js-yaml) • [jsoup](https://github.com/jhy/jsoup) • [JUnit](https://github.com/junit-team) • [libyt](https://github.com/yt-project/libyt) • [LORIS](https://github.com/aces/Loris) • [MapStruct](https://github.com/mapstruct/mapstruct) • [Mastodon](https://github.com/mastodon/mastodon) • [Mathesar](https://github.com/mathesar-foundation/mathesar) • [Mautic](https://github.com/mautic/mautic) • [Mermaid](https://github.com/mermaid-js/mermaid) • [MessageFormat](https://github.com/messageformat) • [Mockoon](https://github.com/mockoon/mockoon) • [NativeScript](https://github.com/nativescript) • [Next.js](https://github.com/vercel/next.js) • [Nuxt](https://github.com/nuxt) • [nvm](https://github.com/nvm-sh/nvm) • [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh) • [p5.js](https://github.com/processing/p5.js) • [Path-to-RegExp](https://github.com/pillarjs/path-to-regexp) • [Pelias Geocoder](https://github.com/pelias/pelias) • [Pest](https://github.com/pestphp/pest) • [Pillow](https://github.com/python-pillow/Pillow) • [Polly](https://github.com/App-vNext/Polly) • [Proyecto Respira](https://github.com/ProyectoRespira) • [PypeIt](https://github.com/pypeit/PypeIt/) • [python-benedict](https://github.com/fabiocaccamo/python-benedict) • [qs](https://github.com/ljharb/qs) • [React Starter Kit](https://github.com/kriasoft/react-starter-kit) • [Readest](https://github.com/readest/readest) • [Resolve](https://github.com/browserify/resolve) • [Rocket.Chat](https://github.com/RocketChat/Rocket.Chat) • [Selenium](https://github.com/SeleniumHQ/selenium) • [shadcn/ui](https://github.com/shadcn-ui/ui) • [Sphinx](https://github.com/sphinx-doc/sphinx) • [Spyder](https://github.com/spyder-ide/spyder) • [ssh_config](https://github.com/kevinburke/ssh_config) • [StackQL](https://github.com/stackql/stackql) • [Stirling PDF](https://github.com/Stirling-Tools/Stirling-PDF) • [Svelte](https://github.com/sveltejs/svelte) • [Thunderbird for Android](https://github.com/thunderbird/thunderbird-android) • [ToolJet](https://github.com/ToolJet/ToolJet) • [Two.js](https://github.com/jonobr1/two.js) • [Viper](https://github.com/spf13/viper) • [virtualenv](https://github.com/pypa/virtualenv) • [Vuetify](https://github.com/vuetifyjs/vuetify) • [Wagmi](https://github.com/wevm/wagmi) • [WebdriverIO](https://github.com/webdriverio/webdriverio) • [xyflow](https://github.com/xyflow/xyflow) • [YAML](https://github.com/eemeli/yaml) • [Yii Framework](https://github.com/yiisoft) • [Yjs](https://github.com/yjs/yjs)

**Web, networking, APIs, and infrastructure services**

[actix-web](https://github.com/actix/actix-web) • [aiohttp](https://github.com/aio-libs/aiohttp) • [Apache APISIX](https://github.com/apache/apisix) • [Apache Shiro](https://github.com/apache/shiro) • [Apache Solr](https://github.com/apache/solr) • [Apache ZooKeeper](https://github.com/apache/zookeeper) • [Arkime](https://github.com/arkime/arkime) • [Caddy](https://github.com/caddyserver/caddy) • [cmux](https://github.com/soheilhy/cmux) • [Cryptomator](https://github.com/cryptomator/cryptomator) • [curl](https://github.com/curl) • [CycloneDX.NET Library](https://github.com/CycloneDX/cyclonedx-dotnet) • [CycloneDX cdxgen](https://github.com/CycloneDX/cdxgen) • [Ente](https://github.com/ente-io/ente) • [etcd](https://github.com/etcd-io/etcd) • [evcc](https://github.com/evcc-io/evcc) • [Express](https://github.com/expressjs/express) • [external-secrets](https://github.com/external-secrets/external-secrets) • [FastAPI](https://github.com/fastapi/fastapi) • [Fastify](https://github.com/fastify/fastify) • [Haraka](https://github.com/haraka/Haraka) • [Helmet.js](https://github.com/helmetjs/helmet) • [Home Assistant](https://github.com/home-assistant/core) • [Hummingbird](https://github.com/hummingbird-project/hummingbird) • [jose](https://github.com/panva/jose) • [Keycloak](https://github.com/keycloak/keycloak) • [Keyshade](https://github.com/keyshade-xyz/keyshade) • [kgateway](https://github.com/kgateway-dev/kgateway) • [Log4j](https://github.com/apache/logging-log4j2) • [mimetype](https://github.com/gabriel-vasile/mimetype) • [NetBird](https://github.com/netbirdio/netbird) • [Netty](https://github.com/netty/netty) • [Oauth2 (Ruby)](https://github.com/ruby-oauth/oauth2) • [OAuthlib](https://github.com/oauthlib/oauthlib) • [openapi-stack](https://github.com/openapistack) • [OpenWISP](https://github.com/openwisp/openwisp-controller) • [PGPainless](https://github.com/pgpainless/pgpainless) • [quic-go](https://github.com/quic-go/quic-go) • [ScanAPI](https://github.com/scanapi/scanapi) • [ScanCode](https://github.com/aboutcode-org/scancode-toolkit) • [Sniffnet](https://github.com/GyulyVGC/sniffnet) • [Social Auth App Django](https://github.com/python-social-auth/social-app-django) • [Stalwart](https://github.com/stalwartlabs/stalwart) • [Starlette](https://github.com/Kludex/starlette) • [UAParser.js](https://github.com/faisalman/ua-parser-js) • [urllib3](https://github.com/urllib3/urllib3) • [Vapor](https://github.com/vapor/vapor) • [varlock](https://github.com/dmno-dev/varlock) • [Veramo](https://github.com/decentralized-identity/veramo) • [WebAuthn (Go)](https://github.com/go-webauthn/webauthn) • [ZITADEL](https://github.com/zitadel/zitadel)

The post [Maintainers don’t need more AI bug reports. They need fixes.](https://blog.github.com/open-source/maintainers/maintainers-dont-need-more-ai-bug-reports-they-need-fixes/) appeared first on [The GitHub Blog](https://blog.github.com/).
