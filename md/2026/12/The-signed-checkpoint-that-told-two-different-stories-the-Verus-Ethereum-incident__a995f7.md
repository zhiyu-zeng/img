---
title: "The signed checkpoint that told two different stories: the Verus-Ethereum incident"
source: https://securelist.com/a-dfir-look-on-the-verus-ethereum-cross-chain-incident/122509/
source_host: securelist.com
clip_date: 2026-12-23T21:08:48+08:00
trace_id: 539c5306-a00b-46cc-a6c7-f5646f42e3c1
content_hash: eb46ea7ca8cedfba7aa6213f4887fbe8ad6fcbb715d3ae83f3709070753be93e
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43f75244-d011-81aa-a215-d04d90b62456
ioc:
  cves: []
  cwes: []
  hashes:
    - 51b1c8341da4092b7d1e0e4865f7b318de4e96245358b05b2bff2df50adaf0c9
    - 54e03a1682fd0bb065b669f6296f97028dcfd4ce
    - 5b5043febfd7f7c089e976d11d0f87a904881266bb96dd118b3d69b0e02aab52
    - 71518580f36feceffe0721f06ba4703218cd7f63
    - 8f21bd8f0fce72ac959caa93a9923d85f902dfc6eddac2785ac5bc49c3b28d8f
    - a1f1e65c1cea4dba4ae439cd4dcdba6cc2dbda0ed1228e61f29ae9c9324eb099
    - bda71b58cec0b1c20a8f87ccd52fa0679747855c
    - cfd0a20703cd11e0b9f665e1c3f1ef989c142d54
    - e26e270d33543520abf4948980edbe62adf85564e512f43cc6da0808ca4e09a6
  domains: []
  tools: []
  techniques: []
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f076191da1c7ad87.jpg)

## Introduction

On 23 July 2026, the Verus-Ethereum bridge lost millions of dollars in a cross-chain attack. Public sources state the losses amounted to approximately $7.32 million to $7.54 million. Without a single broken signature or stolen validator key, the attacker took advantage of the way two implementations understood the same signed message: while Verus saw one state root, Ethereum accepted another. This mismatch, insufficient to empty the bridge by itself, was compounded by a second weakness concerning the relationship between a transfer proof and the actual value that had been exported from Verus. The attacker was able to present proof material that fit the root Ethereum trusted, then requested payouts that were not supported by a legitimate source-chain transfer of equivalent value.

In this article, we will walk through the reconstruction of the attack, the code behavior behind it, and the investigation steps that matter for DFIR teams.

## How this was possible

A cross-chain bridge makes assets usable across blockchains that do not share the same transaction history. If a user exports an asset from Verus and expects an Ethereum-side release, Ethereum needs reliable evidence that the source transaction really happened and that the requested amount is authorized.

The Verus-Ethereum bridge uses notarizations to move trusted chain information between the systems. A notarization is a signed checkpoint containing information about chain state. Part of that information is a collection of proof roots, each linked to a system ID and a state root. A state root is a compact cryptographic commitment to data, used later to check whether a claimed transaction or export belongs to the accepted state.

The expected flow is straightforward. Verus notaries sign checkpoint data, which is then relayed to Ethereum along with the signatures. Ethereum verifies the notarization and stores a trusted root. When an import request arrives later, the bridge checks its proof against that root before releasing assets.

A signature is proof that a message was signed by the expected notaries, but it does not guarantee that two different programs will interpret every field in that message the same way. The attack revolved around this very mechanism: while the signature was valid, the meaning of the signed data was not consistent across the two systems.

## Attack timeline

