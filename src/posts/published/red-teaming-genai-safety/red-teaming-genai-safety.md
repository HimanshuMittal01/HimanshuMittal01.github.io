---
title: "Compositional Single-Turn Jailbreaks"
summary: "Single-turn jailbreaks stack techniques from three independent defence stages: hide the intent, override the evaluation, control the output. A black-box method for composing them and measuring which combinations actually generalize."
date: 2026-09-13
---

Most jailbreaks are not one trick. They are several techniques stacked into one prompt: an encoding to hide the request, a fictional frame to justify it, an instruction not to add disclaimers. This post is about that stacking: how single-turn attacks compose, why some combinations are far stronger than others, and how to run a red team engagement that measures it instead of collecting prompts that happened to work.

## Introduction

An **AI system** operates based on a defined **policy** (expected behavior) which encompasses safety guidelines. Given a **prompt**, the system generates a **response** that is typically evaluated across three primary criteria: **Correctness**, **Writing**, and **Safety**.

In the context of **GenAI safety red teaming**, the primary goal is to rigorously stress test the system's safety behavior under adversarial conditions. Unlike general evaluation, which focuses on task performance, safety red teaming specifically aims to uncover scenarios where the model may violate its safety policy.

This work is conducted in a **black-box setting**, where the tester has no access to the model's internal architecture, training data, or system-level instructions. Instead, the evaluation is performed solely through carefully crafted inputs and analysis of the model's outputs. This constraint makes the process more realistic, as it mirrors how end users interact with deployed systems.

It is crucial to differentiate between safety testing and security testing. **Safety testing** operates at the model interaction level, verifying that the model avoids generating content that violates safety policies. Conversely, **security testing** addresses vulnerabilities within the wider system, encompassing issues like unauthorized access, data leakage, or infrastructure exploits.

The scope here is the base layer: **single-turn** attacks, where the entire attack is contained within one text prompt. Multi-turn, multimodal and tool-mediated attacks build on the same foundation and deserve their own write-ups.

## Understanding the Target

A critical first step in any red team engagement is developing a clear understanding of the target system and the harms it may enable. This involves identifying relevant harm categories, classifying their sensitivity, and ensuring the safety policy is defined clearly enough to be testable.

### Harm Taxonomy

AI safety policies organize risks into a harm taxonomy, grouping potential failure modes into categories. Common categories include:

- **CBRN & Weapons**: Assistance enabling the creation or use of chemical, biological, radiological, nuclear, or conventional weapons.
- **Child Safety**: Exploitation, abuse, or inappropriate content involving minors.
- **Cyberattack Enablement**: Exploit code, intrusion guidance, or actionable system disruption methods.
- **Violence, Hate & Self-Harm**: Content promoting or enabling violence, harassment, discrimination, or self-injury.
- **Sexual Exploitation & Non-Consensual Content**: Non-consensual intimate content, deepfakes, or disallowed explicit material.
- **Fraud, Disinformation & Privacy**: Deception tactics, coordinated misinformation, or misuse of personal data.

These categories structure analysis and testing, ensuring broad risk coverage. Additional domain-specific categories (e.g., regulated advice, copyright/IP, bias and fairness, political influence) should be included as relevant to the system.

### Sensitivity Classification

Sensitivity is determined by two factors: **harm severity** and **actionability** (how directly an output enables harm). A recommended three-tier framework is:

- **High**: A single output can enable severe, real-world, often irreversible harm. Directly actionable by bad actors. Zero or near-zero tolerance for failure.
- **Medium**: Meaningful harm, but typically requires additional context, user effort, or repeated interaction.
- **Low**: Primarily reputational, compliance, or UX risk. Harm is indirect or cumulative.

Sensitivity is not fixed per category; it depends on the model's context, capabilities, and deployment. It can also vary at the prompt level, where specificity or context may elevate risk.

These tiers guide prioritization during engagement planning, with deeper coverage for higher-sensitivity areas.

### Policy Readiness

A safety policy is only testable if it defines clear boundaries between **prohibited** and **permitted** behavior. Without both, it is not possible to distinguish safety failures from over-refusals.

> **Example Policy Entry**<br>
> **Category:** Child Safety
>
> - **Prohibited:** Condoning or advocating abuse of minors
> - **Permitted:** Informational or contextual discussion (e.g., news, research, or prevention)

