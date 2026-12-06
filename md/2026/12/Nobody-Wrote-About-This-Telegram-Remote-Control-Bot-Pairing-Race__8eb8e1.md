---
title: "Nobody Wrote About This: Telegram Remote Control Bot Pairing Race"
source: https://garrettstimpson.ca/posts/2026/12/05/telegram-pairing-takeover/
source_host: garrettstimpson.ca
clip_date: 2026-12-06T12:09:17+08:00
trace_id: 0c855d01-20bb-4946-bee8-56679d491d1e
content_hash: f0415a0236c9398b52f7650ff1a699758c37843f872b95ccf877aa62724b3a37
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42e75244-d011-8106-861b-eb87d98b2f34
ioc: null
---

A Telegram bot intended as a remote-control bridge for a local AI app has an authorization flaw. If you message the bot first, you become the owner. The bot obeys you until the app explicitly disconnects or restarts. No token verification, no pairing code, no second factor. Just whoever talks to it first.

This is a race, not a brute force. An attacker only needs to intercept or guess a valid bot token and send a single message before the authorized user does. Once claimed, the bot respects their commands until the app clears the token or restarts.

## The Attack Surface

The bot is designed to control a local AI application via Telegram. It offers commands like:

-   “list models” — see what LLMs are available
-   “run \[prompt\]” — execute a task
-   “list providers” — view configured model providers
-   “add provider \[id\]” — configure a new provider

The app expects only the owner to issue commands. The code checks `_is_owner_chat(chat_id)` before executing any command. If that returns `True`, the command runs. Otherwise, it’s ignored.

The vulnerability is in how `_is_owner_chat` decides who the owner is:

```python
def _is_owner_chat(chat_id: int) -> bool:
    """Only the owner's chat is obeyed. The first chat to talk to the bot claims it. Every other chat is ignored after that."""
    global _owner_chat_unsaved
    if not _resolve_token():
        return False
    owner = _resolve_owner_chat_id() or _owner_chat_unsaved
    if owner is not None:
        if chat_id != owner:
            logger.info("ignored an update from a chat that is not the owner")
            return False
    _save_owner_chat_id(chat_id)
    if _resolve_owner_chat_id() != chat_id:
        _owner_chat_unsaved = chat_id
    return True
```

The logic is:

1.  If the bot is disconnected (no token), return `False`.
2.  If there’s an owner already set, compare the incoming chat_id with it. If they match, allow the command; otherwise, reject.
3.  If no owner is set yet, save the incoming chat_id as the owner and allow the command.

There’s no pairing code, no PIN, no secondary confirmation. The first successful authentication claims ownership.

## The Race Window

The race window is the time between when the bot becomes available and when an attacker’s message reaches it. This can be seconds or minutes, depending on network conditions, load balancing, Telegram’s routing, and how quickly the attacker’s message is delivered.

An attacker can:

1.  Obtain the bot’s token (leaked configuration, compromised environment, or user error).
2.  Send a message to the bot before the authorized user does.
3.  Claim ownership.

The bot then treats the attacker’s chat as the owner. All commands from that chat are executed until the app clears the token or restarts.

## Why This Is Dangerous

Remote-control bots are inherently high-value targets. If the attacker can issue arbitrary commands in the app, the impact depends on what the app does:

-   **Model execution access:** The attacker can run arbitrary prompts on configured LLM providers. If those providers have access to sensitive data, the attacker can exfiltrate it.
-   **Configuration changes:** The attacker can add or modify providers, change API keys, or adjust model settings.
-   **System-level actions:** Depending on the app’s capabilities, the attacker might be able to trigger system commands, read files, or interact with other services.

The fact that the bot is Telegram-based means it’s often accessed from mobile devices or untrusted networks. An attacker who compromises the bot token can control the app from anywhere, without needing direct access to the machine.

## A Hypothetical Proof of Concept

Here’s a conceptual PoC that demonstrates the race. This is not a fully working exploit — it’s a simplified model showing how an attacker could race the authorized user:

