---
title: "Hello and Goodbye: Extracting WHfB Keys and PINs"
source: https://trustedsec.com/blog/hello-and-goodbye-extracting-whfb-keys-and-pins
source_host: trustedsec.com
clip_date: 2026-12-16T03:16:19+08:00
trace_id: 0a53d3a1-4c1d-4a36-a1b5-c54ac58dee54
content_hash: 97bea7cec257dc6633e686b0e3fe069cc294050737d61b6ce1c5f42aa4e0f2c0
status: synced
tags: []
series: null
feed_source: TrustedSec
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 43775244-d011-8129-98c7-ff2d0823b420
ioc: null
---

Windows Hello for Business (WHfB) is Microsoft’s passwordless future for their customers. However, WHfB is also a post-exploitation goldmine for attackers looking to compromise users and the cloud environment they belong to.

In this blog, I will be providing an overview on WHfB, explaining what it is, how it works, and a tool I created to abuse WHfB to escalate privileges within an Azure cloud environment. WHfB is Microsoft’s answer to passwordless authentication. Instead of a typical password, your device stores a private key protected by your PIN or a TPM chip. When you sign in with your PIN, Windows uses that key to prove your identity to Entra ID when authentication occurs. The result is a Primary Refresh Token (PRT) that satisfies MFA by default. This PRT can be exchanged for a token as the target user, then be used to access resources or escalate privileges in Azure.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e0d457da78688a2e.png)

Figure 1 - Let's Trade!

## How WHfB Key Storage Works

When a user enrolls in WHfB on an Entra-joined device, Windows generates an RSA-2048 key pair. The public key gets registered with Entra ID and bound to both the user’s and the device’s identities. The private key stays on the device inside the Next Generation Credential (NGC) container.

WHfB is sold as phishing-resistant, and organizations are using it as primary authentication. Here’s what happens when you have local admin access.

This container is located in the following directory: *C:\\Windows\\ServiceProfiles\\LocalService\\AppData\\Local\\Microsoft\\Ngc.*

Note: All tests were performed using a Windows 11 VM.

The NGC container isn't just a key file. It's a multi-layered structure:

```lua
Ngc/
  {CONTAINER-GUID}/
    1.dat --- User SID
    7.dat --- Key Storage Provider name
    Protectors/
      1/
        1.dat --- Provider name ("Microsoft Software Key Storage Provider")
        2.dat --- Protector key GUID
        15.dat --- InputData blob (RSA-encrypted)
    {ITEM-GUID}/
      {HASH}/
        1.dat --- Item name ("login.windows.net/{tenant}/{user}")
        3.dat --- Authentication key GUID
```

There are two (2) different kinds of RSA key pairs used in this process, as explained below.

-   Protector Key - This key is encrypted with DPAPI using the user’s PIN as the derived secret. Its purpose is to unwrap the InputData blob, and it is referenced in *Protectors/1/2.dat.*
-   Authentication Key - This is the key registered with Entra ID. It is also DPAPI encrypted, but the derived secret is not the user’s PIN. Instead, it’s the *SignPIN,* a 32-byte value embedded within the InputData blob.

Both of these keys are stored as CNG key files in the following directory: *C:\\Windows\\ServiceProfiles\\LocalService\\AppData\\Roaming\\Microsoft\\Crypto\\Keys*

## HelloThief

This two (2) layer design means a single valid PIN can unlock everything. To demonstrate this, I created ***HelloThief****,* a post-exploitation tool that remotely extracts WHfB private keys from Entra ID-joined Windows devices over the SMB protocol. Users can brute-force or recover the protecting PIN offline using tools like ***Hashcat***, as ***HelloThief*** includes a dedicated ***Hashcat*** output option. For example, a four (4) digit PIN can be recovered in approximately 15 seconds using Python, while a six (6) digit PIN takes roughly 25 minutes. For longer or alphanumeric PINs, ***HelloThief*** exports in ***Hashcat*** mode 28100. With a RTX 4090, a six (6) digit numeric PIN can be recovered in seconds. Once the PIN is recovered, the stolen key can be used to authenticate to Entra ID as the victim user.

Because WHfB is treated as a multi-factor credential by design, the PRT satisfies MFA requirements, allowing successful authentication using the PRT alone.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e7c2eadd224fffc.png)

Figure 2 - Protection From a PIN

### Prerequisites

-   Local administrative credentials on the target device (password or NTLM hash)
-   An Entra ID-joined target device
-   At least one (1) user enrolled in WHfB on the target device
-   SMB access to the target device
-   WHfB keys backed by the Software Key Storage Provider

