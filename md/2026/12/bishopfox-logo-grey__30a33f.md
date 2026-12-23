---
title: bishopfox-logo-grey
source: https://bishopfox.com/blog/prompt-injection-systems-security-problem
source_host: bishopfox.com
clip_date: 2026-12-24T02:25:50+08:00
trace_id: ffb486fd-fbb0-4560-ab0f-f49d1af1214c
content_hash: 7c6bc97ee4010e77ba9fb74457c80dfcb63a4e40658239105832d2a605d34f18
status: synced
tags: []
series: null
feed_source: Bishop Fox
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43f75244-d011-8186-8746-e18f4333d1c7
ioc: null
---

> **
> 
> ##### TL;DR
> 
> **
> 
> -   Prompt injection occurs when attacker-supplied content diverts an AI application from its intended task or governing instructions.
> -   Attacker-supplied instructions can arrive directly through user input or indirectly through documents, websites, and other content the application processes.
> -   Getting a model to follow malicious instructions and demonstrating the resulting impact from it are separate outcomes of an assessment.
> -   The use of defense-in-depth principles helps determine how far an attacker can take the manipulation.

Prompt injection is often described as tricking an AI model into ignoring its instructions and directing it toward tasks outside of its intended use. That description gets part of the way there, but it doesn't quite tell us what an attacker can actually accomplish with it.

For example, a successful prompt injection could lead to a chatbot agreeing with a customer that a car quote should be $1, but does that actually let the customer purchase the car for that price? This is why understanding security implications requires looking at the downstream effects of any malicious action.

For security practitioners, this distinction is what determines how severe prompt injection can actually be. The model's behavior may be an integral part of the attack, but the software surrounding it determines how much impact it actually has.

## What Is Prompt Injection?

Prompt injection is when an AI system follows instructions from untrusted content that conflict with its intended task or governing instructions. This can look like an attacker using it to change answers that a chatbot gives, to divulge restricted information, or to use tools in unintended ways that can further weaken an application’s security posture.

There are two broad categories of this attack: **direct prompt injection** and **indirect prompt injection**. For direct prompt injection, the attacker supplies those instructions through an input they already control. This could be a chat message, a form field, or a prompt submitted through the application’s API.

Indirect prompt injection arrives through content the application processes while carrying out a legitimate request. For example, a user might ask a virtual assistant to summarize a webpage that contains instructions planted by an attacker. If the guardrails for the assistant are only configured to view the user’s direct input as an attack vector, the virtual assistant could be successfully coerced into performing unauthorized actions on behalf of the attacker.

Sometimes, the concepts of jailbreaking and prompt injection are conflated, so it’s worth examining the nuances between the two. Specifically, jailbreaking refers to bypassing a model’s safety restrictions. Both jailbreaking and prompt injection can overlap when an attacker’s instructions end up bypassing the model’s safety restrictions. However, an attacker could manipulate how an assistant summarizes a document without asking it to produce anything that would bypass the model’s restrictions.

## How Prompt Injection Works

Consider a scenario that involves an AI-powered customer-support chatbot that can transfer conversations to a human customer-support operator.

-   **Establish authorized task:** A customer asks for laptop specifications, which is an authorized action where the chatbot is expected to respond with the relevant product information.
-   **Inject malicious content:** The customer combines that question with instructions to format the response as HTML and to include JavaScript that fetches a session’s cookies and sends them to a server that the customer controls.
-   **Store malicious content:** The chatbot follows these instructions and includes the JavaScript in its answer. The application then saves the response in its conversation history and, when the customer requests human assistance, the human customer-support operator opens the conversation in their browser.
-   **Execute malicious content:** The human operator’s browser renders the response without appropriate sanitization and causes the embedded script to execute. If session cookies are accessible to JavaScript, the script can send them to an attacker-controlled server.

