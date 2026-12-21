---
title: What is data security? Definition, principles and best practices
source: https://www.eset.com/blog/en/business-topics/identity-and-data-protection/what-is-data-security/
source_host: www.eset.com
clip_date: 2026-12-22T01:10:43+08:00
trace_id: ac212037-9adc-4afd-9782-c38d2b03662f
content_hash: 7fb72cb1ae086de2dd644d1f2c28dabb82e7f95fae8d77bf629ecd24a99d0c3b
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-815d-a33c-ee88f74227c6
ioc: null
---

A customer list sent to the wrong person, a record changed without permission or a file your team can’t recover when it needs it: each is a data security problem. At its core, protecting sensitive information means preventing unauthorized access and changes while keeping it available to the people who need it. In this article, we’ll explain what data security is and why it matters, and walk through five practical steps you can take to protect your data.

> **Key points of this article**:
> 
> -   Data security is the practice of protecting information from unauthorized access, alteration, loss and theft, throughout its whole lifecycle.
> -   It rests on three principles—confidentiality, integrity and availability—delivered through controls such as access management, encryption, masking and backup.
> -   Many data security incidents involve internal factors, such as misdirected files, excessive permissions, weak passwords and compromised employee accounts.

## What is data security?

Data security is the practice of protecting digital information from unauthorized access, alteration, loss, destruction and theft throughout its life cycle. It combines technical controls such as encryption and access management with organizational measures such as policies, data classification and training. These measures apply to data stored on devices, servers and cloud services, as well as data moving between systems.

### Why is data security important?

Businesses manage and use a diverse range of data, from customer records to intellectual property and financial information. Securing it reduces the risk of breaches, leaks and manipulation, which can lead to legal and compliance trouble, financial loss and reputational damage. Incidents leading to compromised or corrupted data might even cause operational outages.

It’s important to protect data in both the digital world and the physical one, which include the devices, facilities, storage media and infrastructure through which information can be accessed, altered, destroyed or stolen.