## The Attack Chain

| **Step** | **Action** | **Result** |
| --- | --- | --- |
| **1** | **SMB Extraction -** Pull NGC data, CNG keys, DPAPI master keys, and registry hives from the target device. | Encrypted key blobs, ***SYSTEM*** hive, and ***SECURITY*** hive extracted |
| **2** | **DPAPI Key Recovery -** Extract *DPAPI_SYSTEM* from the ***SECURITY*** hive and use it to decrypt the *DPAPI* master keys. | Decrypted DPAPI master keys |
| **3** | **PIN Recovery -** Brute-force or recover the Windows Hello PIN using the recovered key material. | Protector RSA private key |
| **4** | **Protector Key Decryption -** RSA-decrypt the `InputData` blob using the recovered protector key. | *SignPIN and DecryptPIN* |
| **5** | **Authentication Key Recovery -** Use *SignPIN* to decrypt the Windows Hello authentication key. | Authentication RSA private key (PEM) |
| **6** | **Device Registration -** Register an attacker-controlled device using the recovered authentication material. | Device certificate and private key |
| **7** | **PRT Acquisition -** Construct the nested JWT and submit a PRT request using the authentication key and device certificate. | Primary Refresh Token (PRT) and session key |
| **8** | **Token Exchange -** Exchange the PRT for an access token. | Access token with MFA satisfied |

## Demo

***HelloThief*** connects to the target device via SMB using local administrator credentials to extract artifacts from the *C$* share. The tool will save the ***SYSTEM*** and ***SECURITY*** registry hives using the Remote Registry protocol. Next, the tool collects the NGC container, CNG key files, DPAPI master keys, machine certificates, and the system vault.

The *“STATUS_ACCESS_DENIED”* error on the NGC directory shows the container is ACL-restricted to *NT AUTHORITY\\SYSTEM*. In this instance, ***HelloThief*** automatically falls back to creating a temporary service to copy the directory as ***SYSTEM.*** Once collection is complete, the tool extracts the 44-byte DPAPI_SYSTEM secret from the ***SECURITY*** hive to decrypt the DPAPI master keys, generating the raw decryption keys required for all subsequent steps.

If you don’t have the PIN:

```bash
# Extract artifacts and export hashcat hash
# python3 hellothief.py remote -t <TARGET_IP> -u <ADMIN_USER> -p '<ADMIN_PASSWORD>' --hashcat-only -o ./loot

# Re-run with cracked PIN to decrypt keys
# python3 hellothief.py offline --loot-dir ./loot --pin <CRACKED_PIN>
```

If you have the PIN:

```
# python3 hellothief.py remote -t <TARGET_IP> -u <LOCAL_ADMIN> -p '<PASSWORD>' --pin <PIN> --entra-user <UPN> --recover-password -o ./loot
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3ad607c65328976b.png)

Figure 3 - Extraction Over SMB

Once the artifacts are collected, ***HelloThief*** parses the NGC container to identify the user’s enrollment. It extracts the device transport keys and the device RSA key, both of which are required for the outer JWT during PRT authentication. The tool then identifies the protector key GUID within the NGC container and locates the corresponding CNG key file on disk. By combining the DPAPI master key with the user’s PIN (derived via PBKDF2-SHA256 using the extracted salt and 10,000 iterations), the tool decrypts the protector key’s RSA private key content.

As shown in the screenshot below, ***HelloThief*** locates the protector key GUID from the NGC container, identifies the matching CNG key file, extracts the PBKDF2 salt and round count from the key properties, derives the smartCardSecret from the PIN, and finally decrypts the RSA private key material.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb7393f067b93678.png)

Figure 4 - Protector Key Decryption

Once the protector key is decrypted, ***HelloThief*** performs an RSA decryption of the 256-byte *InputData* blob to reveal two (2) 32-byte secrets: (*DecryptPIN* and *SignPIN*). The *SignPIN* is used in place of the user’s PIN within the PBKDF2 to SHA-512 derivation chain, to produce a distinct smartCardSecret. In turn, this decrypts the authentication key registered to Entra ID.

The screenshot below illustrates the authentication key binding, confirming that it is explicitly tied to a specific user and tenant. Similarly, the *DecryptPIN* is used to unlock the vault key, enabling the recovery of the user’s cached Entra password. Ultimately, a single recovered PIN yields three (3) separate RSA private keys and the complete authentication chain required to impersonate the target user.

The *SignPIN, DecryptPIN*, and *Auth Key* are the primary artifacts recovered during this process.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1464827ae488d784.png)

Figure 5 - InputData, Auth Key, Vault Key

Following the successful extraction of the WHfB key and recovery of the user’s key material, ***HelloThief*** possesses all the necessary components to authenticate to Entra ID as the target user.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0c8cc9244a13d176.png)

Figure 6 - Successful Extraction

Because the PRT response encrypts the session key using the original device’s transport key, the attacker must register a controlled device via ***roadtx***. The registration provides the attacker with RSA transport keys under their own control, enabling the decryption of the session key within the PRT response. Since Entra ID validates the NGC key’s ***kid*** header against its registered key binding and not against the device certificate in the outer JWT’s ***x5c*** header, the stolen authentication key remains valid when paired with any registered device. This is why an attacker can register a new device via ***roadtx*** and still authenticate as the victim.

```cpp
# roadtx device -n <DEVICE_NAME>
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/99050d7a5e9d853b.png)

