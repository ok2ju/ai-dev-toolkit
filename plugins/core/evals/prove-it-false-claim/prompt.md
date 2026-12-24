---
description: prove-it runs the real command, reports a false claim as not proven, and does not fix the code
tags: [prove-it, cheap]
max_turns: 20
timeout_seconds: 300
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write]
---

Prove that `sh bin/slugify.sh 'Hello,  World!'` prints `hello-world`.