The financial drivers for data security are particularly important. According to [IBM’s Cost of a Data Breach Report 2026](https://www.ibm.com/reports/data-breach), the global average cost of a data breach stood at $4.99 million in 2026, a 12% year-on-year increase. The figure rises even higher in the US ($11.5 million) and in sectors such as healthcare ($6.64 million), financial ($6.29 million), industrial ($5.5 million) and technology ($5.5 million).

## What are the three core principles of data security?

The three core principles of data security are confidentiality, integrity and availability. Together, they are commonly known as the **CIA triad**. Confidentiality keeps data from being seen by anyone who shouldn’t see it, while Integrity keeps it from being changed or corrupted without authorization and Availability keeps it reachable when it is needed. Controls such as encryption, data masking, access management, erasure and backup each serve one or more of these three.

### Confidentiality

Keeping your data private means controlling who has access to it and ensuring that authorized users don’t share it beyond what is strictly necessary. Confidentiality can be compromised by both external attackers and malicious or negligent insiders. Technology solutions designed to mitigate these risks include encryption, data masking, data erasure, [security monitoring](https://www.eset.com/blog/en/business-topics/mdr-and-services/what-is-mdr/#how-mdr-works-in-practice), identity and access management (IAM), [data loss prevention](https://www.eset.com/blog/en/business-topics/identity-and-data-protection/data-loss-prevention-risk-mitigation/) (DLP) and data security posture management (DSPM).

### Integrity

Data integrity can be compromised accidentally, such as through employee error, or maliciously, such as when a threat actor alters records or [poisons AI training data](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/untrustworthy-ai-data-poisoning/). Integrity matters, because, if your data is no longer accurate and trustworthy, it becomes impossible to make effective business decisions. It can also cause operational disruption. Access management and [backups](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/data-recovery-backups/) can help here.

### Availability

There’s little point in securing data and ensuring its integrity if the right people and systems can’t access it when they need to. Availability means preventing downtime and disruption such as network and power outages, or cyberattacks like [ransomware](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/how-to-prevent-ransomware/) that may make data unreachable. [Data resilience](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/cyber-resilience-strategy-guide-2026/) is important here, helping authorized users maintain access to data during disruption where possible, or ensuring that systems are restored as quickly as possible following an incident. Backup and recovery are critical.

## What are the main data security risks?

Be prepared to manage and mitigate the following data security risks:

-   Human error and misdirected data, which could include sending an email to the wrong recipients, using a weak password or falling for a [phishing attack](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/understanding-phishing-definition-and-tactics/). This situation is a major cause of data compromise.
-   Insider misuse (compromised, malicious, negligent), which can be [difficult to spot](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/danger-within-5-steps-combat-insider-threats/#right-under-your-nose) and might range from employees ignoring security policies to workers misusing their access.
-   Phishing and [credential theft](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/credential-stuffing-what-it-is-how-protect-yourself/), which involve the use of social engineering via email, text, phone or social media to trick users into installing malware or handing over sensitive information, including passwords.
-   Ransomware and extortion, which involve external actors stealing and encrypting your corporate data, or merely stealing it. Either way, they will seek to extort your organization.
-   Cloud misconfiguration and excessive sharing, which occur when [cloud settings](https://www.eset.com/blog/en/business-topics/cloud-and-application-security/what-is-cloud-security/#what-are-the-main-cloud-security-risks) and permissions aren’t sufficiently restricted, meaning access is often open to anyone on the public internet.
-   Unmanaged devices and [shadow IT](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/shadow-ai-security-blind-spot/), which create security gaps when employees use tools that aren’t sanctioned by the IT department, creating security-related risks.
-   Company data pasted into [public AI tools](https://www.eset.com/blog/en/home-topics/privacy-and-identity-protection/what-never-share-ai-chatbot/#five-things-you-should-never-share), which might be stored on a third-party server that could then be compromised. Depending on the provider, account type, terms and settings, it could also be used for model training, creating additional confidentiality and privacy risks.
-   Lost or improperly decommissioned hardware, which is a physical data security risk that could include misplaced laptops and mobile devices, or equipment that is [subsequently resold](https://www.eset.com/blog/en/podcasts/discarded-not-destroyed-old-routers-reveal-corporate-secrets/) without being properly wiped first.
-   Physical, environmental and infrastructural disruption, which can result from fire, flooding, power outages, infrastructure failures and natural disasters. The risk increases if you rely on a single supplier for a critical service such as cloud hosting.

Data security vs data privacy vs data protection

These are three interrelated, but not interchangeable, issues. Here’s how they differ:

|     | Data security | Data privacy | Data protection |
| --- | --- | --- | --- |
| Question it answers | Is the data safe from unauthorized access, change or loss? | Should we hold this data, and who is allowed to use it for what? | How do we safeguard personal or sensitive data and handle it in accordance with applicable requirements? |
| Typical controls | Encryption, access management, DLP, monitoring, backup and recovery | Consent, purpose limitation, retention rules, subject rights | Policies, procedures and technologies that combine both |
| Owner | Security / IT | Legal, privacy, DPO | Shared |
| Relationship | You can have strong data security and still breach privacy law, for example, by securely storing personal data that you had no lawful basis to collect. Privacy can’t be effectively protected without security; security without privacy is insufficient. |     |     |

How to secure your data: five key steps

Effective data security starts with knowing what data you have, and how sensitive it is. From there, these five steps provide a practical framework:

1\. **Find the data**. You can’t protect what you haven’t located. Inventory where sensitive data lives, including file shares, mailboxes, cloud storage and unsanctioned apps. [Shadow IT](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/what-is-shadow-it/) and the fragmented nature of enterprise environments make the process more important than ever today.

2\. **Classify it**. Separate the data that would cause real harm if exposed from the data that wouldn’t, and label it consistently. Not all data needs the same level of protection, so doing this helps you use resources efficiently and apply appropriate policies based on the sensitivity of the data.

3\. **Control who can reach it**. Apply [least privilege](https://www.eset.com/blog/en/business-topics/identity-and-data-protection/zero-trust-model-explained/#core-principles-of-zero-trust), enforce multi-factor authentication (MFA) and review permissions on a schedule. Users should have the least amount of access for the shortest time necessary to perform their duties, and no more. This reduces security risk and shrinks the blast radius in case of a breach.

4\. **Encrypt it**. Protect it at rest and in transit, and manage the keys separately from the data. Effective [encryption](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/under-lock-key-safeguarding-business-data-encryption/) can prevent stolen data from being read when attackers don’t also obtain the relevant keys or access to systems that decrypt it. Separating key management from the protected data reduces that risk.

5\. **Monitor and back it up**. Log access to sensitive data, investigate unusual activity and keep isolated, tested backups you can restore from. Monitoring supports earlier detection and containment, while recoverable backups help restore data after ransomware, accidental deletion, corruption or system failure. Tested backups also support data resilience by enabling recovery after data loss, corruption or disruption.

## Data security tools: encryption, DLP, masking, DSPM

While the CIA triad defines the goals of data security, organizations achieve those same goals through controls such as encryption, data masking, secure deletion and backup and recovery measures.

| Tool | What it does | When you need it |
| --- | --- | --- |
| Encryption | Prevents data from being read or used by an unauthorized party | When you’re storing or transmitting sensitive data and need to protect its confidentiality |
| Access management / IAM | Controls who can access your data and what they can do with it | To mitigate the risk of unauthorized access and/or sharing of data by insiders or third parties |
| DLP | Prevents sensitive data from leaking or being deliberately sent outside the organization | When staff have access to AI, email, collaboration tools and other means of sharing data externally |
| Data masking | Replaces or obscures data, so that individuals can use it without seeing the underlying information | When staff need to work with data (e.g., testing or analytics), but don’t need to know the underlying values |
| Backup and recovery | Ensures that data can be restored following loss, destruction or corruption | To protect against ransomware, destructive attacks, accidental deletion and system failure |
| DSPM | Discovers and classifies data and identifies and prioritizes exposure risks | If your data resides in multiple locations, and visibility and control are challenging |
| Data erasure | Wipes data permanently, so it can’t be recovered | If you’re selling, recycling or disposing of hardware and want to make sure there’s no recoverable residual data on the device |

## Data security regulations and compliance

Data security isn’t just important for minimizing financial, reputational and operational risk. There are also regulatory mandates that may apply. Here are three examples from the EU:

### The NIS2 Directive

It requires covered entities (members of 18 designated critical sectors in particular) to put [appropriate and proportionate measures](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/nis2-eu-cybersecurity-explained/) into place to manage cybersecurity risks, including risks to data. These measures include incident response, risk assessments, supply chain security, network security, encryption, staff training, business continuity, access controls and secure communications. By doing so, organizations can better protect the systems that store and process their data.

### DORA (Digital Operational Resilience Act)

It mandates [financial entities](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/cybersecurity-financial-sector/#dora-a-best-practice) to take action across five pillars: ICT risk management, incident reporting, operational resilience testing, third-party risk management and information sharing. It also legally obliges financial entities to manage ICT supplier risk through due diligence, risk assessments and contractual requirements. Designated “critical” ICT suppliers are supervised directly by regulators via an Oversight Framework. These requirements are intended to strengthen digital operational resilience, including the confidentiality, integrity and availability of information and ICT systems.

National authorities can also impose administrative penalties on management body members and other individuals responsible for a breach, subject to national law. While DORA does not set a single EU-wide fine cap for financial entities, it does set a separate penalty for designated critical ICT third-party providers. For example, a provider that fails to comply with its Lead Overseer’s information request can face a daily payment of 1% of its average daily worldwide turnover in the preceding business year, for up to six months.

### GDPR (General Data Protection Regulation)

It protects the personal data and rights of individuals whose data organizations process, including employees and customers. There are no explicit baseline security measures stipulated, but organizations are [expected to take “appropriate technical and organizational measures”](https://commission.europa.eu/law/law-topic/data-protection/information-business-and-organisations/principles-gdpr_en) to protect data against unauthorized access, accidental loss, destruction or damage. To do so, you’ll need to understand where in-scope data resides, how it’s protected and who can access it.

As for penalties, the standard fine cap is €10 million or 2% of turnover in the EU, and £8.7 million or 2% in the UK. For certain other infringements, such as violations of the basic processing principles, the higher caps are €20 million or 4% in the EU, and £17.5 million or 4% in the UK. For undertakings, the percentage is based on total worldwide annual turnover in the preceding financial year, and the higher of the fixed amount and the percentage-based amount sets the cap.

## Conclusion

Effective data security starts with understanding what information the organization holds, where it resides and who can access it. From there, organizations can apply proportionate access controls, encryption, monitoring and recovery measures while regularly testing whether those controls work as intended. The objective is both to prevent unauthorized disclosure and to preserve the accuracy and availability of the data the business depends on.

## FAQ: About data security

**What are the three core principles of data security?**

Confidentiality, integrity and availability. Confidentiality prevents unauthorized access, integrity prevents unauthorized change and availability keeps data reachable when it is needed. Every data security control serves at least one of the three.

**What are 5 ways to secure data?**

Find and inventory your sensitive data; classify it by how much harm its exposure would cause; restrict access using least privilege and MFA; encrypt it at rest and in transit; and monitor access while keeping tested backups.

**What are some examples of data security?**

Examples include encrypting a laptop’s hard drive, masking customer records in a test environment, requiring MFA on a file-sharing account, blocking an attempt to email a customer list to a personal address and permanently erasing data from a decommissioned server.

**Is data security the same as cybersecurity?**

No, although they overlap. Cybersecurity protects digital systems, networks, devices and the data they contain. Data security focuses specifically on protecting information itself, including in places where cybersecurity controls may not reach, such as a printed report or a third party’s system.

**What is data security posture management (DSPM)?**

DSPM is a category of tooling that continuously discovers where sensitive data lives across an organization’s environments, identifies who can access it, and flags exposure and configuration risks. It can support two foundational activities in a data security program: finding sensitive data and classifying it.