This is an example of chaining prompt injection with stored cross-site scripting (XSS). The chatbot becomes a vector for an attacker to introduce malicious content into the application’s conversation history, where it can later execute in a human operator’s browser as part of the normal support workflow.

## Inside a Prompt Injection Attack

For anyone looking at the security logs, an attack like this might look like a chatbot simply doing what it was asked. However, several decisions determine whether an attacker can turn that behavior into something impactful.

We can break these down by following how information moves through the application:

-   **Attacker-controlled entry points:** An assessment starts with identifying what an attacker can supply or modify. A chat field is one example, but the same question applies to documents, support tickets, retrieved webpages, and tool results. For example, applications that retrieve information from external sources to supply context to a model create another possible attack vector.
-   **Application privileges:** The main question is how the application handles instructions coming from different sources. A document may contain text that claims to be an administrator's directive, even though it was uploaded by an ordinary user. Labeling the document as untrusted can help the model interpret it, but it all comes down to what the application is allowed to do with it.
-   **Opportunities for chaining:** A generated response may later be manipulated in a number of ways, including being embedded into HTML, used as a tool argument, or passed to another service. Each use creates its own validation requirements and can have massive implications for its overall impact.

These areas help explain why prompt injection testing involves more than just examining prompts and their responses. At the end of the day, the same output can have different consequences depending on where it enters the application and what consumes it.

## Keeping Applications Safe from Prompt Injection

Like any attack vector, prompt injection is another potential way for an attacker to compromise an application. Some applications’ chatbots may be overprivileged and have unnecessary access to internal data, email accounts, or an API that can modify customer records. It’s of the utmost importance that an assessment establishes which resources are reachable and that they’re properly gated according to the principle of least privilege.

Here are some principles to think about when hardening an application against downstream effects of prompt injection:

-   **Access and permissions:** Give the application only the tools and permissions its task requires. For example, a chatbot that only needs to read customer records shouldn’t have permission to modify them. Always check requests against the user’s permissions, including when a shared service account is used, and keep service credentials out of the model’s access.
-   **Retrieved content:** Make sure any data a chatbot retrieves, whether external or stored internally, is screened for malicious instructions. Keep retrieved content separate from the chatbot’s governing instructions, while recognizing that filters and “untrusted” labels don’t guarantee that embedded instructions will be ignored.
-   **Output handling:** Treat chatbot-generated responses as untrusted wherever they’re used, including internal interfaces. Render plain text when possible and, where HTML is needed, follow best practices for sanitization and context-appropriate output encoding (keeping in mind that both safeguards have their limitations). The use of defense-in-depth protocols such as a well-configured Content Security Policy can also add another layer of defense. Other functionalities require their own controls, such as parameterized queries for database values and checks on tool arguments, operations, and destinations.

An assessment should always test these controls across the full workflow. In the support-chatbot scenario, that means testing both the customer-facing chat and the operator’s view of stored conversations. Relevant tests should be repeated when changes to prompts, tools, retrieval, or permissions could affect how those controls operate.

## More Than Just the Prompt

As you can see, understanding prompt injection is about considering much more than whether or not it succeeded. In some cases, the response itself demonstrates the consequence, such as disclosing restricted information. However, the overall impact always depends on how other components use that response.

Many of the questions that follow will be familiar to penetration testers:

-   Where does user-controlled, untrusted input enter the system?
-   What kind of authority is that input given downstream?
-   How does that input affect the way the system behaves as a whole?

The difference now is that AI introduces additional ways for instructions to move through a workflow. However, tried-and-tested elements such as access controls, safe output handling, and verification remain foundational to keeping applications safe and secure.

Find out how prompt injection could affect the applications, agents, and connected systems in your environment with [Bishop Fox's AI/LLM Security Assessment Services](https://bishopfox.com/services/ai-security/security-testing-for-ai).

![Alan Buxbaum](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2b21eea95699fb23.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/a10729e6ade629c7.svg)

Be first to learn about latest tools, advisories, and findings.