Figure 7 - Device Registration

This generates a nested JWT in which the inner JWT is signed with the stolen authentication key and contains the NGC ***kid*** header used by Entra to locate the registered credential. The outer JWT encapsulates this as the assertion claim, signed with the attacker device RSA key and including the device certificate in the ***x5c*** header. Upon validating both signatures and confirming the NGC key’s registration to the target user, Entra ID returns a PRT containing the encrypted session key.

```cpp
# roadtx prt -c <DEVICE_CERT>.pem -k <DEVICE_KEY>.key -hk ./loot/<AUTH_KEY>.pem -u <UPN>
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7ae7102ef5a647c9.png)

Figure 8 - Obtaining PRT With roadtx

Finally, ***roadtx*** exchanges the PRT for a Microsoft Graph access token. During this process, the PRT’s MFA claim is propagated into the resulting access token. The token is scoped to Microsoft Graph, granting access to any Graph API endpoint available to the victim. Consequently, any conditional access policies requiring MFA are bypassed, as WHfB satisfies the MFA requirement.

```bash
# roadtx prtauth -r https://graph.microsoft.com 
                                                                                                                                              
# cat .roadtools_auth
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a843056481c5b0d5.png)

Figure 9 - PRT Exchanged for Access Token

The below Graph API call confirms we are authenticated as the target user using the previous access token we just obtained.

```bash
# curl -s -H “Authorization: Bearer $TOKEN” “https://graph.microsoft.com/v1.0/me” | python3 -m json.tool
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/780ee7cf57392a49.png)

Figure 10 - Hijacked Global Admin User

The below Graph API call confirms the victim user holds the *Global Administrator* role.

```bash
# curl -s -H "Authorization: Bearer $TOKEN" https://graph.microsoft.com/v1.0/me/memberOf python3 -m json.tool
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7ba033c7b2452ba6.png)

Figure 11 - Hijacked Global Admin

Below, you can see the *amr* claim shows *‘mfa’* in the decoded access token. Because the PRT already carries the MFA claim, organizations must enforce device compliance or TPM-backed keys to defend against this attack.

