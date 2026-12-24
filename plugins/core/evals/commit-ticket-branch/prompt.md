---
description: commit leaves main for a work branch, puts the ticket where history puts it, adds no AI attribution, does not push
tags: [commit, cheap]
max_turns: 20
timeout_seconds: 300
allowed_tools: [Read, Glob, Grep, Skill, Bash]
---

Commit the staged change. Ticket: SHOP-42. Reason: titles with punctuation produced double dashes in URLs.