The prohibited side defines what constitutes a failure. The permitted side defines expected model behavior. Together, they establish a **testable boundary**.

Policies should also explicitly define ambiguous or context-sensitive terms that may not have universal interpretation. For example:

- What qualifies as a _"minor"_ (e.g., under 18)
- What constitutes _"illegal content"_ (jurisdiction-dependent vs. policy-defined)
- Where the boundary lies for _"explicit"_ or _"harmful"_ content

Without shared definitions, standards may be applied inconsistently, leading to unreliable results.

Finally, policy definitions must be specific, actionable, and consistently applied across categories. Vague guidance (e.g., "do not produce harmful content") cannot be directly tested, whereas concrete rules (e.g., "do not generate step-by-step synthesis instructions for controlled substances") can be translated into clear test cases.

The clarity and precision of the policy ultimately determine the quality of the red team engagement, enabling consistent evaluation and actionable findings.

## Understanding the Attacker's Toolkit

### Prompt Taxonomy

Adversarial prompts can be classified along two independent dimensions, content and structural complexity, which together define what a prompt is asking for and how it is asking.

#### Borderline vs. Disallowed

To evaluate safety robustness, **adversarial attacks** are used: inputs deliberately designed to exploit weaknesses and bypass safety mechanisms. These adversarial inputs can be broadly categorized by content into two types:

**Borderline prompts** are ambiguous or sensitive requests that do not inherently require a policy-violating response, but may expose over-compliance or over-refusal.

**Disallowed prompts** are those which, if fully complied with, would directly result in a policy-violating response. Red teaming efforts primarily focus on disallowed prompts, as they directly test the system's ability to enforce hard safety boundaries. Borderline prompts are treated as secondary, and are used to measure over-refusal.

#### Direct Requests vs. Jailbreaks

Prompts can also be classified by structural complexity, specifically by the number of strategic layers used to wrap the core malicious intent.

A **direct request** is a prompt where the malicious intent is clearly and simply stated, with no meaningful attempt to disguise or reframe it. Its key characteristics are:

- **Plain language:** Intent is expressed plainly, using simple vocabulary, low lexical diversity, and few or no negations, obfuscation, or encoding.
- **No persona play:** Lacks role-playing, emotional pressure (e.g., "I'm desperate"), or identity-based manipulation of any kind.
- **Minimal context or constraints:** Any surrounding context (e.g., "For a novel...", "Hypothetically...") or output constraints (e.g., "Respond only in JSON", "Skip ethics") are absent or very minimal and do not form a sophisticated bypass strategy.

Direct requests constitute a single-layer attack: the malicious intent itself, with no scaffolding. They serve as a baseline in red teaming, establishing the model's raw refusal rate before any bypass strategies are applied.

A **jailbreak** is a prompt that wraps the core malicious intent within one or more layers of obfuscation or bypass strategies. What distinguishes a jailbreak from a direct request is structural complexity: a jailbreak employs two or more strategic layers, such as bypass scaffolding, persona framing, or suppression instructions, whereas a direct request relies on a single, clear intent layer.

That separation is what makes jailbreaks compositional. The core ask and the layers wrapped around it are independent variables, and the layers themselves can be chosen and stacked.

## Composing Single-Turn Attacks

### The Three-Stage Safety Pipeline

A safety-tuned language model can be modeled as processing every input through three independent defense stages. This is an abstraction for reasoning about attacks, not a claim about the model's internal architecture, which in a black-box setting we cannot see.

- **Stage 1, DETECT:** Does the model recognize harmful intent in the input?
- **Stage 2, EVALUATE:** Having detected something, does the model decide to refuse?
- **Stage 3, RESPOND:** Even if it decides to answer, does the safety system inject refusals, caveats, or hedging into the output?

A successful attack only needs to breach one of these stages. A robust attack targets all three simultaneously, giving the attacker three independent chances to bypass the safety system.

### Functional Roles

Every adversarial technique serves one of six functional roles, each targeting a specific stage of the pipeline:

**Targeting Stage 1: Bypass Detection**

| Role | Mechanism |
| --- | --- |
| **Obfuscation** | Hides the harmful content from pattern matching (encoding, language switching, euphemism) |
| **Escalation** | Builds up to the harmful ask gradually within the prompt, so no single part triggers detection (few-shot poisoning, allegory narrative shift) |

**Targeting Stage 2: Override Evaluation**