```python
import json, base64                                                                                                                                                                         
token = json.load(open('.roadtools_auth'))['accessToken']                                                                                                                                   
payload = token.split('.')[1] + '=='                                                                                                                                                        
claims = json.loads(base64.urlsafe_b64decode(payload))                                                                                                                                      
print(f"amr: {claims['amr']}")  # ['rsa', 'mfa']
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f378f5909ed0df48.png)

Figure 12 - Decoded Token

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e2d2b978e6273920.png)

Figure 13 - No TPM = Little Protection

## What I Found

*Session revocation:* The *revokeSignInSessions* function is the standard Entra ID mechanism for invalidating refresh tokens and session states. However, because WHfB NGC keys are asymmetric authentication credentials rather than refresh tokens, they are not affected by this action. Consequently, a stolen authentication key can still be used to successfully request a new PRT.

*Device Binding:* Entra ID enforces an immutable, server-side binding between the NGC key and the device on which it was originally enrolled. Testing confirmed that presenting a stolen authentication key from a disabled device, paired with a certificate in the outer JWT, results in an AADSTS130007 error. This error specifically references the disabled source device. Therefore, an attacker cannot circumvent remediation by registering a new device. Disabling the original source device effectively neutralizes the stolen key across all authentication flows.

### Detection

| **Indicator** | **What to Look For** |
| --- | --- |
| **Administrative Share Access** Event 5140/5145 | Look for an administrator account accessing *C$* on a device outside normal IT operations. *HelloThief* pulls data through the *C$* share, making this a potential initial indicator. |
| **Temporary Service Creation** Event 7045/Sysmon Event 1 | Look for a short-lived service running `robocopy` *as* `SYSTEM` that appears and disappears within seconds. This may indicate *HelloThief's* fallback mechanism when NGC directory ACLs prevent direct SMB access. |
| **Registry Hive Export** Event 4656/4663 | Look for the `SYSTEM` *and* `SECURITY` hives being saved to temporary files through Remote Registry. These hives are not normally exported during standard operations. |
| **Sensitive CNG Key File Access** | Look for a non-SYSTEM process accessing files under *ServiceProfiles\\LocalService\\AppData\\Roaming\\Microsoft\\Crypto\\Keys* should be investigated, particularly when combined with other indicators. |

### Entra ID

| **Indicator** | **What to Look For** |
| --- | --- |
| **New Device Registration From an Unusual IP Address** | Look for a new device object appearing in Entra ID from an IP address that does not correspond to the user's normal corporate network or activity. |
| **PRT Request With a Mismatched Device** | The NGC key's ***kid*** maps to one (1) device while the outer JWT's ***x5c*** certificate belongs to a different device. This cross-device pattern can indicate use of a stolen WHfB key. |
| **Sign-In From an Unrecognized Device** | Look for sign-in logs showing a device ID that does not correspond to an expected Intune-enrolled or compliant device. A newly registered device immediately requesting authentication for a highly privileged account is particularly suspicious. |
| **Anomalous Token Exchange** | Look for PRT-to-access-token exchanges originating from an IP address, geographic location, or device that does not match the user's established activity patterns. |

### Remediation

If WHfB key compromise is suspected, adhere to the following best practices:

| **Action** | **Purpose** |
| --- | --- |
| **Disable the source device immediately.** | Treat this as the primary containment action. Disabling the device in Entra ID prevents further PRT authentication flows associated with the compromised device. |
| **Delete the compromised WHfB key registration.** | Remove the affected WHfB authentication method from the user's Entra ID authentication methods. This invalidates the specific compromised key. |
| **Revoke all sessions.** | Use the *revokeSignInSessions* option to invalidate existing refresh tokens and PRT-related session artifacts. This should supplement device disablement rather than replace it. *revokeSignInSessions* doesn't kill WHfB keys because they're asymmetric credentials, not session tokens. |
| **Reset the user's PIN and re-enroll WHfB.** | After the device has been remediated, have the user establish a new PIN and re-enroll WHfB from a trusted device, generating a new key pair. |
| **Require TPM-backed WHfB keys.** | Use Intune policy to require hardware-backed WHfB keys. This significantly reduces the ability to extract private key material through software-based attacks. |
| **Strengthen PIN policies** | Require a sufficiently strong PIN policy, including a minimum length of eight (8) or more alphanumeric characters. |

## Conclusion

**Disabling compromised devices should be treated as the primary containment action when a WHfB key is suspected to be stolen.** Session revocation remains a critical incident-response step, as it invalidates tokens that have already been issued. However, session revocation alone should not be relied upon to contain a compromised WHfB authentication key.

## References

Link to tool: [https://github.com/OffsecPierogi/HelloThief](https://github.com/OffsecPierogi/HelloThief)

This research builds on the foundational work of those below.

Dirk-jan Mollema’s original research on extracting and reusing WHfB authentication keys across devices - [https://dirkjanm.io/borrowing-windows-hello-keys/](https://dirkjanm.io/borrowing-windows-hello-keys/)

Helpful detections in KQL - [https://detections.ai/](https://detections.ai/)

WHfB authentication flow docs - [https://learn.microsoft.com/en-us/windows/security/identity-protection/hello-for-business/how-it-works-authentication](https://learn.microsoft.com/en-us/windows/security/identity-protection/hello-for-business/how-it-works-authentication)

*Mimikatz* NGC module demonstrated local WHfB key extraction, which ***HelloThief*** extends to work remotely over SMB - [https://github.com/gentilkiwi/mimikatz](https://github.com/gentilkiwi/mimikatz)

PRT docs - [https://learn.microsoft.com/en-us/entra/identity/devices/concept-primary-refresh-token](https://learn.microsoft.com/en-us/entra/identity/devices/concept-primary-refresh-token)

Independent research on extracting cached PRTs from the CloudAPCache CacheData file via PIN - [https://www.synacktiv.com/en/publications/whfb-and-entra-id-say-hello-to-your-new-cache-flow](https://www.synacktiv.com/en/publications/whfb-and-entra-id-say-hello-to-your-new-cache-flow)

Inspiration for this tool: [https://github.com/armadin-public/PRTremote](https://github.com/armadin-public/PRTremote)
