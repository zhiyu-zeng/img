---
title: Your OCP S.A.F.E. report is public. Make sure it’s worth reading.
source: https://www.ioactive.com/ocp-safe-scope-1-review-uefi-signing/
source_host: www.ioactive.com
clip_date: 2026-12-09T04:47:07+08:00
trace_id: df63a4e4-0336-4e8b-a989-afd8c1b0694a
content_hash: a9941873af0e7e6046e57919326653aa703a87a0232b26c41f7e8cb1166305a3
status: synced
tags: []
series: null
feed_source: IOActive·硬件/漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81fb-ace7-d12a091cf4d9
ioc: null
---

*What a Scope 1 review against the OCP S.A.F.E. Product Requirements really looks for, and why the first look matters most*.

![](https://www.ioactive.com/wp-content/uploads/2026/12/Firmware-Report_-Make-It-Worth-Reading-1024x576.png)

## In short

-   **Microsoft requires it:** every third-party submission to the Microsoft UEFI CA 2011, UEFI CA 2023 and Option ROM UEFI CA 2023 needs an independent OCP S.A.F.E. security review, every year and again after a vulnerability or major code change.
-   **A Scope 1 review** starts with a threat model, then covers externally reachable code, cryptography, the build environment and the supply chain.
-   **There is no pass/fail.** The short-form Security Findings Report is published on OCP’s GitHub with your product’s name and your SRP’s name on it.
-   **OCP S.A.F.E. Product Requirements** (formerly OCP S.O.L.I.D.) add concrete device requirements, and requirement BP001 ties them to the S.A.F.E. review.
-   **Bring your reviewer in early.** A pre-assessment keeps findings private so you can fix them before anything is published.

If you ship UEFI drivers, option ROMs or boot loaders, you’ve probably typed some version of “OCP S.A.F.E. review for UEFI signing” into a search bar this year. You already know you need an accredited Security Review Provider (SRP). What’s less obvious is that the SRP you choose decides what your review is actually worth.

IOActive has been inside OCP S.A.F.E. since day one. We’re a founding SRP, and we still work alongside the committee that drives the program. Here’s what a Scope 1 review looks for, how OCP S.A.F.E. Product Requirements (previously known as OCP S.O.L.I.D.) raise the bar, and why the cheapest review can turn out to be the most expensive.

## What is OCP S.A.F.E.?

OCP S.A.F.E. (Security Appraisal Framework and Enablement) is the Open Compute Project’s program for independent security reviews of device firmware and software. An accredited Security Review Provider (SRP) carries out each review, and the result is a short-form Security Findings Report that is published openly.

## Do you need an OCP S.A.F.E. review for Microsoft UEFI signing?

Microsoft’s updated UEFI signing requirements **[\[1\]](#fn_1)** apply to every third-party submission to the Microsoft UEFI CA 2011, the Microsoft UEFI CA 2023 and the Microsoft Option ROM UEFI CA 2023. Each submission now needs an independent security audit through the OCP S.A.F.E. program. That audit is annual, with an immediate re-review after a vulnerability or a major code change.

So the review is no longer a nice-to-have. It’s a recurring cost of shipping, which makes it tempting to treat it as a checkbox and buy the cheapest one.

Before you do, remember one thing. **OCP S.A.F.E. has no pass/fail.** The output is a short-form Security Findings Report, published on OCP’s GitHub **[\[2\]](#fn_2)** with your product’s name and your SRP’s name on it. A shallow review doesn’t fail. It just publishes a thin report. The bugs it missed are still in your firmware, and that firmware now carries a security endorsement.

## What does an OCP S.A.F.E. Scope 1 review cover?

Scope 1 is the foundation of OCP S.A.F.E.: the privileged firmware and software of a single device or function, and every interface an attacker can reach from outside it. Like every S.A.F.E. review, it starts with a **threat model**, and the threat model decides where the depth goes.

From there, the review works through four areas:

-   **Externally reachable code:** source code review of command handlers, parsers, protocol interfaces and update paths.
-   **Cryptography as a system:** how the primitives compose into secure boot, signature verification and key handling. A current library version is not the same as a sound cryptosystem.
-   **Build environment:** compiler hardening and toolchain integrity.
-   **Supply chain:** third-party dependencies and the SBOM.

For UEFI binaries, this overlaps with what Microsoft already enforces: NX compatibility, memory safety, an SBOM in the PE sections, and no outdated crypto modules. A weak OCP S.A.F.E. security review confirms compilation flags are set. A strong one asks whether the code behaves the way the flags imply.

## What are the OCP S.A.F.E. Product Requirements?

OCP S.A.F.E. Product Requirements, previously known as OCP S.O.L.I.D., are the baseline security requirements a device itself must meet. At its core, OCP S.A.F.E. proves a competent review happened. It never said what a device must do. **OCP S.A.F.E. Product Requirements** fill that gap with concrete requirements. Requirement **BP001 (Design and source code review)** ties the two programs together: an approved SRP must review the design and source code under OCP S.A.F.E., and the short-form report must be published.

The OCP S.A.F.E. Product Requirements baseline is broader than most vendors expect. The requirement categories apply like this:

-   **Every product, in full:** General, Business Processes, Software, Firmware, OS/Firmware and Cryptography.
-   **Any physical product:** Hardware.
-   **Where present:** CPU and PCIe.

That’s close to 30 requirements before any device-specific additions.

For a UEFI vendor, the interesting part is the overlap. Several OCP S.A.F.E. Product Requirements echo what Microsoft already enforces for signing, from exploit protections and SBOMs to dependency updates and rollback protection. Get one review right, and it serves both.

*Where Microsoft’s UEFI signing requirements and OCP S.A.F.E. Product Requirements overlap*

| **Area** | **Microsoft UEFI signing** | **OCP S.A.F.E. Product Requirements** |
| --- | --- | --- |
| Independent security review | Required through OCP S.A.F.E., annually and after a vulnerability or major code change | BP001: an approved SRP reviews design and source code, and the short-form report is published |
| Exploit protections | NX compatibility and memory safety | Required |
| SBOM | SBOM in the PE sections | Required |
| Cryptography | No outdated crypto modules | Cryptography category applies to every product |
| Dependency updates | Enforced | Required |
| Rollback protection | Enforced | Required **Area**  <br>**Microsoft UEFI signing**  <br>**OCP S.A.F.E. Product Requirements**  <br>Independent security review  <br>Required through OCP S.A.F.E., annually and after a vulnerability or major code change  <br>BP001: an approved SRP reviews design and source code, and the short-form report is published  <br>Exploit protections  <br>NX compatibility and memory safety  <br>Required  <br>SBOM  <br>SBOM in the PE sections  <br>Required  <br>Cryptography  <br>No outdated crypto modules  <br>Cryptography category applies to every product  <br>Dependency updates  <br>Enforced  <br>Required  <br>Rollback protection  <br>Enforced  <br>Required |

Not every requirement applies to every product. OCP S.A.F.E. Product Requirements are mapped to product types, and getting that scoping right is the first conversation we have with you. For a UEFI driver or option ROM, the questions become concrete. Does your code expose a debug path? Does it leave data behind? Does it weaken the trust chain the RoT establishes?

The OCP S.A.F.E. Product Requirements explicitly ask vendors to honour their spirit rather than tick boxes after the fact. We hold our reviews to the same standard.

## Why does your choice of SRP matter?

Caliptra is about as scrutinized as firmware gets. It’s open source, backed by the biggest names in the industry, and had already been reviewed by another accredited SRP. When we were engaged to review the same asset afterwards, we found new, significant issues.[**\[3\]**](#fn_3)

That’s not a knock on anyone. Different expert teams see different things, which is why defence in depth applies to reviewers too. But it raises the question every vendor should ask: if your published report is the first look, whose eyes do you want it to be?

## Can you fix findings before your OCP S.A.F.E. report is published?

Here’s the worry I hear most: “If you find that much, my report will look bad.”

The opposite is true, provided you bring us in early. In one engagement, our findings went deep enough that the client decided to hold publication and go back to engineering. None of what we found became public. All of it became fixable.

That’s the system working as designed. The OCP S.A.F.E. workflow is assess, fix, then report. OCP S.A.F.E. Product Requirements state that products don’t have to be vulnerability-free, and they strongly recommend involving reviewers as early as possible.

That’s why we offer a **pre-assessment against OCP S.A.F.E. Scope 1 and the OCP S.A.F.E. Product Requirements** before the formal review. The findings stay private and the fixes land in your code. The report that goes public then describes the product you actually ship, reviewed by a team whose name on it still means something.

## Frequently asked questions

### How often is an OCP S.A.F.E. review required for Microsoft UEFI signing?

Every year, with an immediate re-review after a vulnerability or a major code change.

### Which Microsoft certificate authorities require an OCP S.A.F.E. review?

Every third-party submission to the Microsoft UEFI CA 2011, the Microsoft UEFI CA 2023 and the Microsoft Option ROM UEFI CA 2023.

### Does an OCP S.A.F.E. review have a pass/fail result?

No. The output is a short-form Security Findings Report, published on OCP’s GitHub with your product’s name and your SRP’s name on it.

### Who can perform an OCP S.A.F.E. review?

Only an accredited Security Review Provider (SRP). IOActive is a founding SRP and still works alongside the committee that drives the program.

### What is the difference between OCP S.A.F.E. and OCP S.A.F.E. Product Requirements?

OCP S.A.F.E. proves a competent security review happened. OCP S.A.F.E. Product Requirements, previously known as OCP S.O.L.I.D., define what the device itself must do. Requirement BP001 links the two.

### Does my product have to be vulnerability-free before the report is published?

No. The OCP S.A.F.E. workflow is assess, fix, then report, and the Product Requirements strongly recommend involving reviewers as early as possible.

### How to choose an OCP S.A.F.E. Security Review Provider

An SRP’s report is only worth the reputation behind it. Hyperscalers, Microsoft and your own customers read the name at the bottom. We’ve spent decades earning ours in hardware and firmware security research, and we don’t soften findings to make a report look better.

Cheap reviews are easy to buy. A report you’re proud to publish is harder.

**Book a 30-minute scoping call.** Bring your product and your target submission date. You’ll leave with a Scope 1 plan, an OCP S.A.F.E. Product Requirements applicability view and a quote.

[**Contact Us**](https://www.ioactive.com/contact/)

## About the author

Alfredo Pironti is a Senior Director of Services at IOActive where he is responsible for the Services department across EMEA. Alfredo joined IOActive more than 10 years ago, where he played a key role in expanding IOActive’s presence in Europe, building and scaling consulting teams, growing regional operations, and ultimately leading service delivery throughout the EMEA region.

A recognized expert in applied cryptography and security protocols, Alfredo brings more than 15 years of experience spanning academic research, government service, and commercial cybersecurity consulting. He holds a Ph.D. in Computer Engineering and his research has been recognized through multiple Best Paper Awards at top-tier academic conferences, publications at Black Hat, and the prestigious Levchin Prize for Real-World Cryptography. He has co-authored IETF standards that had lasting impact on the security of widely deployed Internet technologies.
