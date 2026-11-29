---
title: LLM-Assisted Formal Translation Verification for Compilers
source: https://nebusec.ai/research/tierref-maglev-verification/
source_host: nebusec.ai
clip_date: 2026-11-30T00:29:02+08:00
trace_id: cfce00d5-d22b-4b42-a3a2-46f3777fd669
content_hash: c3697641437e9a374a8c35e74c34a974dc87bd9405854cc958f03c5afc644bf1
status: synced
tags: []
series: null
feed_source: NebuSec
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42775244-d011-81f3-b6e8-f6a7f15f8ed9
ioc:
  cves:
    - CVE-2026-113193
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Abstract

Modern JavaScript engines execute functions across multiple tiers, beginning with interpretation and progressing through increasingly optimized compilation. Each transition introduces opportunities for semantic divergence, particularly when an optimizing compiler relies of speculative assumptions or reconstructs interpreter state during deoptimization.

We present our approach, a cross-tier translation verification tool for V8’s Ignition interpreter and Maglev optimizing compiler. For each compilation, it extracts ignition bytecode and the corresponding Maglev graph from the debug output of an unmodified V8 engine. Both representations are translated into a common verification intermediate representation (VIR), allowing an SMT solver to determine whether the optimized execution, including fallback to the interpreter at deoptimization exists, can differ from the original bytecode.

It makes assumptions explicit and classifies them according to the mechanisms that protect them. We evaluate the approach against a known Maglev vulnerability, the one we found when constructing one of the four Chrome fullchain exploits this year using a V8 revision that predates the fix. Our method identifies the underlying semantic inconsistency from the compiler’s output without requiring a memory-corruption trigger or DCHECK failure.

The current prototype verification tool supports a defined subset of Ignition bytecode and Maglev IR. We describe its verification model, implementation, case study and limitations.

## Introduction

Javascript engines rely on multiple execution tiers to balance startup performance with runtime optimization. In V8, JavaScript functions begin execution in the Ignition interpreter and may subsequently be compiled by Sparkplug, Maglev and Turbofan.

As execution progresses through these tiers, optimizing compilers use runtime feedback to specialize code based on observed behavior. These optimizations may depend on assumptions about object shapes, integer representations, captured variables and other properties of the execution environment.

When an assumption no longer holds, the optimized code must deoptimize, reconstruct the appropriate interpreter state and resume execution at the correct bytecode offset.

This creates a fundamental correctness requirement: Optimized execution must preserve the observable behavior of the original program, including when execution transitions back to the interpreter.

Verifying that requirement is challenging because the two execution tiers operate on different representations. Ignition uses register-based bytecode with an accumulator, while Maglev constructs a static single-assignment (SSA) graph containing specialized operations, runtime checks and deoptimization metadata.

The correctness of a compilation depends on more than the validity of individual optimizations. It also depends on whether the assumption supporting those optimizations remain valid, and whether deoptimization reconstructs the correct program state.

Some assumptions are protected by runtime checks. Others rely on registered dependencies that invalidate optimized code when relevant heap properties change. And others depend on compiler invariants or language semantics.

A complier may produce incorrect code when an assumption is treated as guaranteed, even though its required protection is absent.

Our Approach: To investigate this problem, we developed CheckRail, a translation verification tool deigned to check the semantic relationship between Ignition bytecode and Maglev’s optimized representation.

Rather than proving the correctness of the entire compiler, it examines individual complications. It translates both representations into a common verification IR and uses symbolic execution and SMT-solving to search for inputs or environmental conditions under which their observable behavior differs.

This is critical: Our tool models deoptimization as part of execution, rather than treating it as trusted metadata. This allows the verification process to examine optimized execution paths as well as the correctness of transitions back to Ignite.

In the following sections, we describe the V8 execution model, Our tool’s verification architecture, the symbolic semantics used to compare programs, and a case study involving a previously identified Maglev bug.

## Background

**Ignition** is a register machine with an accumulator. A function’s bytecode reads and writes numbered registers, the accumulator, and the current *context*.

**Contexts** are heap objects that hold captured variables in numbered slots and link to the enclosing scope’s context. A variable in its temporal dead zone holds a sentinel value, which is not a JavaScript value. Some slots are marked immutable;, they are initialized once.

