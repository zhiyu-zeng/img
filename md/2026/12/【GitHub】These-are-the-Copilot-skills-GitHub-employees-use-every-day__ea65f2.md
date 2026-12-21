---
title: 【GitHub】These are the Copilot skills GitHub employees use every day
source: https://blog.github.com/ai-and-ml/github-copilot/these-are-the-copilot-skills-github-employees-use-every-day/
source_host: blog.github.com
clip_date: 2026-12-22T04:20:51+08:00
trace_id: 30d11b81-b625-455e-bb9e-f51c5f85afc7
content_hash: 9cca7ce1bb7a1ccfcc1ca34c0ed9ac00c38bfe8938c3e3de2266c8f61c7f7d48
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-8108-a715-d54c0de10629
ioc: null
---

You change one sentence in a snippet that other documentation pages reuse. Your pull request shows one changed file. Which documentation pages do you review to see the snippet in context?

Laura Coursen ([@lecoursen](https://github.com/lecoursen)), a technical writer at GitHub, built a Copilot skill to find and open the pages she needs to check. Laura still does the review.

I like the line Laura drew. She handed off the setup and kept the judgment. Try asking yourself: **What do I want Copilot to get ready for me?**

An [agent skill](https://docs.github.com/copilot/concepts/agents/about-agent-skills) is a folder with a `SKILL.md` file that tells Copilot when and how to do a task. You can share that folder with a teammate, review changes in a pull request and improve the instructions together.

## Try your first skill in the GitHub Copilot app

First, teach Copilot to tell articles from shared snippets by looking at their file paths. You don’t need the GitHub Docs repository or any of the example files. Copilot will classify the names you give it.

[Download the GitHub Copilot app](https://docs.github.com/copilot/concepts/copilot-surfaces/github-copilot-app) and sign in. Start a local session in a repository you trust.

### 1\. Write the instructions

Ask Copilot to create `.github/skills/sort-docs/SKILL.md` in this session using the text below. Review the file in Changes.

```yaml
--- 
name: sort-docs 
description: Classify a list of documentation paths before a review. 
--- 
Use only the paths supplied in the prompt. Don't use tools. 
Print one line per path, in order: label, colon, space, path. 
Use these labels: 
- Article for .md paths under content/ 
- Shared snippet for .md paths under data/reusables/ 
- Check manually for everything else
```

### 2\. Run the skill

Type `/skills reload`, then ask:

```
Use the sort-docs skill to classify content/start.md
and data/reusables/auth.md.
```

Check that Copilot used sort-docs. Compare the result with the example below.

```
Article: content/start.md
Shared snippet: data/reusables/auth.md
```

If the skill doesn’t appear, check the file path in Changes and open Customize > Skills in the app.

### 3\. Test an unfamiliar file path

Ask, “Use the sort-docs skill to classify README.md.” You should get `Check manually: README.md`. That’s deliberate. The folder names are a convention we chose for this example. Your project might use different ones.

Now go back to that pull request. Suppose the only file that changed was `data/reusables/auth.md`. Our skill flags it as a shared snippet. How do you find the pages that use it?

In a project that includes snippets by filename, search for `auth.md` in your editor. If `content/sign-in.md` includes it, add the sign-in guide to your review list. That page never appeared in the diff. Laura’s skill helps with this next step. Ours only sorts paths.

## Four more workflows at GitHub

You can adapt these example prompts to your own tools and permissions. Dan’s plugin is also publicly available.

### Check a contract summary against the source

**The workflow:** Dan Velton ([@dvelton](https://github.com/dvelton)) in GitHub Legal checks AI summaries against the source. A section number tells you where to look. It doesn’t tell you whether the summary got the clause right.

**The prompt:** “Show me the exact language behind each claim in this summary.”

**The skill:** Dan’s [Eyeball plugin](https://github.com/dvelton/eyeball) includes a [skill](https://github.com/dvelton/eyeball/blob/main/skills/eyeball/SKILL.md) that puts highlighted screenshots of relevant excerpts next to the analysis in a Word document.

**Why it works:** Dan can compare the AI tool's claim with the clause and decide whether he agrees with the interpretation.

### Keep captions clear of video controls

**The workflow:** Amanda Evans Kramer ([@al-evans](https://github.com/al-evans)) works on social media at GitHub. A transcript can get every word right and still leave a viewer trying to read a caption behind a button.

**The prompt:** “Add captions to this vertical clip using the attached SRT. Keep the text clear of the app UI on Instagram Reels and TikTok.”

**The skill:** `embed-captions` breaks the supplied captions into short cues and burns them into the video. It uses Mona Sans in a rounded box, with captions placed in a safe zone away from platform controls.

**Why it works:** The workflow makes caption placement consistent across clips. It also aligns captions to speech and scene cuts, then checks the rendered video for timing issues and flashes.

### Check for a reply before following up

If I ask a question in a message and someone answers on a GitHub Issue, I want to find that reply *before* I send a follow-up email.

So I ask, **“Who am I waiting on this week?”**

I call my skill Cat Herder. It looks for replies across conversations, emails, and GitHub threads it can access. If it can’t find an answer, it drafts a follow-up for me to review.

Sometimes I check the thread and decide nobody needs another ping. When someone does, I edit the draft and send it myself.

### Compare uptime targets with team guidelines

**The workflow:** Mike Crittenden ([@crittermike](https://github.com/crittermike)), an engineering manager at GitHub, compares a service’s uptime target with GitHub’s internal guidelines.

**The prompt:** “Where does this service’s uptime target differ from our guidelines?”

**The skill:** Mike’s `slo-review` compares the service level objective, or SLO, with the guidelines and lists differences for the team to review.

**Why it works:** The team can start with a specific difference and decide whether to change the target or explain the exception.

## Give a teammate a turn

Pick a workflow you repeat. Write down one input, the result you expect, and a case where you’d rather have Copilot ask you than guess. Keep the first version small enough to check by hand.

To share your skill with a project, open a pull request with `.github/skills/<name>/SKILL.md`. Link to it from the README. Include the command, sample input and expected output.

Ask a teammate to try the skill on your branch without you there to explain it. Use their first question to improve `SKILL.md`.

Each person needs access to the repository, Copilot, and any tools or data the workflow uses. Instructions don’t grant or restrict permissions. Use the permission settings in your tools to limit what a skill can do.

## Where to go next

**Use a skill across projects.** For personal use, put it in `~/.copilot/skills/<name>/SKILL.md`. For a team collection, create a private repository such as `my-skills` with a `skills/<name>/SKILL.md` folder structure. Give teammates read access. That alone won’t load the skills. After reviewing a skill, they can copy its whole folder into `~/.copilot/skills/` and start a new local session in the app.

**Prefer the terminal?** Start `copilot` in the same project and enter `/sort-docs content/start.md data/reusables/auth.md`.

**Optionally, preview a public skill with GitHub CLI.** [Install GitHub CLI](https://cli.github.com/) if you want to use this optional path. This is a different tool from the GitHub Copilot app and Copilot CLI. With [GitHub CLI 2.90.0 or later](https://github.com/cli/cli/releases/tag/v2.90.0), run this in your terminal:

```
gh skill preview github/awesome-copilot documentation-writer
```

This shows you the instructions. It doesn’t install the skill or write documentation. Review the files and any scripts before you [install a skill](https://cli.github.com/manual/gh_skill_install). If you adapt someone else’s work, check the license, and keep any required attribution.

**Contribute your own skill.** Remove private details and check that you have permission to share it. If it fills a gap in Awesome Copilot, follow the [contribution guide](https://github.com/github/awesome-copilot/blob/main/CONTRIBUTING.md#adding-skills) to propose it.

You can ask for help in [GitHub Community](https://github.com/orgs/community/discussions/categories/copilot-conversations). For more on sharing skills across tools, see [Build once, run on any agent](https://github.blog/ai-and-ml/github-copilot/build-once-run-on-any-agent-a-practical-guide-to-agent-skills/).

The post [These are the Copilot skills GitHub employees use every day](https://blog.github.com/ai-and-ml/github-copilot/these-are-the-copilot-skills-github-employees-use-every-day/) appeared first on [The GitHub Blog](https://blog.github.com/).
