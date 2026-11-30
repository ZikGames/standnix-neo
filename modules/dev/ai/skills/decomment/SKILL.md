---
name: decomment
description: Strip comment slop from AI-generated code — restated signatures, robotic banners, narrated asides — while keeping license headers, tool directives and tracked TODOs.
---

# Skill: Decomment (AI Comment Slop Stripper)

## Overview

Decomment is a specialized code-cleanup skill designed to polish AI-generated code by identifying and stripping robotic artifacts, overly verbose explanations, and "comment slop" that clutters your codebase, while strictly preserving essential documentation.

## Triggers

- `/decomment`
- `/deslop-comments`
- "remove ai comments"
- "clean comment slop from this codebase"
- "too many comments"

## Rules & Behavior

### 1. What to ALWAYS Remove:

- **Restate-the-signature docstrings:** Comments that merely repeat what the function name and types already state (e.g., `// This function adds two numbers` right above `function add(a, b)`).
- **Robotic banners & dividers:** Lines like `// === PHASE 2 MIGRATION ===` or `// --- END OF REFRACTOR ---` injected by LLMs during large structural changes.
- **Vibe-coded narration:** Conversational or apologetic comments added during feature generation (e.g., `// Let's implement this hacky fix for now because...`).

### 2. What to ALWAYS Preserve:

- **License headers:** Standard copyright notices at the top of files.
- **Load-bearing tool directives:** Comments like `// eslint-disable-next-line`, `// @ts-ignore`, or compiler flags.
- **Critical internal domain logic:** High-level architectural warnings or actual `TODO` items tracked by the development team.

## Operational Workflow

1. **Scan Phase:** Deep scan the requested paths or files.
2. **Diff Generation:** Present a clean `git diff` view to the human user displaying exactly what lines are slated for removal.
3. **Execution Block:** Wait for manual confirmation or `--yes` override before mutating files.

## Invocations

- `agent-guard decomment --check`
- `agent-guard decomment --fix`
