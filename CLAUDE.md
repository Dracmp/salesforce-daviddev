# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Salesforce DX project ("DavidDevIA") using API version 65.0. Contains Apex classes, triggers, LWC components, and flows deployed to a Salesforce org. The domain covers legal/insurance case management (valoraciones, typification of documents, payments via Stripe, Reviso integration).

## Commands

| Task | Command |
|---|---|
| Lint (JS) | `npm run lint` |
| Format all | `npm run prettier` |
| Verify formatting | `npm run prettier:verify` |
| Run all LWC tests | `npm test` |
| Run tests in watch mode | `npm run test:unit:watch` |
| Run tests with coverage | `npm run test:unit:coverage` |
| Run a single LWC test | `npx sfdx-lwc-jest -- --testPathPattern=<componentName>` |
| Deploy to org | `sf project deploy start -d force-app` |
| Deploy specific metadata | `sf project deploy start -m ApexClass:ClassName` |
| Retrieve from org | `sf project retrieve start -d force-app` |
| Run Apex tests in org | `sf apex run test -n ClassName -r human` |

## Pre-commit Hooks

Husky runs `lint-staged` on commit, which:
1. Prettier formats staged files (cls, html, js, json, xml, etc.)
2. ESLint checks JS files under `aura/` and `lwc/`
3. `sfdx-lwc-jest` runs related tests for changed LWC files (`--bail --findRelatedTests`)

## Architecture

### Source Structure (`force-app/main/default/`)

- **classes/** — Apex classes following naming patterns:
  - `*Controller` — UI controllers (e.g. `WebValorationController`, `PedidoPaymentsController`)
  - `*Service` — Business logic (e.g. `StripeEventService`, `RevisoPedidoService`, `StripeSubscriptionService`)
  - `*Selector` / `*Repository` — Data access (e.g. `PaymentSelector`, `AccountRepository`, `StripeSubscriptionSelector`)
  - `*Handler` — Trigger handlers (e.g. `PaymentFinalizeHandler`)
  - `*Mapper` — Object mapping (e.g. `RevisoMapper`)
  - `*Queueable` / `*Job` — Async processing (e.g. `RevisoProcessQueueable`, `StripeFeeSyncJob`, `StripeUserJob`)
  - `*Test` — Test classes follow `<ClassName>Test` convention
- **triggers/** — One trigger per SObject pattern (e.g. `PaymentTrigger`, `CaseTrigger`, `AccountTrigger`)
- **lwc/** — Lightning Web Components, key groups:
  - `valTypification*` — Document typification components (DNI, contracts, medical reports, etc.)
  - `valModal*` — Modal dialogs (discard, typification, contrario creation)
  - `valValoracion*` — Valoration status components (validated, rejected)
  - `valDocumentsBuyer*` — Document buyer blocks
  - `webCalculator*` — Web calculator components
  - `formDespido` — Dismissal form
  - `googleTagManagerFrame` — GTM integration
- **flows/** — Salesforce Flows (declarative automation)
- **objects/** — Custom object and field definitions
- **staticresources/** — Static assets

### Key Integrations

- **Stripe** — Webhook processing (`StripeWebhook` → `StripeWebhookProcessor`), signature verification (`StripeSignatureUtil`), subscription management, fee syncing
- **Reviso** — Invoice/pedido syncing (`RevisoPedidoService`, `RevisoMapper`, `RevisoProcessQueueable`)
- **Marketing Cloud** — API service (`MarketingCloudApiService`)
- **S3** — File linking via triggers (`S3LinkAccountTrigger`, `S3LinkFileTrigger`)

## Code Conventions

- **Prettier** config: no trailing commas, LWC HTML uses `lwc` parser, Apex uses `prettier-plugin-apex`, XML uses `@prettier/plugin-xml`
- **ESLint**: Salesforce LWC recommended config for `lwc/` files, Aura config for `aura/` files, Jest plugin for test files
- LWC components use **camelCase** naming (e.g. `valTypificationDni`)
- Apex test classes are named `<ClassName>Test` and live alongside their corresponding classes
