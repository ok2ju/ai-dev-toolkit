---
name: handoff
description: Compact the current conversation into a handoff document for another agent to pick up.
argument-hint: "What will the next session be used for?"
disable-model-invocation: true
---

Write a handoff document summarising the current conversation so a fresh agent can continue the work. Save it to `.scratch/<slug>/handoff.md`, where `<slug>` is the task in flight. No task slug → `.scratch/handoff/<YYYYMMDD-HHMM>.md`. Report the path. Not the OS temporary directory: a cleanup deletes it before the next session reads it.

Include a "suggested skills" section in the document, which suggests skills that the agent should invoke.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL instead.

Redact any sensitive information, such as API keys, passwords, or personally identifiable information.

If the user passed arguments, treat them as a description of what the next session will focus on and tailor the doc accordingly.

**Write it for an agent.** The next agent reads this document and cannot ask you what you meant. Write in the strict register of ASD-STE100 Simplified Technical English: one instruction or one fact per sentence, 25 words max. Imperative for instructions. Active voice with a named actor. One term per concept, never a synonym for variety. Single plain verbs, not phrasal verbs. No semicolons. State every condition and scope limit. Hedge only when the doubt is real, once, and name what it rests on. Code, paths, commands, and quoted errors stay verbatim.