**Maglev** builds an SSA graph over a control flow graph directly from the bytecode, using the feedback the interpreter collected. A typical graph has a few kinds of nodes that matter here:

-   *checks* (`CheckSmi`, `CheckMaps`, `CheckValue`) with an **eager deopt** frame: the interpreter registers to restore and the bytecode offset to resume at;
-   *calls* with a **lazy deopt** frame, used when the code is invalidated while the callee runs;
-   loads and stores that bypass generic semantics (a raw field load after a map check; a context-slot load treated as constant).

**Code dependencies.** When Maglev relies on a heap fact that can change (the representation of a field, the state of a context cell), it registers a dependency. Changing the fact marks the code for deoptimization.

## Overview

Our tool checks one compilation at a time. Given a script, it runs the unmodified engine with its existing tracing flags and, for every function that Maglev compiles, obtains two programs: the function’s Ignition bytecode and the Maglev graph built from it. It translates both into a common verification IR, which we call VIR, and asks an SMT solver whether some entry state and some environment make the two observably differ. This section walks through a small example, explains why the comparison goes through a new IR instead of one of the engine’s own representations, and states what is checked.

Your browser does not support the video tag.

### A Small Example

```javascript
function make(a) {
  function bump(v) { let old = a; a = v; return a; }
  return bump;
}
```

`bump` reads the captured variable `a`, overwrites it and returns it. The variable lives in slot 2 of the closure’s context. After `bump` has been called a few times with small integers, the engine holds two programs for it. The bytecode follows the source:

```text
@0  LdaCurrentContextSlot [2]    ; acc := <context>[2]
@2  Star0                        ; r0  := acc
@3  Ldar a0                      ; acc := a0
@5  StaCurrentContextSlot [2]    ; <context>[2] := acc
@7  LdaCurrentContextSlot [2]    ; acc := <context>[2]
@9  Return
```

The Maglev graph for the same function (abridged; `n4` and `n8` are constants) is shorter:

```text
n4  = HeapConstant <FunctionContext>
n8  = HeapConstant <ContextCell[smi]>
n2  = InitialValue[a0]
n10 : CheckSmi(n2)                 ; eager deopt @5 {<this>:n1, a0:n2, <context>:n4, <accumulator>:n2}
n11 : StoreSmiContextCell(n8, n2)
n14 : Return(n2)
```

It differs from the bytecode in four ways.

1.  The context is no longer a run-time value. It is the constant `n4`: the code was compiled for one particular closure.
2.  There’s a check. If the argument is not a small integer, `CheckSmi` deoptimizes, and its frame says where the interpreter continues: at bytecode offset 5, with these values in these registers.
3.  The store is specialized. `StoreSmiContextCell` writes directly into the cell that holds the variable, without the bookkeeping a general store needs. That is only valid for a small integer.
4.  Both loads are gone. The first was dead. The second was replaced by the value that was just stored, `n2`.

Each step is correct. Each step is also a place where a compiler bug would not show up as a crash in the compiler, but as optimized code that behaves differently from the bytecode on some input. Our tool was designed to identify the semantic nuance between these different tiers.

Your browser does not support the video tag.

## Implementation

### Verification IR: Common IR for Ignition and Maglev

The two listings can’t be compared as they stand, and the reasons are what shaped VIR.

**The two programs are different kinds of objects.** The bytecode is a register machine with an implicit accumulator and a context register that instructions read and write. The graph is in SSA form, with typed nodes and no registers at all. A validator has to give a meaning to both. If each language had its own symbolic semantics, the trusted part would double, and nothing would connect the two semantics except our belief that they agree. We translate both into one small language with one semantics. That semantics is implemented twice, as a concrete interpreter and as an SMT encoding, and the two implementations are checked against each other.

**The two programs work at different levels.** Bytecode operations are generic: a context load works for any context, and a property load is the full JavaScript lookup. Maglev operations are specific: a store that is valid only for a small integer, or a load from a fixed offset after a shape check. Neither language can express the other. The bytecode has no untagged integers and no raw loads, and the graph has no generic operation for the cases it speculated away. VIR contains both levels. The connection between them is itself a statement, for example “objects of this shape keep property `f` at offset 12”. That statement is exactly what the optimization relies on, so it has to be visible to the checker and to the reader.

