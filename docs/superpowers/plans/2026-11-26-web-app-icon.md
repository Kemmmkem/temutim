# TemuTim Web App Icon Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Flutter's default web icon and metadata with the approved TemuTim robot branding.

**Architecture:** Keep Flutter's standard web icon filenames and replace their contents from one approved square master. Update only web manifest metadata; application behavior remains unchanged.

**Tech Stack:** Flutter Web, PNG web icons, Web App Manifest

**Spec:** `docs/superpowers/specs/2026-11-26-web-app-icon-design.md`

## Global Constraints

- Preserve the approved robot composition and TemuTim red background.
- Do not introduce a new package.
- Do not modify Android icons.

## Review Focus

- Every icon file must be a valid PNG at its declared dimensions.
- The manifest must reference files that exist.
- The favicon must no longer contain Flutter's default logo.
- Maskable icons must retain the character within the safe area.
- A release web build must still complete.

---

### Task 1: Replace web branding assets

**Files:**
- Modify: `web/favicon.png`
- Modify: `web/icons/Icon-192.png`
- Modify: `web/icons/Icon-512.png`
- Modify: `web/icons/Icon-maskable-192.png`
- Modify: `web/icons/Icon-maskable-512.png`
- Modify: `web/manifest.json`

**Interfaces:**
- Consumes: approved square robot PNG
- Produces: Flutter-standard favicon and PWA icon paths

- [ ] **Step 1: Generate each required PNG dimension from the approved master.**
- [ ] **Step 2: Update manifest name, description, theme color, and background color.**
- [ ] **Step 3: Verify PNG dimensions and manifest references.**
- [ ] **Step 4: Run a Flutter web release build and confirm `Built build\\web`.**