Below is the attack timeline, as confirmed by [public sources](https://www.certik.com/blog/verus-incident-analysis). Interestingly, the attacker first performed a small legitimate VRSC export to influence the proof root and gain Ethereum’s trust, and then used that position to submit a fabricated import.

[![Reconstructed sequence of notarizations, Ethereum state updates, and the final import](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d9493810aa8a5838.png "a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN1")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/21183441/a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN1.png)

Reconstructed sequence of notarizations, Ethereum state updates, and the final import

### Stage 1: place the conflicting data in notarizations

The malicious entries appeared in serialized notarizations on Verus. From the viewpoint of the code path that inserted proof roots into a map, an earlier genuine Verus root could remain effective while later duplicate entries were present in the same signed object. This means that notary signatures could validate the legitimacy of a serialized message even if it was compromised, without the notaries recognizing that the same data would produce a different trusted state root when processed by Ethereum.

### Stage 2: create a small, genuine export path

At 01:48 UTC, the attacker started a 0.01 VRSC cross-chain request. That transaction was processed through the normal converter and export workflow. This step matters because the legitimate export introduced real bridge-related transaction structure and references that could be reused while constructing the malicious proof. A legitimate-looking export path was mixed into an otherwise fraudulent authorization request.

### Stage 3: carry signed data into Ethereum

Public notary evidence showed that malicious notarizations were relayed by two Ethereum transactions calling `setLatestData()` at 03:23:35 and 03:41:47 UTC. In the destination parser, the later Verus entries could overwrite the root chosen earlier in the loop. The resulting trusted root matched the root needed for the attacker’s later fabricated proof.

### Stage 4: submit the fabricated import

At 03:45:59 UTC, the attacker submitted the final Ethereum import. Selected proof root components came from the prior export path, while other components were constructed so that the resulting proof aligned with the root already accepted on Ethereum. Specifically, the threat actor introduced changes to fields in the `CrossChainExport` structure, including `hashtransfers`, `numInputs`, and `firstinput`. The contract then released assets from its reserves.

The bridge payout is reported to be between about $7.32 million and $7.54 million across public sources. The discrepancies between these figures stem from different reporting and valuation methods.

## The first failure: different state roots for the same notarization

The attacker placed additional Verus proof roots after legitimate entries in notarization data. The earlier entry pointed to the genuine state root. Later entries for the same system ID pointed to a malicious root chosen for the attack. Eleven legitimate notary daemons validated the notarization using the Verus-side interpretation and signed the serialized bytes.

Let’s look at how the two blockchains handle proof roots.

The public Verus code reads proof root entries into a vector, then inserts them into a `std::map` using the system ID as the key. When the same key is already present, a plain map `insert()` does not overwrite the earlier value, meaning that a later duplicate Verus entry does not replace the root that was inserted first but rather is inserted after it.

```
proofRoots.insert(std::make_pair(
    oneRoot.systemID, oneRoot
));
```

The public Ethereum Solidity notarization parser follows a different pattern. It loops over the proof roots and updates `stateRoot` whenever it encounters the Verus system ID. If the array contains more than one matching entry, a later match can replace the value selected earlier.

```
if (systemID == VERUS) {
    stateRoot = tempStateRoot;
}
```

This difference in data interpretation means that Verus can retain the first matching root value, while Solidity can end up with the last matching value.

[![The same signed bytes producing different trusted roots](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42677397b95b6f02.png "a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN2")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/21183820/a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN2.png)

The same signed bytes producing different trusted roots

One practical solution to this problem lies in critical identifiers having one accepted representation. If the protocol expects a single root for a system, repeated IDs should be rejected rather than silently resolved in different ways.

## The second failure: fabricated proof on the source side

A malicious state root explains how the attacker made fabricated proof data acceptable to Ethereum. But before releasing tokens, a bridge must verify that this exact transfer was actually authorized and backed by value on the source chain.

There are multiple transfer consistency checks in the public VerusProof contract code. One check compares the hash of submitted transfers in the destination system with the transfer hash recorded in the supplied export object. Other checks compare the expected source and destination system IDs. The goal of these checks is to confirm that the underlying source-side transaction really created the right obligation. These checks are shown below. Passing these checks establishes consistency between the supplied data and the expected system identifiers, but does not independently establish economic backing on the source chain.

```toml
hashedTransfers == hashReserveTransfers
systemSourceID == VERUS
destSystemID == VETH
```

The fabricated transfer was reported as having passed the relevant verification, although the payout was not supported by the real exported amount. Backward Labs published [a proof-of-concept](https://github.com/BackwardLabs/Q1-2026/blob/main/test/2026-07/veruscoin_ethereum_bridge/README.md) confirming a failure to verify the complete transfer lifecycle on the Verus side, including origin, transfer identity, count, and backing value. There is also reportedly no check of whether the included object is a genuine bridge export that authorizes the requested amount.

In essence, we can describe the attack as a two-layer failure model, shown below.

[![Two-layer failure model](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b98b1485506ba1ae.png "a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN3")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/21183946/a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN3-scaled.png)

Two-layer failure model

## The May incident

Notably, the Verus-Ethereum bridge had already experienced a major incident in May 2026. It was reported to involve a mismatch between the value associated with the source-side input and the much larger Ethereum-side payout, with a reported loss of roughly $11.58 million. The July incident was not identical: the public reconstruction adds a specific parser disagreement around duplicate proof roots.

After the May incident, Verus released v1.2.17 on 3 July 2026. Its release notes described a hardened transaction proof meant to make it easier for the Ethereum contract to distinguish a genuine validated Verus export from other Verus data that merely looked like an export. However practical, this fix did not guarantee that every possible input shape or accounting relationship was safe.

In other words, the scope of this fix was insufficient and only corrected one exploited path. The vulnerable mechanics remained: payouts could exceed the value independently proven to support them, and signed messages could have two different accepted proof roots.

## Reconstructing the incident as a DFIR case

When investigating a typical smart contract theft, the most straightforward approach would be to open the exploit transaction, track transfers, and identify where the proceeds went. As useful as that may be, it only describes the outcome, while the central forensic questions still stand: what exact bytes caused Ethereum to trust the wrong state root, and what checks allowed that root to authorize the payout?

A reliable reconstruction should start by collecting evidence from the Verus side and from the Ethereum side separately. Connecting them too early creates a risk of interpreting one chain entirely through what happened on the other. Below is a step-by-step reconstruction plan designed to collect comprehensive forensic information for incident response teams.

### Start with the Verus-side objects

Preserve the complete serialized notarizations, not just the fields shown by a blockchain explorer. The explorer may display data that has already been decoded and normalized by the underlying implementation. If that implementation ignores duplicate entries, those entries may not appear in the displayed representation, which is exactly what happened in this case. The Verus explorer displayed the legitimate roots while the additional malicious entries were present in the serialized notarization. Record every proof root entry in original order, including repeated system identifiers, together with block context, notarization references, signature evidence, and the relevant source transactions. Determine which root the Verus implementation would select from those same bytes, then inspect the small export request and batch export to identify which details were genuine.

### Reconstruct the Ethereum trust changes

Pull the raw `calldata` and receipts for both `setLatestData()` transactions. Inspect the bridge’s stored trusted root before and after each call, then compare the selected value against all root entries in the signed Verus message. This step connects the code-level disagreement to an actual change in the destination chain’s trusted state.

For the final exploit transaction, retain `calldata`, execution trace, storage changes, token transfer logs, and internal value movement. Tracing the call reveals the route from import validation to reserve movement.

### Check the money separately

Build a ledger of what the claimed source export could legitimately authorize. Include the asset identifier, amount, fees, conversions, destination recipient, and whether the same source export has already been used. Compare this independent result with the actual Ethereum payout, asset by asset.

### Keep off-chain evidence before it disappears

Blockchain history is persistent, but relayer and notary process logs are not. Collect Bridgekeeper logs, node and RPC records, deployment histories, release versions, infrastructure and blockchain/smart contract monitoring alerts, and relevant infrastructure audit logs as soon as possible. The exact deployed bytecode and compiler settings also matter when deciding whether source code truly reflects the implementation running at the incident block. These evidence-handling steps are investigative recommendations, not a claim that we obtained access to private logs or affected infrastructure in this case.

## Detection opportunities before funds leave the bridge

The strongest security signals in this case were the unusual changes in the objects the bridge was about to trust, introduced in the attacker’s setup. Those changes can flag suspicious activity long before the final reserve transfer and can be used in prevention and detection rules.

### 1\. Duplicate proof root IDs

A notarization should not contain two critical entries for the same system ID when the protocol expects a single root. This can be treated as a high-confidence failure. Reject or quarantine the message before it can update trusted state.

### 2\. Different decoder results

Decode the exact same serialized object using a Verus-compatible implementation, an Ethereum-compatible implementation, and ideally a small independent reference parser. Compare the system ID, selected root, block height, amount, asset identity, and any field used in authorization. If a mismatch is detected, immediately stop further processing. Do not share the same parsing logic between the primary verifier and the independent check, or both may repeat the same bug.

### 3\. Chain state mismatch

Before accepting a new root via a state update call, compare it with a root independently derived from the expected source-chain checkpoint. A root that matches the signed bytes but disagrees with canonical source state deserves immediate investigation.

### 4\. Value discrepancy

A monitoring service should calculate expected backing from source events, then compare it with the release requested on Ethereum. This includes token identity, decimal conversion, fees, and previous claims. A tiny export followed by a multi-million-dollar payout is an obvious alarm, but the more durable rule is to reject any unexplained difference rather than depend only on a large ratio. In essence, the monitoring rule should implement the following logic:

```
authorized_release = verified_source_value + allowed_adjustments
if requested_destination_release > authorized_release:
    reject_import_and_alert()
```

For real use cases, this implementation should be complemented with per-asset accounting, calculations with exact integer units, fee handling, replay protection, and an explicit definition of allowed adjustments.

An independent monitor can compare source state, parsing results, and destination value before assets are released. Below is a monitoring model that builds on all the aspects we described earlier.

[![Independent bridge monitoring and circuit breaker architecture](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9967175ce247bdc6.png "a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN4")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/21184207/a-dfir-look-on-the-verus-ethereum-cross-chain-incidentEN4.png)

Independent bridge monitoring and circuit breaker architecture

Note that when a release is unusually large or affects multiple reserve assets, a rate limit or circuit breaker can create time for additional validation. These controls cannot correct a faulty parser, but they can limit the damage of a single implementation error.

## Another approach to testing

Ordinary unit tests may show that each parser works on normal notarizations while still missing the problem that mattered in this incident. The interesting test is to give two implementations an input which is valid enough to parse but which contains discrepancies that expose different interpretations.

A differential test harness can generate and mutate serialized notarizations, feed the exact same bytes to every implementation, and compare the results. Useful cases include repeated system IDs, changed entry order, unusual vector lengths, alternative integer encodings, unknown optional fields, trailing bytes, and boundary values. The focus of such testing is whether two parsers both accept an object but disagree about the interpretation of a critical field.

```rust
input_bytes -> Verus-compatible decoder -> result_A
            -> Solidity-compatible decoder -> result_B
            -> independent reference model -> result_C
 
if result_A != result_B or result_B != result_C:
    fail_test()
```

The same testing idea applies to accounting. Generate genuine source exports across asset types and conversions. Confirm that the destination obligations are exactly the ones implied by those exports, and that replays, wrong currency IDs, altered recipient fields, or unexpected counts cannot create a new payout. Researchers have publicly proposed this as follow-on validation to ensure the legitimacy of transfers.

## Conclusion

The July 2026 Verus-Ethereum exploit serves as an example of how a valid signature check might not be enough to ensure transfer consistency. The same authenticated message could lead to two different roots, depending on which side reads it. Once Ethereum accepted the attacker’s preferred root, the import checks did not provide enough independent assurance that the claimed payout was backed by a legitimate source-chain export.

The practical takeaway is that a cross-chain bridge has to agree on the meaning of signed data, verify the origin of the claimed transfer, and check the value before releasing reserves. If one of those steps depends entirely on another implementation making the right assumption, the trust boundary must be considered incomplete. A valid signature only confirms who signed the message and does not indicate the message’s meaning. The bridge has to rely on separate mechanisms to validate its interpretation.

## Indicators of compromise

|     |     |
| --- | --- |
| **Indicator** | **Artifact** |
| 0xa1f1e65c1cea4dba4ae439cd4dcdba6cc2dbda0ed1228e61f29ae9c9324eb099 | Ethereum exploit transaction |
| 0xBda71b58cEc0b1C20A8f87cCD52FA0679747855c | Ethereum attacker address |
| 0xCFd0A20703cD11E0b9f665e1C3F1Ef989C142D54 | Ethereum profit address |
| 0x71518580f36FeCEFfE0721F06bA4703218cD7F63 | Bridge contract |
| 0x54e03a1682fd0bb065b669f6296f97028dcfd4ce | VerusProof contract |
| 0x8f21bd8f0fce72ac959caa93a9923d85f902dfc6eddac2785ac5bc49c3b28d8f | First Ethereum state update |
| 0x51b1c8341da4092b7d1e0e4865f7b318de4e96245358b05b2bff2df50adaf0c9 | Second Ethereum state update |
| 5b5043febfd7f7c089e976d11d0f87a904881266bb96dd118b3d69b0e02aab52 | Verus export request |
| e26e270d33543520abf4948980edbe62adf85564e512f43cc6da0808ca4e09a6 | Verus batch export |