**What the optimized code assumes is not written in the graph.** The graph says that `n4` is a constant. It doesn’t say that the function’s context *is* that object whenever the code runs, or what guarantees it. VIR attaches such facts to the optimized program as explicit assumptions, each with the reason it is believed to hold: a runtime check, a registered dependency, a compiler invariant, a rule of the language, or the bytecode of the function that created the closure. The solver may use an assumption, the report lists it, and the engine can be used to test it. This is where the bugs we are after live: a belief that nothing protects.

**Unchecked operations have preconditions.** `StoreSmiContextCell` is safe only because `CheckSmi` comes before it. Suppose the check was missing. As far as JavaScript can observe, `bump` would still return the same value and leave the same variable behind on every input. The damage is to the engine’s own invariants, which is how bugs become memory corruption. An IR that models only results can’t see this. In VIR, the store carries its precondition, and reaching it with the precondition “false” is an outcome of its own.

**Deoptimization joins the two programs.** The frame on `CheckSmi` refers to the bytecode by offset and to interpreter registers by name. Neither representation has a way to say “enter the bytecode at offset 5 with these register values.” VIR gives the reference a *resume point* for each such offset: a block whose parameters are the registers of the frame. A deopt exit is then an ordinary transfer of control with arguments, and the two programs can be linked into one execution. The deopt frame stops being metadata that we trust and becomes part of what is checked.

**Reusing a value is not the same as reading it again.** Maglev returns `n2` where the bytecode loads the slot a second time. Whether that is right depends on whether anything could have changed the slot in between. VIR is in SSA form with an explicit heap: a value never changes once computed, and every read of the heap is an operation on the current heap. “The value loaded earlier” and “the value that is there now” are therefore different terms, and the solver decides whether they are equal. The bug in our case study is a case where they are not.

**Coverage has to be explicit.** JavaScript is large and VIR is small: 30 operations over three kinds of value (tagged JavaScript values, untagged 32-bit integers and bits). A construct outside the subset makes the translation refuse the whole compilation and name the instruction. An execution that leaves the modeled domain at run time, for example arithmetic that would need a floating-point number, ends in a distinct outcome that is reported and never counted as agreement.

There is also an engineering reason. The engine’s representations can change every week or month and differ from tier to tier. With VIR in the middle, everything that depends on the engine’s formats is confined to two translators. The semantics, the checker and the test infrastructure depend only on VIR, and supporting another tier means writing another translator, not another checker.

We considered three alternatives:

*1.* **Raise the Maglev graph to bytecode.** The bytecode can’t express untagged arithmetic, raw loads or deopt exits, so the graph would have to be weakened before it could be compared.

*2.* **Lower both programs to machine code.** This would bring the entire object layout and the garbage collector into the model, and the observations we care about are at the level of JavaScript values. The interpreter is also not a per-function piece of machine code.

*3.* **Encode each language directly in SMT.** This is the two-semantics problem above. It also leaves no shared place for assumptions, and no executable form in which to replay a counterexample.

### The Example in VIR

The reference, translated from the bytecode (abridged):

```text
b1 (entry)
  v3 = entry a0
  v4 = entry <context>
  v5 = load_context v4[2]
  jump b2
b2
  store_context v4[2] := v3
  v6 = load_context v4[2]
  return v6

b3(<this>=v7, a0=v8, <context>=v9, <accumulator>=v10)    ; resume point for offset 5
  store_context v9[2] := v10
  v11 = load_context v9[2]
  return v11
```

The optimized program, translated from the graph (names shortened):

```text
assumptions
  <context> = obj n4      ; compiler invariant: specialized to this closure
  <closure> = obj n3      ; compiler invariant

b0 (entry)
  v4 = const obj n4
  v2 = entry a0
  jump b1
b1
  t1 = v2 is Smi
  guard t1 else deopt @5 [<this>=v1, a0=v2, <context>=v4, <accumulator>=v2]    ; CheckSmi
  assume (v2 is Smi)                                                           ; precondition of the store
  store_context v4[2] := v2                                                    ; StoreSmiContextCell
  return v2
```

