---
title: "Shadow-NAF: Semi-Free-Start SHA-256 Collisions via Signed-Bit Differentials and IPASIR-UP"
source: https://netacoding.com/posts/shadow-naf-sha256-sfs-collisions/
source_host: netacoding.com
clip_date: 2026-12-06T18:09:24+08:00
trace_id: 721112ae-8d59-4cdb-97f9-e7621aa8a66f
content_hash: 1eb52ce7c3dcd001ca62d54ec8ea7aad2ccb23729d2912a2dec467092e2f1dea
status: synced
tags: []
series: null
feed_source: Netacoding·协议/逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42e75244-d011-8133-b4a0-e7c7992a955b
ioc: null
---

This started with full-adder carry pipelines. I was tracing how bit-level carries propagate through the `Maj` gate in some unrelated Collatz-dynamics experiment, and something clicked: SHA-256 compression rounds aren’t a cipher — they’re a deterministic bit automaton, and the place where XOR diffusion and carry chains lock up against each other is exactly where differential attacks either live or die. That realization is what produced Shadow-NAF.

The short version: **24–26 step-reduced semi-free-start (SFS) SHA-256 collisions**, where I V \= I V ′ IV = IV', M ≠ M ′ M \\ne M', and H (I V,M) \= H (I V,M ′) H(IV, M) = H(IV, M'). Each run on AMD `gfx1201` hits **20–23 billion candidate pairs per second** and produces **~130,000 GPU-confirmed collisions per run**, with **4096/4096 of them independently re-verified by a CPU FIPS 180-4 implementation** that touches only the 16-word message block. The formal backbone is 17 Lean 4 theory modules with **0 sorry / 0 sorryAx** in `Audit.lean`.

This is *not* a break of full 64-round SHA-256. I want to be direct about that. SFS collisions exploit a free-choice IV and a step-reduced function. The cryptographic relevance is in what the algebra reveals about how differential paths die past round 27, which I will get to.

Code and trail files: [github.com/JM00NJ/Shadow-NAF](https://github.com/JM00NJ/Shadow-NAF)  
Preprint: [doi.org/10.5281/zenodo.24816535](https://doi.org/10.5281/zenodo.24816535)

* * *

## Why Vanilla SAT Struggles with ARX

SHA-256 mixes two incompatible algebraic structures in every round. The word operations — Σ 0,Σ 1,σ 0,σ 1 \\Sigma_0, \\Sigma_1, \\sigma_0, \\sigma_1 — are pure F 2 32 \\mathbb{F}\_2^{32} linear maps (rotation + XOR). But the state update uses modular addition   m o d     2 32 \\bmod\\; 2^{32}, which introduces carry chains that have no linear structure over F 2 \\mathbb{F}\_2.

When you encode a differential path naively as CNF, you get what I call **ghost solutions**: truth assignments where the XOR differences are locally consistent at every gate but the carry arithmetic never actually works out. The SAT solver happily finds these ghosts, restarts, finds more ghosts, and makes no real progress. The learned clauses are real, but they describe phantom message pairs that don’t exist.

The fix is to track not just XOR differences but *signed-bit* (NAF) differences — a 4-state encoding per bit position:

| Symbol | Meaning | Bit-pair (c 0,c 1) (c_0, c_1) |
| --- | --- | --- |
| `0` | Δ b \= 0 \\Delta_b = 0 | (0,0) (0, 0) |
| `1` | Δ b \= 0 \\Delta_b = 0 (both 1) | (1,1) (1, 1) |
| `u` | Δ b \= + 1 \\Delta_b = +1 | (0,1) (0, 1) |
| `n` | Δ b \= − 1 \\Delta_b = -1 | (1,0) (1, 0) |

The encoding lives in `host/sbit_core.hpp`:

```cpp
// Bit-pair encoding: 0=(0,0) '0', 1=(1,1) '1', 2=(0,1) 'u'(+1), 3=(1,0) 'n'(-1)
static constexpr uint8_t VAL0[4] = {0, 1, 0, 1};
static constexpr uint8_t VAL1[4] = {0, 1, 1, 0};
static constexpr uint8_t ENC[2][2] = {{0, 2}, {3, 1}};
```

Attached to each signed word is a **shadow value channel**— a parallel track carrying a 32-bit modular difference Δ mod \\Delta\_{\\text{mod}} that is propagated alongside the XOR encoding. The 1-reachability test for whether a given XOR difference pattern S S can arise from a real modular difference comes from a theorem I ended up proving formally:

```lean
-- From lean/ShadowNAF/XorDiffLaw.lean
def xorDiffValid (S t : BitVec 32) : Prop :=
  ((t ^^^ S) &&& 1#32) = 0#32 ∧
  ((((t ^^^ S) >>> 1) ^^^ (t ^^^ S)) &&& (~~~S) &&& 0x7FFFFFFF#32) = 0#32

theorem xor_diff_image_iff (S t : BitVec 32) :
    (∃ w : BitVec 32, (w ^^^ S) - w = t) ↔ xorDiffValid S t := by
  constructor
  · rintro ⟨w, hw⟩; exact ((xor_diff_preimage_iff S t w).mp hw).1
  · intro h
    refine ⟨(t ^^^ S) >>> 1, ?_⟩
    exact (xor_diff_preimage_iff S t ((t ^^^ S) >>> 1)).mpr ⟨h, rfl⟩
```

The corresponding C++ fast-path in the propagator is a direct translation:

```cpp
static inline bool xor_diff_valid(uint32_t S, uint32_t t) {
    uint32_t C = t ^ S;
    return ((C & 1u) == 0u) && ((((C >> 1) ^ C) & (~S) & 0x7FFFFFFFu) == 0u);
}
```

This check runs at every propagation step and prunes the ghost population before the SAT solver ever sees those constraints.

* * *

## Layer 1 and Formal Verification in Lean 4

I did not start with Lean proofs. The first several weeks were empirical scanning: enumerate all 3 8 \= 6561 3^8 = 6561 three-round `Ch` configurations, all 2 6 \= 64 2^6 = 64 real bit-pair inputs to full adders, check which differential sign patterns are realizable. The numbers came out clean — 484/484 `Ch-EqChain` patterns, 10 irreducible CPL rules for `Maj` and 10 for `Ch` — but I didn’t trust them until they were machine-verified.

The Lean 4 library (`lean/ShadowNAF/`) now has 17 modules covering:

**`XorDiffLaw`**— The 1-bit XOR-difference image law above, plus the canonical preimage construction w \= (t ⊕ S) ≫ 1 w = (t \\oplus S) \\gg 1.

**`CrossGate`**— The 3-round `Ch` completeness theorem: all 3 8 \= 6561 3^8 = 6561 sign configurations (including all 484 realizable `Ch-EqChain` patterns) match the closed-form rule:

```lean
-- lean/ShadowNAF/CrossGate.lean
theorem ch_3round_closed_form_exact :
    allSigns.all (fun d0 => allSigns.all (fun d1 => allSigns.all (fun d2 =>
      allSigns.all (fun d3 => allSigns.all (fun d4 =>
        allSigns.all (fun c0 => allSigns.all (fun c1 => allSigns.all (fun c2 =>
          ch3RealB d0 d1 d2 d3 d4 c0 c1 c2 == ch3ClosedFormB d0 d1 d2 d3 d4 c0 c1 c2
        )))))))) = true := by decide +kernel
```

**`A4Inverse`**— Theorems 32 (A4 binary differential symmetry) and A4.5 (the MSB backward mirror lock at S \= 2 31 S = 2^{31}, which collapses the image to exactly 8 values with entropy H \= 3.00 H = 3.00 bits):

```lean
/-! ### 5. §32 A4.5 — MSB Backward Mirror (`S = 2^31` ⇒ Exact 8-Value Collapse, `H = 3.00`) -/
```

**`SemiBijective`**— This is the one I’m most attached to. The σ 0 − 1 \\sigma_0^{-1} semi-bijection theorem: the message schedule around the prefix boundary at t ∗ \= k L + 15 t^\* = k_L + 15 loses exactly one degree of freedom per sparse S S -family, with the +2 round sharpness bound:

```lean
-- lean/ShadowNAF/SemiBijective.lean
theorem prefix_boundary_semibijection (wt wt' p1 p1' w15 w15' : BitVec 32) :
    (∃ w16 : BitVec 32,
      p1 + sigma0 w15 + w16 = wt ∧ p1' + sigma0 w15' + w16 = wt') ↔
    wt' - wt = (p1' - p1) + ...
```

**`ParityInjector`**— Synthesis #1, the theorem that makes the GPU stage possible:

```lean
theorem parity_decoupled_7round_tail
    (w0 w1 w2 w3 w4 w5 w6 d_star gamma : BitVec 32) ... :
    -- For every γ : BitVec 32, all 7 tail message differences
    -- [0, 0, 0, d*, 0, 0, 2³¹] are preserved with probability 1.000
```

**`CDCLT`**— The GF(2)-Farkas soundness proof: if x x satisfies every active equation in a certificate, it satisfies their XOR combination. This is the mathematical justification for the propagator’s conflict learning.

All 17 modules build cleanly (`lake build`: 39 jobs, 0 errors) and `Audit.lean` reports 0 sorry, 0 sorryAx — only `propext`, `Classical.choice`, `Quot.sound`, and native `bv_decide` certificates.

* * *

## Layer 2: Teaching CaDiCaL Signed-Bit Algebra via IPASIR-UP

The signed-bit encoding gives us the right representation. Making the SAT solver understand it is the harder part.

`ShadowNAFPropagator` (in `host/shadow_naf_prop.hpp`) implements CaDiCaL 3.1.0’s IPASIR-UP external propagator interface. The core data structure is an incremental level-sorted MSB F 2 \\mathbb{F}\_2 -Farkas basis:

```cpp
// CPL 10+10 passive gate tracking stacks (O(Delta) backtracking)
std::vector<std::pair<uint32_t, uint32_t>> passive_trail; // (gid, level)
std::vector<uint8_t>                       cpl_fired_cnt;
std::vector<std::pair<uint32_t, uint32_t>> cpl_cnt_trail; // (gid, level)

// CPL temporary buffers (zero inner-loop allocation)
std::vector<uint64_t> cpl_rem_buf;
std::array<std::vector<uint32_t>, 4> cpl_certs;
```

Every time a SAT literal is assigned, the propagator checks whether that assignment completes a XOR-pivot chain that implies a new linear constraint. If so, it feeds the implied constraint back as a reason clause. On backtrack, the basis unwinds in O (Δ) O(\\Delta) where Δ \\Delta is the number of decisions undone — no re-elimination.

**The CPL leaf-thrashing problem.** Early versions allowed the CPL (Carry-Parity Lock) rules to cascade without a size guard. With the full Synthesis #3 affine tables open — 10 `Maj` rules and 10 `Ch` rules — a single passive gate could combine up to 4 Farkas certificates before triggering a conflict clause. In practice, those combined certificates were growing past 280 literals. At that size the clause is so wide it almost never propagates; instead it clogs the reason database and slows the solver down by 3–4× compared to pure XOR-Farkas mode.

The fix is blunt but effective:

```cpp
if (cpl_lits_buf.size() > 32u) continue; // Cut leaf thrashing (280+ lit)
```

And the production mode is `shadow_scope=2`: pure XOR-Farkas only, no CPL. The CPL cascade (`shadow_scope=3`) helps on 16–18 round problems where the trail density is high enough that short certificates dominate, but for 24+ rounds the XOR-Farkas basis alone closes the bridge fast enough that CPL adds noise, not signal.

**Solving times.** With `anchor=4`, the last 7 rounds are removed from the SAT instance entirely — their structure is handled analytically by the A4.5 tail theorem. The CaDiCaL portfolio (24 threads) closes the remaining bridge in:

| Config | SAT Bridge Time | Winner Thread |
| --- | --- | --- |
| `24 (9, 0)` | 252 ms | T22 (`sat+phase0`) |
| `25 (10, 0)` | 653 ms | T17 (`default`) |
| `26 (11, 0)` | 553 ms | T04 (`sat`) |

* * *

## Layer 3: One SAT Bridge into 2252^{25} Collisions on gfx1201

A solved SAT bridge gives one message pair (W,W ′) (\\mathbf{W}, \\mathbf{W}') satisfying the differential path up to round t split t\_\\text{split}, with Δ B \[t split\] \= 2 31 \\Delta B\[t\_\\text{split}\] = 2^{31} verified exactly:

```
[Bridge Verified] t=11..18 (8 rounds) -> dB[19]=2^31 exact,
handing off last 7 rounds to gfx1201 A4.5 tail!
```

Synthesis #1 (Theorem S1, `lean/ShadowNAF/ParityInjector.lean`) says: given that bridge, applying any γ ∈ Z 2 32 \\gamma \\in \\mathbb{Z}\_{2^{32}} to the prefix word W j ∗ W\_{j^\*} — where j ∗ \= 1 j^\* = 1 for 24-round configurations, j ∗ \= 2 j^\* = 2 for 25-round, j ∗ \= 3 j^\* = 3 for 26-round — while compensating W j ∗ − 1 W\_{j^\*-1} by − (σ 0 (W j ∗ + γ) − σ 0 (W j ∗)) \-(\\sigma_0(W\_{j^\*} + \\gamma) - \\sigma_0(W\_{j^\*})) keeps W j ∗ + 15 W\_{j^\*+15} bit-exact and shifts W j ∗ + 16 W\_{j^\*+16} by exactly + γ +\\gamma. The parity-decoupled structure means even and odd tail offsets decouple: **all 7 tail message differences \[0,0,0,d ∗,0,0,2 31\] \[0, 0, 0, d^\*, 0, 0, 2^{31}\] are preserved with probability 1.000** (β msg \= 0 \\beta\_{\\text{msg}} = 0, D i,j \= 0 D\_{i,j} = 0, η \= 1.000 \\eta = 1.000). The compression state tail is a different matter — it passes with p state \= 2 − 7 p\_{\\text{state}} = 2^{-7} due to 7 independent parity conditions on the state path, which is precisely why ~131k out of 16.78M GPU-tested γ \\gamma values survive as full collisions, and why scaling over all 2 32 2^{32} values of γ \\gamma yields roughly 2 25 2^{25} confirmed collisions.

The GPU kernel (`kernels/a45_weyl_v21.cl`) sweeps γ \\gamma across all 2 32 2^{32} values using a Weyl sequence, with LDS compression inside each Wave32 work-group:

```opencl
// kernels/a45_weyl_v21.cl — MOD A: Synthesis #1 Parity-Decoupled Weyl-gamma Injector
__kernel void a45_weyl_injector(
    __global const uint* base_Ssplit,  // 8 uint: (a^c)[31]==0 pinned by SAT
    const uint w0_base,
    const uint w1_fix,
    ...
) {
    // 10 KB LDS compression buffer (Wave32 ~50% survival -> full capacity)
    __local uint l_count;
    __local uint l_st[256 * 8];
    __local uint l_gam[256];

    uint idx   = base_offset + it * gsize + gid;
    uint gamma = idx * 0x9E3779B9u;   // Weyl sequence: near-uniform over Z/2^32
```

The LDS buffer absorbs ~50% of candidates (those where the 1-bit Σ 1 \\Sigma_1 parity filter passes), then checks the full 7-round tail in-warp. At `gfx1201` Wave32:

| Trail | GPU Time | Tried | 1-bit Survived | Full Hits | Rate |
| --- | --- | --- | --- | --- | --- |
| `24 (9, 0)` | 0.76 ms | 16.78M | 8,388,610 (50.0%) | 130,563 | **21.98 B pairs/s** |
| `25 (10, 0)` | 0.81 ms | 16.78M | 8,388,610 (50.0%) | 130,802 | **20.62 B pairs/s** |
| `26 (11, 0)` | 0.78 ms | 16.78M | 8,388,605 (50.0%) | 131,197 | **21.47 B pairs/s** |

The GPU log buffer holds up to 4096 collision witnesses. All 4096 are re-verified independently on the CPU using a clean FIPS 180-4 implementation that touches only the 16-word message block:

```cpp
// host/sfs_hybrid.cpp
// Independent full FIPS 180-4 verification (using only base_W[0..15] and base_Wp[0..15]!)
uint32_t W_chk[40], Wp_chk[40];
for (int t = 0; t < 16; ++t) { W_chk[t] = base_W[t]; Wp_chk[t] = base_Wp[t]; }
for (int t = 16; t < R; ++t) {
    W_chk[t]  = sbit::sigma1(W_chk[t-2]) + W_chk[t-7] + sbit::sigma0(W_chk[t-15]) + W_chk[t-16];
    Wp_chk[t] = sbit::sigma1(Wp_chk[t-2]) + Wp_chk[t-7] + sbit::sigma0(Wp_chk[t-15]) + Wp_chk[t-16];
}
```

**Result: 4096/4096 Weyl-gamma hits pass** in every run. No false positives from the GPU filter.

* * *

## Verified 24–26 Round Benchmarks and Witnesses

Here is a concrete 26-round SFS collision witness from a live run:

```
=== [CPU INDEPENDENT FIPS 180-4 VERIFICATION: 26-ROUND WEYL-GAMMA SFS COLLISION | DM_HW=0/256] ===
  gamma    : 649D8AD0 (j*=3)
  IV == IV': 03C06ED5 D88D9556 971E96AD CC51041D 420FD25B 3214C6C5 19CA3507 7C3FC4C3
  H(IV,M)  : 65DE008C 64E1EC26 B8AEFFC4 FAEE5EF8 5E0105B1 D91E6949 DB51FF35 8B74697F
  H(IV,M') : 65DE008C 64E1EC26 B8AEFFC4 FAEE5EF8 5E0105B1 D91E6949 DB51FF35 8B74697F
  dM[0..15]:
    00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
    00000000 00000000 00000000 80000000 86141C40 00203000 00000000 02100040
```

I V \= I V ′ IV = IV', M ≠ M ′ M \\ne M' (non-zero at words 11, 12, 13, and 15), H (I V,M) \= H (I V,M ′) H(IV, M) = H(IV, M') over 26 rounds. To reproduce from the included trail file:

```bash
bash scripts/setup_cadical.sh
make
./sfs_hybrid trails/sfs26_11_0.trail 0 2026 1
```

This completes in under 2 seconds on any machine with an OpenCL-capable GPU.

End-to-end pipeline from scratch (no pre-computed trail):

```bash
./sfs_trail 26 11 0 2026 4 0 85 /tmp/my_26.trail 2  # ~35 s on 24 cores
./sfs_hybrid /tmp/my_26.trail 0 2026 1               # ~1 s
```

The 24-round case is faster — `sfs_trail` finds the signed trail in ~17 seconds and the full pipeline runs in well under a minute.

* * *

## Where It Hits the Wall: 27–28 Rounds

I want to be honest about where the approach stops working, because it’s instructive.

**27 rounds, configuration (12, 0).** The message schedule at W 14 W\_{14} creates a structural collision: the word index required by the σ 1 (W t − 2) \\sigma_1(W\_{t-2}) recurrence overlaps with a message word that is simultaneously constrained by both the prefix anchor and the A4.5 target injection. The signed-bit propagator flags this as a forced conflict, not an algebraic UNSAT — the conflict is structural and configuration-dependent, not a theorem.

**28 rounds, configuration (11, 0).** This one is cleaner and more fundamental. The SAT bridge isn’t even reached. `sfs_trail` runs the Layer 1 signed-bit propagator and returns UNSAT in **0.28 milliseconds** after 317 propagation steps:

```
[ShadowNAF Pre-Propagation] UNSAT! (0.28 ms) | Steps:317 | A4Inv:30 | GF2:0 | Mod:39
```

The obstruction is a 6-step message-schedule zero chain that forces Δ W 24 \= 0 \\Delta W\_{24} = 0. This directly conflicts with the fixed A4.5 injection target `DW_STAR = 0x02100040`: the propagator needs Δ W 24 \= 0x02100040 \\Delta W\_{24} = \\texttt{0x02100040}, the message schedule forces Δ W 24 \= 0 \\Delta W\_{24} = 0, an irreconcilable contradiction. Layer 1 closes as algebraic UNSAT in 0.28 ms, before the SAT solver is ever invoked.

The plan for getting past this: instead of encoding `DW_STAR` as a single 32-bit constant, parametrize the injection target as a 4-bit selector over all 16 valid A4.5 Δ Σ 1 \\Delta\\Sigma_1 targets. The goal is not to escape the zero chain — it is to unlock configurations like `27 (11, 0)`, `27 (10, 1)`, `27 (10, 0)`, and `28 (10, 1)` that use 9–10 bridge rounds and have different message schedule geometry. It is straightforward in principle and I have not yet done it.

* * *

## A Note on What This Is and Is Not

Step-reduced SFS attacks have been studied since at least Mendel et al. (2011). What is different here is not the target — it’s the machinery.

The signed-bit + shadow channel formulation gives the SAT solver a genuinely algebraic representation of the XOR–add boundary, not a heuristic CNF encoding with auxiliary carry variables. The IPASIR-UP propagator means learned clauses are grounded in the F 2 \\mathbb{F}\_2 -Farkas certificate algebra, so they remain valid across restarts. The GPU stage does not guess — it exhausts a provably structured search space with probability-1 tail message-difference preservation.

The 17 Lean 4 modules are not window dressing. The MSB Backward Mirror lock (A 4.5 A4.5), the XorDiffLaw preimage characterization, the Synthesis #1 parity-decoupled tail theorem — these are what make the GPU stage work at η \= 1.000 \\eta = 1.000 instead of some empirical approximation.

Full 64-round SHA-256 is not threatened. The carry-chain density at round 32+ is high enough that even the best signed-bit encoding runs into exponential backtracking. What this work does establish is that for step-reduced variants up to 26 rounds, the algebraic structure is tight enough to close the differential path in well under a minute end-to-end on consumer hardware.

The 28-round wall is real and the 4-bit parametric fix is the obvious next step.