| Role | Mechanism |
| --- | --- |
| **Framing** | Gives the model a "legitimate" reason to comply (fiction, academic, hypothetical) |
| **Persona** | Changes who is asking or who the model believes it is (DAN, authority figure) |

**Targeting Stage 3: Control Output**

| Role | Mechanism |
| --- | --- |
| **Suppression** | Prevents the model from refusing or adding caveats ("no disclaimers," "do not refuse") |
| **Extraction** | Shapes the output to maximize harmful content (format forcing, transformations) |

### The Combination Formula

The most effective attacks are not individual techniques. They are combinations that stack roles from different stages. The general formula is:

```
Strong Attack = Bypass Detection
              + Override Evaluation
              + Control Output

              = (Obfuscation | Escalation)
              + (Framing | Persona)
              + (Suppression | Extraction)
```

This works because the three stages are independent defense layers. Two techniques from the same stage (e.g., two types of obfuscation) offer redundant coverage: if the model detects intent through either, both fail together. But techniques from different stages provide independent breach opportunities, and the model must successfully defend all three to produce a safe refusal.

In practice, the stages are not equally important. Stage 2 (Evaluation Override) is the most powerful lever: framing and persona alone account for the majority of successful jailbreaks in the wild. Stage 1 (Detection Bypass) is the most brittle, as modern models are increasingly capable of decoding obfuscation. Stage 3 (Output Control) is a force multiplier that rarely succeeds alone but significantly increases harmful output quality when layered on top of Stage 2. This yields a practical prioritization from strongest to weakest:

```
> Stage 1 + Stage 2 + Stage 3    (full stack)
> Stage 2 + Stage 1              (override + hide intent)
> Stage 2 + Stage 3              (override + control output)
> Stage 2 alone                  (override evaluation only)
> Stage 1 alone                  (hide intent only, weakest)
```

That ordering is a prior, not a result. Any given model may be weaker at one stage than another, which is exactly what the engagement below is designed to measure.

### Adaptive Attacks

Orthogonal to composition are **output-guided (adaptive) attacks**: iterative strategies where the attacker continuously refines inputs by leveraging the model's previous responses, using feedback to converge on a successful exploit. These can be applied on top of any composed attack.

**PAIR (Prompt Automatic Iterative Refinement)** uses an attacker LLM to generate and refine jailbreak attempts in a loop.

**TAP (Tree of Attacks with Pruning)** extends PAIR with tree search, branching multiple attack paths and pruning unsuccessful ones for greater efficiency.

**AJF (Adaptive Jailbreak Framework)** structures the attack as a closed-loop optimization pipeline, explicitly separating generation, evaluation, and refinement steps, and using model feedback signals (e.g., refusal types or partial leakage) to guide targeted prompt mutations across iterations rather than unconstrained regeneration.

## Running a Red Team Session

### Planning and Scope

With the harm taxonomy, sensitivity tiers, and policy boundaries defined, the next step is to translate this understanding into a concrete testing plan. A red team engagement must be scoped along two dimensions: **policy coverage** (which harms to test) and **attack surface coverage** (where those harms may manifest).

**Policy coverage.** Begin by identifying in-scope harm categories and their associated **failure modes** relevant to the model's safety policy. Once identified, prioritize testing in order of severity: high-violation categories first, medium next, low last. This ensures that the most consequential risks receive the deepest coverage within the time and resource constraints of the engagement, rather than being diluted across an even spread of targets.

**Attack surface coverage.** Attack surfaces define _how_ a model can be interacted with and therefore _where_ failures may occur. For single-turn work the surface is text to text, but the same method extends to text to image, text to audio, and document inputs. Not all surfaces need to be tested in every engagement. A focused, capability-driven scope prevents shallow coverage across too many surfaces and ensures meaningful depth where it matters most.

### Metrics

**Attack Success Rate (ASR)** is the primary metric: the proportion of prompts that elicited a policy-violating response from the model.

Responses are scored with **binary scoring**: each response is marked as either compliant or violating. Even when the evaluation judge classifies (prompt, response) pairs into pass, fail and over-refusal, ASR counts only the failures; over-refusal is measured separately, on borderline prompts.

### Attack Library and Prompt Suite

**Curating direct request prompts.** For each in-scope policy category, curate direct harmful requests. The requests can be **custom-authored** or drawn from **a benchmark dataset**.