Every point above appears here. Registers and the accumulator have become SSA values. The constant context is an assumption about the entry state. `CheckSmi` is a guard whose exit names offset 5 and a frame, and block `b3` of the reference is where that exit lands, with the frame’s four registers as its parameters. The specialized store is an ordinary store preceded by its precondition. The reference reads the slot again (`v6`), the optimized program returns the value it stored (`v2`), and whether those are equal is the solver’s question.

### Compare the semantic

With both programs in VIR, comparing them is a question about executions, instead of program text. Our tool runs the two symbolically from one shared entry state, so every argument, captured variable and heap cell is an unknown that both sides read, and every call is answered by the same unknown environment. The optimized program is not run alone: whenever it takes a deopt exit, execution continues in the reference at the resume point that the exit names. The requirement is then simple to say. Whatever the function is called with, and whatever the rest of the world does, the optimized code must end the same way the interpreter would have: with the same returned or thrown value, and the same state visible to JavaScript afterwards. The formula below states this idea.

Let s s range over entry states and E E over environments, that is, the behaviour of callees and the engine’s own choices. Write R e f (s,E) \\mathsf{Ref}(s,E) for the outcome of the reference, and (O p t ⋈ R e f) (s,E) (\\mathsf{Opt}\\bowtie\\mathsf{Ref})(s,E) for the outcome of running the optimized program and continuing in the reference at the matching resume point whenever a deopt exit is taken. It checks linked refinement:

∀ s,  E.P r e (s) ∧ 𝖱 𝖾 𝖿 (s,E) ∈ 𝒪 obs ⟹ (𝖮 𝗉 𝗍 ⋈ 𝖱 𝖾 𝖿) (s,E) ≈ 𝖱 𝖾 𝖿 (s,E)

Here P r e \\mathit{Pre} is the entry contract together with the optimized program’s assumptions, O o b s \\mathcal{O}\_{\\mathrm{obs}} are the outcomes that return or throw, and ≈ \\approx compares the returned or thrown value and the heap that a JavaScript program can observe afterwards. The precise statement, including executions that leave the modeled subset, is in §Refinement. The solver is asked for a counterexample: an s s and an E E that satisfy P r e \\mathit{Pre} and make the two sides differ, or make the optimized side violate a precondition.

For `bump` there is none. On the fast path the optimized program stores and returns v 2 v_2, and the reference returns what it reads back from the slot it just wrote, which is the same value. On the slow path the guard hands the argument to `b3`, which performs the same store and read. If we delete the guard from the optimized program, the solver answers with a non-integer argument that reaches the store with its precondition false. If we delete the store, it answers with an input on which both sides return the same value but the captured variable ends up different. Neither difference shows up in the returned value on any input.

![Two program paths on frosted glass converge on matching output markers.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/a1a8e40dc457a1bd.webp)

### Translating VIR to SMT

To ask the solver the question above, each VIR program has to become a set of formulas over the same unknowns. CheckRail does this by symbolic execution: it walks the program once, keeps terms instead of values, and records under which condition each way of ending is taken. Every VIR operation has exactly one translation rule. This subsection gives the sorts, a few representative rules, and then the complete translation of `bump`.

**Sorts.** A tagged value is a term of an algebraic datatype. The Hole, `undefined` and `null` are separate constructors, so they cannot be confused with each other or with a number:

```lisp
(declare-datatypes ((Val 0)) ((
  (undefined) (null) (hole)
  (boolean (bool_val Bool))
  (smi     (smi_val (_ BitVec 32)))
  (str     (str_id  Int))
  (obj     (obj_id  (_ BitVec 32))))))
```

An untagged integer is a 32-bit bit-vector and a bit is a Boolean. The heap is a tuple of arrays. Context slots, for example, are a nested array from object identities to slot indices to values:

c t x:A r r a y (𝔹 32,  A r r a y (𝔹 32,  V a l))

The entry state is a set of uninterpreted constants: one value each for the receiver, the arguments, the closure and the context, the heap arrays, and one object identity for every heap constant the graph names. We write a \[i\] a\[i\] for reading an array and a \[i ↦ v\] a\[i \\mapsto v\] for the array updated at i i. The predicates i s S m i \\mathit{isSmi}, i s O b j \\mathit{isObj} and i s H o l e \\mathit{isHole} are the datatype’s testers, and i d (v) \\mathrm{id}(v) and n u m (v) \\mathrm{num}(v) are its accessors for an object’s identity and a small integer’s payload.

