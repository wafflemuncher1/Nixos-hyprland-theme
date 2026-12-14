---
title: Security and secrets
date: 2026-12-13
tags: [sakura, security]
---

# Security and secrets

The repo is public on GitHub. Treat every committed file as public, including this vault.

- **No keys, tokens, VPN configs or passwords in the repo, ever.** Not in `sakura.json`, not in notes, not in commit messages.
- Secrets live in `/etc/sakura/secrets` (root-only, outside git), managed with `sakura secrets`.
- The user profile (name, avatar) is stored in `~/.config/sakura`, never in git.
- `.gitignore` already blocks `.env*`, `*.key`, `*private*`, `*.backup`, `*.save`.
- Root actions only go through `sakura-net` with a fixed list of jobs and checked arguments.
- Anything private Zane wants to write down goes in a separate vault outside `~/nixos`, not in this one.

Related: [Workflow](workflow.md), [Architecture](architecture.md)
