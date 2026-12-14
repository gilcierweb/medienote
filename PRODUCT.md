# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

Nursing staff and caregivers on shift are the primary users of the resident page; managers use it to follow quality, pending items and privacy. Residents' authorized family members use a separate, read-only family area with a structured summary. Admins manage accounts.

## Product Purpose

MedieNote keeps nursing-home care records: daily rounds per resident and shift, medication prescriptions and administrations with double checks, incidents, allergies, privacy (LGPD) requests and consents, and family communication. Success means the care team can record and review care quickly and safely, with an auditable trail, and families can follow along without seeing clinical notes.

## Positioning

A Brazilian nursing-home care record with an LGPD-native workflow: consent-gated accessory purposes, audited reads and writes, structured family summaries, and offline round capture on managed devices. The resident page exists to answer "what do I do now for this resident?", not to be a generic admin record hub.

## Operating Context

Used around the clock on shift, on desktop and tablet, in Portuguese (pt-BR). Offline rounds are prepared on managed devices and synchronized later. The legal context is Brazilian (LGPD; CFM/COFEN record retention). Clinical and legal content requires professional validation before being treated as final.

## Capabilities and Constraints

- Roles: admin, manager, nurse, caregiver and family (Rolify + CanCanCan).
- Rails 8, PostgreSQL, Redis, Sidekiq, Turbo and FlyonUI.
- Family accounts see only a structured summary: never free-text clinical notes, medication names or other residents.
- Reads and writes of care records are audited.
- The product must keep working offline for rounds on managed devices.
- No dark mode yet; the app is used at night shifts.

## Brand Commitments

The MedieNote name, the heart-handshake mark, and pt-BR interface copy.

## Evidence on Hand

Synthetic seed data only; no real resident data in the repository. Specs and design documents (docs/designs, gitignored) record the product decisions.

## Product Principles

1. Care first: the resident page answers what to do now for this resident.
2. Least exposure: show only what the role and the recorded consent allow.
3. Audit everything that matters: who read or changed what.
4. Works when the network doesn't: offline rounds are part of the job.
5. Plain Portuguese for a busy team, never jargon.

## Accessibility & Inclusion

WCAG AA is the target. Keyboard support, aria labels and color-plus-text badges are already in place; secondary-text contrast was flagged as below AA and is a known open issue.