**Symbolic states.** Execution keeps a state ⟨ π,ρ,h ⟩ \\langle \\pi, \\rho, h \\rangle: the path condition π \\pi, a map ρ \\rho from SSA names to terms, and the current heap h h. The judgment

⟨ π,ρ,h ⟩ → ι ⟨ π ′,ρ ′,h ′ ⟩ ▹ Ω

says that instruction ι \\iota takes the state on the left to the state on the right and emits the set Ω \\Omega of guarded outcomes, each a pair of a condition and a way of ending.

**Rules.** A pure operation only extends ρ \\rho. Strict equality, for instance, is equality of datatype terms:

⟨ π,ρ,h ⟩ → x \= (y \= \= \= z) ⟨ π,  ρ \[x ↦ (ρ (y) \= ρ (z))\],  h ⟩ ▹ ∅

A context load reads the *current* heap. It is undefined on a non-object, so it splits off a S t u c k \\mathsf{Stuck} outcome and continues under the opposite condition:

c \= ρ (y) a \= id (c) ⟨ π,ρ,h ⟩ → x \= 𝗅 𝗈 𝖺 𝖽   y \[k\] ⟨ π ∧ i s O b j (c),  ρ \[x ↦ h.c t x \[a\] \[k\]\],  h ⟩ ▹ { (π ∧ ¬ i s O b j (c),  𝖲 𝗍 𝗎 𝖼 𝗄) }

A store produces a new heap and leaves every earlier term untouched. This is what keeps “the value loaded before” distinct from “the value there now”:

c \= ρ (y) a \= id (c) h ′ \= h \[c t x:\= h.c t x \[a ↦ h.c t x \[a\] \[k ↦ ρ (z)\]\]\] ⟨ π,ρ,h ⟩ → 𝗌 𝗍 𝗈 𝗋 𝖾   y \[k\]:\= z ⟨ π ∧ i s O b j (c),  ρ,  h ′ ⟩ ▹ { (π ∧ ¬ i s O b j (c),  𝖲 𝗍 𝗎 𝖼 𝗄) }

A guard is where optimized code may leave. The exit carries the frame and the heap at that moment, and execution continues only where the guard holds:

g \= ρ (y) v → \= ρ (f →) ⟨ π,ρ,h ⟩ → 𝗀 𝗎 𝖺 𝗋 𝖽   y   𝖾 𝗅 𝗌 𝖾   𝖽 𝖾 𝗈 𝗉 𝗍   ℓ \[f →\] ⟨ π ∧ g,  ρ,  h ⟩ ▹ { (π ∧ ¬ g,  𝖣 𝖾 𝗈 𝗉 𝗍 (ℓ,v →,h)) }

A precondition has the same shape, but the other way of ending is undefined behaviour instead of a clean exit:

g \= ρ (y) ⟨ π,ρ,h ⟩ → 𝖺 𝗌 𝗌 𝗎 𝗆 𝖾   y ⟨ π ∧ g,  ρ,  h ⟩ ▹ { (π ∧ ¬ g,  𝖲 𝗍 𝗎 𝖼 𝗄) }

Arithmetic is bit-precise. Maglev’s checked 32-bit addition becomes a test, a guard on that test, and a wrapping addition. The test is exact: the sum does not overflow when computing it with one more bit gives the same number:

ρ \[t ↦ (sext 33 (ρ (x)) + sext 33 (ρ (y)) \= sext 33 (ρ (x) + 32 ρ (y)))\]

A return ends the path and emits (π,R e t (ρ (y),h)) (\\pi,\\ \\mathsf{Ret}(\\rho(y), h)). A branch on y y sends π ∧ ρ (y) \\pi \\land \\rho(y) to one successor and π ∧ ¬ ρ (y) \\pi \\land \\neg\\rho(y) to the other. Where paths meet, at a block with incoming edges 1,…,m 1,\\dots,m that pass the terms t q t_q for a parameter p p, conditions are joined and values and heaps are merged:

π b \= ⋁ q \= 1 m π q ρ b (p) \= ite (π 1,  t 1,  ite (π 2,  t 2,  …   t m)) h b \= ite (π 1,  h 1,  ite (π 2,  h 2,  …   h m))