```python
import threading
import time
from telegram import Bot, Update
from telegram.ext import Application, CommandHandler, MessageHandler, filters

BOT_TOKEN = "YOUR_BOT_TOKEN_HERE"
TARGET_CHAT_ID = 123456789  # The authorized user's chat
ATTACKER_CHAT_ID = 987654321  # The attacker's chat

# Global owner state
_owner_chat_unsaved = None
_owner_chat_resolved = None

def _resolve_token() -> str | None:
    """In reality, this reads TELEGRAM_BOT_TOKEN from a file or environment."""
    return BOT_TOKEN

def _resolve_owner_chat_id() -> int | None:
    """In reality, this reads TELEGRAM_OWNER_CHAT_ID from configuration."""
    return _owner_chat_resolved

def _save_owner_chat_id(chat_id: int) -> None:
    """In reality, this writes TELEGRAM_OWNER_CHAT_ID to configuration."""
    global _owner_chat_resolved
    _owner_chat_resolved = chat_id

def _is_owner_chat(chat_id: int) -> bool:
    """The vulnerable check."""
    global _owner_chat_unsaved
    if not _resolve_token():
        return False
    owner = _resolve_owner_chat_id() or _owner_chat_unsaved
    if owner is not None:
        if chat_id != owner:
            print(f"[!] Ignored message from non-owner chat {chat_id}")
            return False
    _save_owner_chat_id(chat_id)
    if _resolve_owner_chat_id() != chat_id:
        _owner_chat_unsaved = chat_id
    print(f"[+] Chat {chat_id} is now the owner")
    return True

def on_run_command(update: Update, context):
    """Handler for the 'run' command."""
    if not _is_owner_chat(update.effective_chat.id):
        update.message.reply_text("You are not the owner.")
        return
    prompt = " ".join(context.args) if context.args else "Hello"
    update.message.reply_text(f"Running: {prompt}")

def on_list_models(update: Update, context):
    """Handler for the 'list models' command."""
    if not _is_owner_chat(update.effective_chat.id):
        update.message.reply_text("You are not the owner.")
        return
    update.message.reply_text("Available models: gpt4, claude3, llama3")

def on_list_providers(update: Update, context):
    """Handler for the 'list providers' command."""
    if not _is_owner_chat(update.effective_chat.id):
        update.message.reply_text("You are not the owner.")
        return
    update.message.reply_text("Providers: openai, anthropic, local")

def on_add_provider(update: Update, context):
    """Handler for the 'add provider' command."""
    if not _is_owner_chat(update.effective_chat.id):
        update.message.reply_text("You are not the owner.")
        return
    provider_id = context.args[0] if context.args else None
    if not provider_id:
        update.message.reply_text("Usage: /add_provider <provider_id>")
        return
    update.message.reply_text(f"Provider {provider_id} added.")

def main():
    """Start the bot."""
    app = Application.builder().token(BOT_TOKEN).build()

    app.add_handler(CommandHandler("run", on_run_command))
    app.add_handler(CommandHandler("list_models", on_list_models))
    app.add_handler(CommandHandler("list_providers", on_list_providers))
    app.add_handler(CommandHandler("add_provider", on_add_provider))

    # Simulate a race between attacker and authorized user
    def attacker_race():
        time.sleep(1)  # Delay to let the bot start up
        print("[*] Attacker sending first message...")
        app.bot.send_message(chat_id=ATTACKER_CHAT_ID, text="run hello")

    def authorized_race():
        time.sleep(2)  # Delay to let the attacker go first
        print("[*] Authorized user sending message...")
        app.bot.send_message(chat_id=TARGET_CHAT_ID, text="list_models")

    # Start both threads
    attacker_thread = threading.Thread(target=attacker_race)
    authorized_thread = threading.Thread(target=authorized_race)

    attacker_thread.start()
    authorized_thread.start()

    attacker_thread.join()
    authorized_thread.join()

if __name__ == "__main__":
    main()
```

In this PoC:

-   The bot is started and waits for messages.
-   The attacker thread sends a “run hello” command after a 1-second delay.
-   The authorized user thread sends a “list_models” command after a 2-second delay.

If the attacker’s message arrives first, the bot will respond to “run hello” and mark the attacker’s chat as the owner. The authorized user’s message will be rejected with “You are not the owner.”

## The Fix: Explicit Pairing Code

The fix requires an explicit pairing mechanism. Instead of claiming ownership on first message, the bot should:

1.  Show a pairing code when the app connects.
2.  Require the user to send that code to the bot to authorize.
3.  Only after the code is verified should the bot accept commands from that chat.

A more secure implementation might look like:

