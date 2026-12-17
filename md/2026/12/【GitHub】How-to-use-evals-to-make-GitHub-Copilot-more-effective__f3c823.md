---
title: 【GitHub】How to use evals to make GitHub Copilot more effective
source: https://blog.github.com/ai-and-ml/github-copilot/how-to-use-evals-to-make-github-copilot-more-effective/
source_host: blog.github.com
clip_date: 2026-12-17T08:11:00+08:00
trace_id: 3cfb89c6-8c02-4264-8b3a-4dfe4ab0add7
content_hash: a20ba145644dfc852cacd372dc6b4e4cbf0c1114cb5b41a096ab058b864ee249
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
notion_page_id: 43975244-d011-8189-b6f7-c19255715b4c
ioc: null
---

You use skills to get GitHub Copilot to handle your recurring tasks. But how do you know a skill actually gets every part of the job right, with different inputs and different models? An eval checks that. It runs your task and compares the results to what you expect.

In this walkthrough, you'll pick a task from your own work, or use our example, and decide what a good result looks like. You'll use [GitHub Copilot Evals](https://aka.ms/evals/from-blog) to turn those expectations into an eval. Then you'll build the skill, run the eval to see what needs fixing, and use GitHub Copilot Evals to help fix it. You'll also compare how your skill performs with different models to see which one works best with it.

GitHub Copilot Evals lets you create, run, and review evals by chatting with Copilot. The GitHub Copilot Evals Canvas gives you another way to do the same things: draft and save evals, run them, and read the results.

## Before you begin

-   **Install the tools:** Follow the [GitHub Copilot Evals getting started guide](https://aka.ms/evals/getting-started/from-blog) for the VS Code extension, VS Code Agents, Visual Studio, the GitHub Copilot app, or Copilot CLI. Pick your tool on that page.
-   **Open your project:** Open and trust a local project folder. You'll save the skill and eval there.
    -   If you're evaluating an existing skill, open the project folder that has its files. If the skill is only installed in your Copilot settings, you can copy its folder into your project.
    -   GitHub Copilot app only: start a session attached to that folder rather than a standalone chat. If the Canvas asks you to choose a project folder, choose the same one. If your chat is attached to a different folder, start a new session in the right one.
-   **Know the costs:** Running an eval uses your Copilot AI credits. So do graders that ask an AI model to judge the result, such as whether a summary is clear. By default, nothing runs without your approval, so you can review the tools, permissions, and costs first.

## 1\. Define your task

### Pick a recurring task

Think about a task you do regularly, especially one where you repeat instructions or make corrections, such as preparing your weekly update, summarizing meeting notes into action items, or reviewing a pull request description. Use one you already have in mind, ask Copilot to find one in your past sessions, or choose a task handled by a skill you already use.

If you want Copilot to find a task in your past sessions, ask:

```
Look through my recent Copilot sessions. Which tasks do I ask for most
often, and what do I keep repeating or correcting each time? Suggest two or
three and show me the sessions each one is based on.
```

Pick one job whose result you can judge yourself. If Copilot doesn't find a task you want to use, pick one yourself or use the meeting-notes example below.

### Write down the job and success criteria

Before building anything, get clear on what the job is and what a good result looks like. Copilot can draft this for you.

Give Copilot real examples to work from. Paste the prompt you usually use, or name your skill, plus two or three real inputs, including one where you had to correct the result. If Copilot found your task in past sessions, it can use those instead.

**Ask Copilot**, and type your task on the first line:

```sql
<fill in with your chosen task>

For this task, write a job description based on the examples I've shared or
how I've done it before. Include:

- Job to be done: when I need it, what Copilot should do, and why it
  helps me
- What I'll provide: the inputs, files, or context it needs
- What I want back: the result
- Success criteria: what the result must include, get right, and avoid, and
  what's only nice to have
- Missing or unclear information: what to do instead of guessing

Also pick two or three real inputs from those examples or my past sessions,
including one where I had to correct the result.
```

Read the job description Copilot writes and fix anything that's wrong. You know what a good result looks like. Make each criterion specific enough that you could look at a result and tell whether it passes. For example, "Fits in five bullets or fewer" gives you a clear way to check "Keep it short." For an existing skill, start with what you need from the result. If the criteria only repeat the skill's instructions, you might miss something the skill leaves out.

**Example: A skill that turns meeting notes into action items**

If you are using this example as your task, paste it into the chat instead of the prompt above, along with notes from a recent meeting or two. If you don't have any notes handy, you can ask Copilot to write two short sample meeting notes.

```
The task I picked: Turn meeting notes into action items. Keep this job
description for the next steps. Don't do the task or build anything yet.

- Job to be done: After a meeting, turn my notes into a list of action items
  so nothing gets dropped.
- What I'll provide: My raw meeting notes.
- What I want back: A bulleted list of action items.
- Success criteria:
  - Lists every task someone agreed to do.
  - Gives each item an owner, and a due date when the notes mention one.
  - Leaves out discussion that isn't a task.
  - Nice to have: groups items by owner.
- Missing or unclear information: If a task has no owner, mark it "Owner
  needed" instead of guessing.

Also suggest two or three test inputs, including notes where one task
has no owner.
```

From this, Copilot might suggest using notes from a planning meeting and notes where one task has no owner. A grader could be "Every action item names an owner or says Owner needed."

## 2\. Build the eval

### Create an eval with Copilot

An eval in GitHub Copilot Evals tests a skill, so it needs a skill to point at. That's why you start with an empty skill: a `SKILL.md` with only a name and a short description. Then you write the eval, so you know what the skill has to get right before you write its instructions.

If you're starting a new skill, **in the same chat, ask Copilot:**

```
Create an empty skill with the right name for this task. Don't add any
instructions yet.
```

Then, **in the same chat, ask Copilot:**

```
Use GitHub Copilot Evals to create an eval for a skill that handles this
task, based on the job description we wrote.
```

If you picked a skill you already use, **ask Copilot this instead:**

```
Use GitHub Copilot Evals to create an eval for my skill, based on the job
description we wrote.
```

Copilot will usually suggest a few test cases and ask which ones the eval should cover. Pick the ones that match your real work. Copilot then creates the eval and saves it in your project. It has two main parts:

-   **Stimuli:** your test cases. Each stimulus is one of your sample inputs paired with a request.
-   **Graders:** rules listed under each stimulus that decide whether a result meets your criteria.

### Review the eval before you run it

Review the eval Copilot wrote, including its stimuli and graders. Ask Copilot to explain anything you're not sure about, and to change anything that doesn't match your criteria. Check that:

-   The test cases look like your real work.
-   Missing an essential requirement causes a grader to fail.
-   A correct answer still passes if it's worded differently or includes an extra detail from the input.
-   A grader records whether Copilot used your skill. Keep the skill's name out of the test requests so Copilot has to pick it up on its own, as it would in your normal work.

If you started with an empty skill, you can **ask Copilot:**

```
Run the eval now.
```

This shows what Copilot can already handle on its own, and what the skill needs to help it with.

## 3\. Build the skill to pass the eval

You have a skill and an eval. If you're starting from an empty skill, **ask Copilot:**

```
Now write the skill and run the eval.
```

If you picked a skill you already use, **ask Copilot this instead:**

```
Run the eval on my skill.
```

### Review the results

Copilot runs the eval once and shows you the results. You can read the results in the Canvas. Ask Copilot to open it if it isn't already open. You can also ask Copilot to walk through the results in chat.

Make sure the model answered each test case, then read its answers alongside the graders. A passing grader can miss a weak answer.

### Fix what fails

If any graders fail, or the eval couldn't run, figure out why before making changes. A failure can mean the skill needs work. It can also mean the eval needs fixing: a grader is too strict, unclear, or wrong, a test case doesn't match your real work, or something in the eval kept it from running. **Ask Copilot:**

```
Review the results with me. For each failure, tell me whether the skill or
the eval needs to change.
```

For each failure, decide what needs to change. Only change a grader or test case when it doesn't match your success criteria or your real work. Then **ask Copilot:**

```
Make one focused improvement based on the review, to the skill, or to the
eval if it couldn't run or doesn't match my success criteria. Then run the
eval again.
```

Look at the edit and the new results. In the Canvas, you can compare this run with your first run side by side to see what improved. Keep the change if it helps, or ask Copilot to undo it. Then repeat the prompt to fix the next failure until the eval passes. If you're OK with letting Copilot iterate on its own, add "Keep going until the eval passes" to the prompt.

### Check that it passes consistently

When the eval passes, check that Copilot hasn't weakened the graders or copied details from your test cases into the skill. Either can make a weak skill look better.

AI output can vary, so one passing run is limited evidence. **Ask Copilot:**

```
Run the eval three more times to check that the skill passes consistently.
```

If any run fails, go back to **Fix what fails**.

## Bonus: Compare models

Your skill might work well with one model and miss requirements with another. An eval lets you see how the models you use handle this task, how long they take, and how much they cost.

Pick three models you can use. You'll find them in your Copilot tool's model picker. **Ask Copilot**, and fill in their names:

```sql
Run the eval with each of these models:
<fill in with three models you can use>

Compare how they did. For each model, show which graders passed, whether it
loaded the skill, how long each test case took, how many tokens it used, and
what it cost.
```

Keep the test cases, skill, graders, and other settings the same across models so you're only comparing the model.

When you compare the results, look at the items below. The eval records all of them, but Copilot might not show every one in its summary. If something is missing, ask Copilot for it.

-   **Getting it right:** See which graders passed and read the outputs. For each model, check whether it loaded the skill. A model can give a good answer without loading it.
-   **Speed:** See how long each test case took.
-   **Token use:** Tokens are the pieces of text a model reads and writes. Compare how many tokens each run used. Fewer tokens for a result of the same quality is better.
-   **Cost:** Compare AI credit use. Models charge different rates, so similar token counts can still cost different amounts. See [Models and pricing for GitHub Copilot](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing) for current rates.

One run per model isn't enough to decide. Run the eval a few more times with each model before you pick one, especially when two models look close.

If you want the skill to work better with a particular model, ask Copilot to improve the skill using *that model's results*. Then run the eval again with every model you want the skill to work with. A change that helps one model can hurt another, so check that each fix holds up across all of them.

## Congratulations!

You defined what good looks like, turned it into an eval, and used the results to build or improve your skill through eval-driven development. You also have an eval you can reuse to compare models on work you actually do.

As you run into new situations in your work, ask Copilot to add them to your eval as new stimuli and graders.

* * *

## Optional: more things you can try

-   **Try a newly released model.** When a new model comes out, run your skill's eval with it. See whether it does better or worse than the model you use now, and whether you can improve your skill to work better with it.
-   **Cut token use by 20%.** Try reducing average total input and output tokens per run by at least 20% while the same graders still pass. Compare repeated runs before and after the edit, using the same test cases, model, and settings.
-   **Check which skill runs.** Put two skills for different tasks in your project, such as one for release notes and one for pull request descriptions. Ask Copilot to add both to the eval and check which skill each request loads. Include an unrelated request where neither should load.
-   **Share a skill with your team.** Use [GitHub's plugin marketplace starter](https://github.com/github/plugin-marketplace-starter) to create a marketplace for your team's skills and keep their evals in the same repo. The template includes a sample eval and a GitHub Actions workflow you can set up to run a skill's eval when a pull request from the same repo changes that skill.
-   **Check changes before they merge.** The Evals Action runs your evals in GitHub Actions for supported pull requests. The [Evals Action quick start](https://github.com/github/evals-action#quick-start) covers its same-repository branch, runner, and billing requirements.
-   **Learn what runs your evals.** GitHub Copilot Evals uses Vally to run your evals. [Read about Vally](https://aka.ms/vally) to see how it works.

## Share feedback and what you built

What was useful, where did you get stuck, and what should we improve in GitHub Copilot Evals or Vally, the tool that runs your evals? [Share your feedback](https://aka.ms/evals/feedback) through our public GitHub Issue tracker; posting requires a GitHub account.

We want to know what you built! [Share your skill and eval](https://github.com/github/evals/issues/new?template=showcase.yml) with us. Tell us about the task, the graders you created, and what you learned, including anything that still fails. Include only material you have permission to share.

The post [How to use evals to make GitHub Copilot more effective](https://blog.github.com/ai-and-ml/github-copilot/how-to-use-evals-to-make-github-copilot-more-effective/) appeared first on [The GitHub Blog](https://blog.github.com/).