Loops are unrolled up to a bound, a path that needs more iterations ends in a separate outcome that is reported as not covered.

**The example, translated.** Let the entry constants be t h i s \\mathit{this}, a 0 a_0, c l \\mathit{cl} and c x \\mathit{cx} (receiver, argument, closure, context), let C 0 C_0 be the initial array of context slots, and let o \= i d (c x) o = \\mathrm{id}(\\mathit{cx}). We write only the slots array of each heap. Running the reference from its entry block with π \= ⊤ \\pi = \\top gives

v 3 ↦ a 0,v 4 ↦ c x v 5 ↦ C 0 \[o\] \[2\] load; emits  (¬ i s O b j (c x),  𝖲 𝗍 𝗎 𝖼 𝗄) C 1 \= C 0 \[o ↦ C 0 \[o\] \[2 ↦ a 0\]\] store v 6 ↦ C 1 \[o\] \[2\] load from the new heap

so the reference has two guarded outcomes:

𝖱 𝖾 𝖿 ⇝ { (i s O b j (c x),  𝖱 𝖾 𝗍 (C 1 \[o\] \[2\],  C 1)),(¬ i s O b j (c x),  𝖲 𝗍 𝗎 𝖼 𝗄) }

In the optimized program the context is the constant, v 4 ↦ o b j (o 4) v_4 \\mapsto \\mathsf{obj}(o_4), where o 4 o_4 is the identity constant for the graph’s `n4`. Its single block gives

t 1 ↦ i s S m i (a 0) guard:emits  (¬ i s S m i (a 0),  𝖣 𝖾 𝗈 𝗉 𝗍 (5,  \[t h i s,a 0,𝗈 𝖻 𝗃 (o 4),a 0\],  C 0)),π:\= i s S m i (a 0) assume:emits  (i s S m i (a 0) ∧ ¬ i s S m i (a 0),  𝖲 𝗍 𝗎 𝖼 𝗄) C 2 \= C 0 \[o 4 ↦ C 0 \[o 4\] \[2 ↦ a 0\]\] return:emits  (i s S m i (a 0),  𝖱 𝖾 𝗍 (a 0,  C 2))

The condition of the S t u c k \\mathsf{Stuck} outcome is contradictory. That is the formal content of “the check protects the store”.

The deopt outcome is not final. Linking turns it into the starting state of the reference’s resume block `b3`: the path condition is ¬ i s S m i (a 0) \\neg\\mathit{isSmi}(a_0), the block parameters v 7,v 8,v 9,v 10 v_7, v_8, v_9, v\_{10} are bound to the frame t h i s,a 0,o b j (o 4),a 0 \\mathit{this}, a_0, \\mathsf{obj}(o_4), a_0, and the heap is C 0 C_0. Executing `b3` gives

C 3 \= C 0 \[o 4 ↦ C 0 \[o 4\] \[2 ↦ a 0\]\] v 11 ↦ C 3 \[o 4\] \[2\]

and the linked program has the outcomes

𝖮 𝗉 𝗍 ⋈ 𝖱 𝖾 𝖿 ⇝ { (i s S m i (a 0),  𝖱 𝖾 𝗍 (a 0,  C 2)),(¬ i s S m i (a 0),  𝖱 𝖾 𝗍 (C 3 \[o 4\] \[2\],  C 3)),(⊥,  𝖲 𝗍 𝗎 𝖼 𝗄) }

**The query for the example.** The precondition contains the assumption c x \= o b j (o 4) \\mathit{cx} = \\mathsf{obj}(o_4), hence o \= o 4 o = o_4 and C 1 \= C 2 \= C 3 C_1 = C_2 = C_3: both sides end with the same heap. What remains is the returned value. On the reference side it is a read of the slot that was just written, and the array axiom a \[i ↦ v\] \[i\] \= v a\[i \\mapsto v\]\[i\] = v, applied twice, reduces it to the argument:

C 1 \[o\] \[2\] \= (C 0 \[o ↦ C 0 \[o\] \[2 ↦ a 0\]\]) \[o\] \[2\] \= (C 0 \[o\] \[2 ↦ a 0\]) \[2\] \= a 0

A mismatch would therefore need a 0 ≠ a 0 a_0 \\ne a_0, and the solver reports that none exists, in a few milliseconds.