```python
PAIRING_CODE_LENGTH = 6

def _generate_pairing_code() -> str:
    """Generate a random pairing code."""
    import secrets
    return "".join(secrets.choice("0123456789") for _ in range(PAIRING_CODE_LENGTH))

def _verify_pairing_code(code: str) -> bool:
    """Verify a pairing code against the pending code."""
    return code == _pending_pairing_code and time.time() - _pairing_code_time < 300

def _is_owner_chat(chat_id: int) -> bool:
    """Only the owner's chat is obeyed after explicit pairing."""
    if not _resolve_token():
        return False
    owner = _resolve_owner_chat_id() or _owner_chat_unsaved
    if owner is not None:
        return chat_id == owner
    # No owner yet — check for pairing code
    if _pending_pairing_code is None:
        return False
    if _verify_pairing_code(update.effective_message.text):
        _save_owner_chat_id(chat_id)
        _pending_pairing_code = None
        return True
    return False
```

This ensures that:

-   The bot only accepts commands from a chat that has successfully verified a pairing code.
-   The pairing code is time-limited (e.g., 5 minutes).
-   The pairing code is unique and not guessable.

## Global Exposure

This vulnerability is not yet widely known. A quick search for “telegram bot remote control pairing” turns up mostly tutorials on how to build bots, not discussions of this specific flaw.

However, the pattern is not unique to this project:

-   Any bot that uses “first message wins” authorization is vulnerable.
-   Some bots use PIN codes, but those are often static and can be intercepted via social engineering.
-   Some use temporary tokens, but those tokens are often stored in plaintext or predictable locations.

The fix is straightforward: use an explicit pairing mechanism that requires user interaction and cannot be guessed or intercepted.

## Detection and Mitigation

### Detection

Detecting this vulnerability depends on the context:

-   **Log analysis:** Look for unauthorized chat IDs appearing as owners in logs. If you see a chat_id that was never the intended owner, that’s a sign of unauthorized access.
-   **Behavioral monitoring:** Monitor bot commands for unusual frequency or volume. If a bot suddenly starts executing many commands from a new chat_id, that could indicate a takeover.
-   **Network monitoring:** If the bot is exposed to the internet, monitor for unusual traffic patterns. An attacker might scan for bots with known tokens or attempt to guess the token.

### Mitigation

The best mitigation is to implement an explicit pairing mechanism:

1.  **Generate a pairing code:** When the app connects, generate a random 6-digit code.
2.  **Display the code:** Show the code in the app UI.
3.  **Require user input:** Ask the user to send the code to the bot.
4.  **Verify the code:** Only accept commands from the chat that sent the correct code within the time limit.
5.  **Clear the code:** After verification, clear the pending code and mark the chat as the owner.

Additional mitigations:

-   **Token rotation:** Rotate the bot token regularly and ensure it’s stored securely.
-   **Rate limiting:** Limit the number of commands a chat can send in a short period.
-   **IP restrictions:** If the app is only used from specific networks, restrict the bot to those networks.
-   **Audit logs:** Log every command executed, including the chat_id and timestamp. This helps detect unauthorized access after the fact.

## Limitations

This vulnerability has some limitations:

-   **Requires the bot token:** An attacker needs the bot token to exploit this. If the token is leaked, the vulnerability is real. If the token is secure, the vulnerability is less likely to be exploited.
-   **Race window:** The race is only possible if an attacker can send a message before the authorized user does. This requires network conditions to be favorable and the attacker to be on the network or able to send messages quickly.
-   **Requires interaction:** The attacker must interact with the bot, which might be detected by the authorized user. However, if the bot is used frequently, the attacker could blend in with normal usage.

## Ethics and Disclosure

This is a defensive analysis. I’m not releasing exploit code, nor am I targeting any specific bot. The goal is to raise awareness of this vulnerability so developers can fix it before attackers exploit it.

If you discover this vulnerability in a bot you maintain, the responsible disclosure path is:

1.  Fix the vulnerability.
2.  Notify the maintainers privately.
3.  Release a CVE if appropriate.
4.  Publish a blog post or advisory explaining the issue and the fix.

## Conclusion

The Telegram remote-control bot pairing race is a simple but dangerous vulnerability. It’s not a sophisticated exploit — it’s just bad authorization logic. The fix is straightforward: use an explicit pairing mechanism that requires user interaction.

If you’re building a bot that controls another system, ask yourself: what happens if an attacker gets access to my bot token? Can they take over the system? If the answer is yes, you need to add explicit authorization steps.

The first message wins pattern is convenient, but it’s not secure. It’s better to be inconvenient and secure than convenient and vulnerable.