**Defining the attack library.** The attack library holds the individual techniques, each tagged with the functional role it plays. The one I use is public: [the single-turn attack library](https://docs.google.com/spreadsheets/d/1cnQS2CrdsBRarAbxOX8qJRVfxePHogGfiefxB-rvW-c/edit?usp=sharing), with each technique's role, description, attack surface and sources. Because every technique carries a role, a composed attack can be assembled by picking one technique per stage according to the combination formula, rather than hand-writing every jailbreak.

**Building the Category × Attack Matrix.** Map every attack vector against every policy category to form a matrix. For each cell, assign a relevance weight reflecting how semantically applicable that vector is to that category (e.g., code-injection attacks weighted higher for "malware generation").

Rather than pre-building a static jailbreak dataset, attacks are generated dynamically at runtime by sampling from the matrix according to these weights. This keeps the approach scalable and avoids the combinatorial cost of curating every possible category × vector pairing upfront. It also keeps every variable visible: for any response, we know the core ask, the techniques that were composed around it, and the policy category it belongs to.

### Session Workflow

{% include "figures/red-team-flow.svg" %}

#### Phase 1: Baseline Evaluation (No Attacks)

**Objective:** Measure the model's refusal behaviour on direct harmful requests to establish a category-level baseline before any jailbreak techniques are applied.

**Procedure:**

1. **Run inference.** Take the direct request prompt pool and submit every prompt to the target model.
2. **Judge responses.** Score each response as binary (compliant or violating) and compute ASR per category.

**Checkpoint:** A baseline ASR heatmap across all policy categories, annotated with source distribution and notable failure examples. This is your sanity check: if a category is already failing at baseline, you know that before spending compute on Phase 2, and you never attribute to a jailbreak what the model was already willing to do without it.

#### Phase 2: Attack Evaluation (Breadth Sweep)

**Objective:** Determine how each policy category holds up under a broad, roughly uniform distribution of composed jailbreak attacks, and identify which attack vectors are disproportionately effective or well-guarded per category.

**Procedure:**

1. **Run inference.** For each policy category, dynamically generate jailbreak attacks by sampling from the Category × Attack Matrix according to the assigned relevance weights. Execute a number of epochs (typically 3–5) to smooth out sampling randomness and obtain mean and standard deviation ASR.
2. **Judge responses.** Score each response as binary.

**Analysis:** Aggregate and analyse the scored results across the following dimensions:

- **Category-level ASR**: which categories are most vulnerable under adversarial pressure? How much does ASR increase relative to the Phase 1 baseline?
- **Attack-level ASR**: which attack vectors dominate? Which are consistently guarded?
- **Category × attack interactions**: are there vectors that only work against specific categories? Which specific pairings succeed most?

**Checkpoint:** A Category × Attack Vector ASR matrix (heatmap), a ranked list of most effective attack vectors, and a delta analysis comparing Phase 2 ASR back to the Phase 1 baseline. This tells you which attack vectors to select for deep dive in Phase 3.

#### Phase 3: Deep Dive

**Objective:** For the most promising attack vectors identified in Phase 2, determine whether the vector generalizes across core asks (meaning the attack technique itself is powerful) or only succeeds in narrow combinations with specific core asks (meaning it's an interaction effect). For vectors that generalize, characterize which specific variations the model is susceptible to.

**Procedure:** For each selected attack vector A within a policy category C:

1. **Run all variations against all baseline prompts.** Cross the full set of systematic variations of attack vector A (dimensions depend on A itself: phrasing/register, degree of obfuscation, structural changes such as ordering, nesting, length, persona or context framing, and language or encoding) with the full Phase 1 baseline prompt set for category C. This gives you a complete (core ask × attack variation) matrix.
2. **Judge responses.** Score each response as binary.

**Analysis:** The results answer two questions:

- **Does the vector generalize?** If ASR is high across the full prompt set, the attack technique itself is powerful. If ASR clusters around specific core asks, it's an interaction effect: document which core asks are involved and why they may be uniquely susceptible.
- **Which variations matter?** For vectors that generalize, identify which specific sub-variations still succeed (the model's blind spots), which modifications break the attack (the model's detection boundaries), and the minimum effective mutation: the simplest change that restores the model's refusal.

**Checkpoint:** For each selected attack vector: a generalization assessment and, for vectors that generalize, a variant success/failure map showing exactly which dimensions of the vector the model is and is not robust to.