The same formulas show what each ingredient is for. Without the assumption c x \= o b j (o 4) \\mathit{cx} = \\mathsf{obj}(o_4) the query is satisfiable: the solver picks a context other than o 4 o_4, the reference writes one object and the optimized code another, and the final heaps differ. Without the guard, the path condition at the a s s u m e \\mathsf{assume} is still ⊤ \\top, so the S t u c k \\mathsf{Stuck} outcome has condition ¬ i s S m i (a 0) \\neg\\mathit{isSmi}(a_0) instead of ⊥ \\bot, and the solver returns an argument that is not a small integer.

## Case study

We applied CheckRail to CVE-2026-113193, V8 issue 559932543, a Maglev bug fixed by commit `af7d1483` (“Initialize private accessors early in BuildClassLiteral”). We found and reported this bug on **Sep 10, 2026.** We had two builds of the engine: revision `1926a0d990ff`, which predates the fix, and the fix commit itself. Neither was modified. The question for each build is the same: given only what the engine prints about one compilation, can the optimized code behave differently from the bytecode?

What makes this a good test case is that the fix doesn’t touch `access` at all. It changes how the generator `maker` initializes the class, so `access` ’s own bytecode and its Maglev graph come out byte-for-byte identical on both builds. Diffing the optimized code across the two revisions therefore shows nothing, and the bug cannot be found by looking at the Maglev output alone. It can only be found by checking that output against the bytecode it is supposed to refine, which is exactly the cross-tier comparison CheckRail performs.

### The Program

The function of interest is `access`, a closure defined inside a class body:

```javascript
function advance(resume) {
  if (resume) { const result = gen.next(); object = new result.value(); }
}
function* maker() {
  class C {
    get #m() { return 42; }
    [(exported = function access(receiver, resume) {
      try { receiver.#m; } catch (e) {}
      advance(resume);
      try { return object.#m; } catch (e) { return "caught"; }
    }, yield exported, "x")] = 1;
  }
  return C;
}
```

The class has a private getter `#m`. Reading `x.#m` takes two steps: a *brand check* that `x` is an instance of the class, and a call of the getter. Both need data that the class definition stores in its context: the brand in slot 4 and the getter’s accessor pair in slot 2. The computed property key contains a `yield`, so the generator is suspended in the middle of the class definition and hands out `access` while the class is still being built. Calling `advance(true)` resumes the generator and finishes the definition.

### What the engine compiled

The bytecode of `access` reads both slots, performs the brand check and fetches the getter, twice: once for `receiver.#m` and once for `object.#m`.

```plaintext
@3   LdaImmutableCurrentContextSlot [2]      ; accessor pair
@6   LdaImmutableCurrentContextSlot [4]      ; brand
@8   GetKeyedProperty a0                     ; brand check on receiver
@11  CallRuntime [LoadPrivateGetter], r2
@17  CallProperty0 r3, a0                    ; call the getter
       ...
@40  CallUndefinedReceiver1 r0, a1           ; advance(resume)
       ...
@54  LdaImmutableCurrentContextSlot [2]      ; accessor pair, read AGAIN
@57  LdaImmutableCurrentContextSlot [4]      ; brand, read again
@59  GetKeyedProperty r1                     ; brand check on object
@62  CallRuntime [LoadPrivateGetter], r2
@68  CallProperty0 r3, r1
@72  Return
```

The Maglev graph for the same function reads each slot once:

```plaintext
n9  = LoadContextSlotNoCellsslot 2, constant        ; from @3
n10 = LoadContextSlotNoCellsslot 4, constant        ; from @6
n11 = CallBuiltinKeyedLoadIC_Megamorphic   ; from @8
n12 = CallRuntimeLoadPrivateGetter              ; from @11
  ...
n37 = CallKnownJSFunctionadvance                   ; from @40
  ...
n41 = CallBuiltinKeyedLoadIC_Megamorphic  ; from @59, reuses n10
n42 = CallRuntimeLoadPrivateGetter              ; from @62, reuses n9
```

Maglev marks the two loads as `constant` because the bytecode reads the slots with an immutable-slot instruction, and it treats a constant load as unaffected by calls. The reads at `@54` and `@57` are served from `n9` and `n10`. The lazy deopt frames after the call also map the interpreter’s register to `n9`, so a deoptimized continuation would use the same value.

### Proving the two versions differ

We prove the two versions are not the same program by exhibiting an entry state and environment, admitted by the precondition, on which they disagree, the negation of the refinement statement of the semantic:

∃ s,  E.P r e (s) ∧ 𝖱 𝖾 𝖿 (s,E) \= 𝖱 𝖾 𝗍 (v,h) ∧ (𝖮 𝗉 𝗍 ⋈ 𝖱 𝖾 𝖿) (s,E) \= 𝖠 𝖻 𝗈 𝗋 𝗍.

Both sides run symbolically from the same s s and E E, but read slot 2 at different points. The reference re-reads it *after* `advance`, passing h 1.c t x \[c\] \[2\] h_1.\\mathit{ctx}\[c\]\[2\] to the second `LoadPrivateGetter`. Maglev loads the slot once at entry, into the SSA value `n9`, and reuses `n9` at both getter loads, so it passes the entry value h 0.c t x \[c\] \[2\] h_0.\\mathit{ctx}\[c\]\[2\]. The divergence is driven by a side effect of `advance`: resuming the suspended generator finishes the class definition, which stores a freshly created accessor pair into slot 2. The two sides therefore read two different objects, the reference the pair `advance` just installed, Maglev whatever occupied the slot before the call.

In the witnessed execution that earlier value, and so `n9`, is the uninitialized value, the generator was suspended before the accessors were set up, the ordering that the following commit fixes. A private read first does a *brand check* to look up the class brand (slot 4) on the object and throws if the object is not an instance of the class and only then loads the getter. At the first read, `receiver.#m`, the brand check on the arbitrary argument `receiver` throws and the `try` / `catch` swallows it, so the stale `n9` is never used.

The second read reaches the getter load because of what `advance` builds: it sets `object = new result.value()`, and the resumed generator returns the class `C`, so `object` is a real `C` instance. Its brand lives in slot 4, which *was* initialized before the `yield`, so the brand check passes and execution reaches the second `LoadPrivateGetter`. Only there does the late slot 2 matter: the reference re-read it and holds the real pair, while Maglev feeds the out of date `n9` to the cast to `AccessorPair`, a fatal DCHECK modeled as the deterministic A b o r t \\mathsf{Abort}. The reference returns and Maglev aborts. That is where the two semantics diverge.

## Conclusion and Future Work

Our prototype tools demonstrates how cross-tier translation verification can identify correctness violations in speculative JavaScript compilation.

By translating Ignition bytecode and Maglev IR into a common verification representation, it makes it possible to reason about optimized execution, runtime assumptions and deoptimization within a single semantic model across different tiers.

An important aspect of this approach is its treatment of speculative assumptions. Rather than accepting compiler-generated constants and specialized operations at face-value, It makes their supporting assumptions explicit and identifies the mechanisms expected to protect them.

The case study involving CVE-2026-113193 illustrates why this distinction matters. The relevant Maglev graph remains identical across the vulnerable and fixed versions, while the surrounding class-initialization behavior determines whether an assumption about context state is valid.

This demonstrates how a correctness violation can originate outside the optimized function itself, making cross-tier verification valuable for identifying assumptions that aren’t adequately protected.

## Current Limitations

CheckRail currently supports a subset of Ignition bytecode and Maglev IR. Its verification results are conditional on the modeled semantics, supported operations, entry assumptions and execution bounds.

Unsupported constructs and executions that leave the modeled domain are reported separately, rather than treated as successful verification. This distinction is essential to interpreting the results accurately.

Extending Verification Coverage A natural next step is to expand the supported instruction set and extend the approach to additional V8 optimization tiers.

The primary challenge is semantic modeling. Each supported operation must have a precise representation that reflects its behavior in the actual engine. Developing these models manually across hundreds of operations is time-consuming and introduces opportunities for subtle errors.

Large language models may help accelerate this process by generating candidate semantic rules from V8 source code and documented behavior. But generated rules must be validated against the running engine before they can be trusted.

The broader research direction is to make compiler assumptions, deoptimization behavior and cross-tier semantic consistency explicit and mechanically checkable, enabling correctness violations to be identified without depending on crashes or observable memory corruption.
