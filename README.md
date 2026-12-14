# MedieNote

Web application for daily care records in a nursing home.

MedieNote replaces paper notes with a traceable digital record for residents, daily care rounds, structured incidents, monthly history, and audit-ready PDF reports. The interface is planned in Brazilian Portuguese (`pt-BR`), while code, filenames, and database identifiers are in English.

> **Status:** documentation and planning phase. The Rails application has not been scaffolded in this repository yet. Setup commands below describe the target configuration and become runnable after task T01.

## Table of Contents

- [Project Status](#project-status)
- [Overview](#overview)
- [Stack](#stack)
- [Architecture](#architecture)
- [Features](#features)
- [User Roles](#user-roles)
- [Prerequisites](#prerequisites)
- [Local Setup](#local-setup)
- [Environment Variables](#environment-variables)
- [Database](#database)
- [Background Jobs](#background-jobs)
- [Frontend Build](#frontend-build)
- [Docker and Compose](#docker-and-compose)
- [Testing and Quality](#testing-and-quality)
- [Offline Mode and PWA](#offline-mode-and-pwa)
- [Data, Privacy, and Security](#data-privacy-and-security)
- [Deployment](#deployment)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [License](#license)

## Project Status

- Product, technical, data, and process documents are complete.
- The application skeleton, dependencies, migrations, and tests are not implemented yet.
- No test suite currently exists, so this README makes no claim about passing builds or coverage.
- Planned work is tracked in the internal planning documents, which are not part of this repository.

## Overview

The product targets a single nursing home. Caregivers and nurses need to:

- Identify each resident quickly, including by photo.
- Record routine checks and structured incidents during a round.
- Save and move to the next resident without losing form data.
- Work through short internet interruptions without claiming data was saved on the server.
- Review a monthly history and export a clean PDF for internal control or inspection.

The server remains authoritative. An offline draft is shown as unsynchronized until the server confirms it.

## Stack

| Layer | Technology |
|---|---|
| Language | Ruby |
| Application framework | Ruby on Rails 8 |
| Database | PostgreSQL |
| Cache and job queue | Redis |
| Background jobs | Sidekiq and Sidekiq Cron |
| Server-rendered UI | Rails views with ERB |
| Interactivity | Hotwire, Turbo Frames, Turbo Streams, Stimulus |
| Styling | Tailwind CSS 4 |
| UI components | FlyonUI 2 |
| Icons | Iconify with Tabler icons |
| JavaScript bundling | esbuild |
| Authentication | Devise |
| Roles | Rolify |
| Authorization | CanCanCan |
| Pagination | Pagy 43 |
| Audit trail | audited |
| File storage | Active Storage |
| PDF rendering | FerrumPdf with headless Chrome |
| Testing | RSpec, FactoryBot, Faker, Shoulda Matchers, SimpleCov |
| Static analysis | RuboCop, Brakeman, bundler-audit |
| Query checks | Bullet |

The application is created with:

```shell
rails new . --database=postgresql --css=tailwind --javascript=esbuild --skip-solid
```

No Solid Queue, Solid Cache, or Solid Cable. Redis serves the cache and the Sidekiq queue.

## Architecture

```text
Browser (PWA)
  |
  |  HTML, Turbo, Stimulus
  v
Rails 8 monolith -----> PostgreSQL
  |                     (domain data, audit trail, report metadata)
  |
  +----> Redis
  |      (cache, Sidekiq queue)
  |
  +----> Sidekiq worker
         (PDF export, offline data cleanup, Active Storage jobs)
         |
         +----> Active Storage
         |      (resident photos, generated PDFs)
         |
         +----> Chrome headless
                (FerrumPdf rendering)
```

The PWA keeps a round package and an outbox in IndexedDB. It synchronizes through an internal JSON API authenticated by the Devise session and a registered device. Incidents belong to the daily record aggregate, so one mutation and one `lock_version` cover the header and its items.

## Features

- Authenticated access with role-based authorization.
- User profiles separated from Devise authentication fields.
- Resident registry with photo upload.
- Resident list with filters and pagination.
- Daily care round with routine checks, general notes, and diaper count.
- Multiple structured incidents per daily record, with time, severity, and description.
- Save and advance to the next active resident.
- One daily record per resident and date.
- Draft and completed states with an audit trail.
- Monthly history by resident.
- Asynchronous PDF export with authorized download.
- Installable PWA with offline drafts.
- Idempotent synchronization with optimistic locking.
- Manual conflict resolution without last-write-wins.
- Device registration and revocation for offline use.
- Background cleanup for expired devices and old synchronization receipts.

## User Roles

| Capability | Admin | Manager | Nurse | Caregiver |
|---|---:|---:|---:|---:|
| Manage user accounts | Yes | No | No | No |
| Manage residents | Yes | Yes | No | No |
| View residents and history | Yes | Yes | Yes | Yes |
| Create daily records | Yes | Yes | Yes | Yes |
| Edit own draft | Yes | Yes | Yes | Yes |
| Edit another author's draft | Yes | Yes | No | No |
| Change a completed record with justification | Yes | Yes | No | No |
| Export PDF | Yes | Yes | No | No |
| Review audit trail | Yes | Yes | No | No |
| Prepare and use an offline round | Yes | Yes | Yes | Yes |
| Revoke own device | Yes | Yes | Yes | Yes |
| Revoke another user's device | Yes | Yes | No | No |
| Delete a daily record | No | No | No | No |

Authorization is enforced on the server. Hiding a button is not a permission check.

A **Family** account has no staff permissions. It only reads the structured day summary of the residents linked to it (never notes, medication details, other residents or the staff dashboard), and every summary view is written to the access log. Managers create and revoke the links on the resident's Family page, and only while a family communication consent is active.

## Prerequisites

- Ruby matching the future `.ruby-version`.
- Rails 8.
- PostgreSQL.
- Redis.
- Node.js and Yarn.
- Chrome or Chromium for PDF generation.
- Docker and Docker Compose, optional for local services.

Exact Ruby, PostgreSQL, Redis, and Node versions will be pinned in lock files and deployment images once the application is generated.

## Local Setup

The commands below are the target setup. They require the generated Rails application.

### 1. Clone the repository

```shell
git clone <repository-url>
cd app-medienote
```

### 2. Start PostgreSQL and Redis

With Docker:

```shell
docker compose up -d db redis
```

Or use locally installed services:

```shell
pg_ctl start
redis-server
```

### 3. Install dependencies

```shell
bundle install
yarn install
```

### 4. Configure environment

Create a local environment file from the documented variables. Do not commit secrets.

```shell
cp .env.example .env
```

`.env.example` must be added with the application scaffold.

### 5. Prepare the database

```shell
bin/rails db:prepare
```

Use only synthetic seed data:

```shell
bin/rails db:seed
```

### 6. Start the development processes

The intended `Procfile.dev`:

```yaml
web: bin/rails server -p 3000
css: bin/rails tailwindcss:watch
js: yarn build --watch
worker: bundle exec sidekiq -C config/sidekiq.yml
```

Then:

```shell
bin/dev
```

Open `http://localhost:3000`.

## Environment Variables

| Variable | Environment | Required | Purpose |
|---|---|---|---|
| `DATABASE_URL` | All | Yes in deployment | PostgreSQL connection |
| `REDIS_URL` | All | Yes | Redis cache and Sidekiq queue |
| `RAILS_MASTER_KEY` | Production | Yes | Decrypt Rails credentials |
| `RAILS_ENV` | Deployment | Yes | `development`, `test`, or `production` |
| `APP_HOST` | Production | Yes | Host used by URLs and mailers |
| `POSTGRES_USER` | Compose | Local default | Database user |
| `POSTGRES_PASSWORD` | Compose | Local default | Database password |
| `POSTGRES_DB` | Compose | Local default | Development database |
| `WEB_CONCURRENCY` | Production | No | Puma workers |
| `SIDEKIQ_CONCURRENCY` | Production | No | Sidekiq threads |
| `RAILS_LOG_TO_STDOUT` | Containers | No | Container-friendly logs |
| `DATA_RETENTION_ACCESS_LOGS_DAYS` | Production | No | Days before access logs are anonymized (IP and user agent); unset keeps them identified |
| `DATA_RETENTION_AUDITS_DAYS` | Production | No | Days before audits are purged; unset keeps them |
| `DATA_RETENTION_REPORT_EXPORTS_DAYS` | Production | No | Days before finished report exports and their PDFs are purged; unset keeps them |
| `DATA_RETENTION_LEGAL_HOLD` | Production | No | When true, the cleanup job purges nothing (litigation or investigation hold) |
| `DATA_SUBJECT_REQUEST_DEADLINE_DAYS` | Production | No | Legal deadline for LGPD subject requests; unset disables the overdue alert |
| `DPO_EMAIL` | Production | No | Public contact of the institution's DPO, shown on the home page, sign-in and resident privacy page |
| `DPO_PHONE` | Production | No | Optional DPO phone, shown next to the email |
| `DPO_HOURS` | Production | No | Optional DPO service hours, shown with the contact |
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY` | Production | Yes | Encrypts sensitive columns (the TOTP secret); generate the set with `bin/rails db:encryption:init` |
| `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY` | Production | Yes | Same key set as above |
| `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Production | Yes | Same key set as above |

Rules:

- Secrets never enter git, the README, logs, or job arguments.
- Redis stores cache entries and queue data, never the authoritative resident record.
- `REDIS_URL` must point to a private service, not a public Redis instance.
- Use separate databases or key namespaces for development, test, and production where Redis is shared.

## Database

PostgreSQL is the source of truth for residents, daily records, incidents, devices, synchronization receipts, report exports, and audits.

Common commands:

```shell
bin/rails db:create
bin/rails db:migrate
bin/rails db:prepare
bin/rails db:migrate:status
bin/rails dbconsole
```

Schema rules:

- `bigint` primary and foreign keys internally.
- UUID external identifiers: `residents.public_uuid`, `daily_records.client_uuid`, `devices.device_id`, `offline_sync_receipts.client_mutation_id`.
- Enums with more than two values stored as `smallint`.
- Foreign keys and unique indexes declared in the database, not only in models.
- Timestamps stored with time zone.
- No cascading deletion of care records.

## Background Jobs

Sidekiq uses Redis for its queue. Redis is not a business data store.

| Job | Queue | Purpose |
|---|---|---|
| `MonthlyReportPdfJob` | `reports` | Render and attach a monthly PDF |
| `OfflineDataCleanupJob` | `maintenance` | Remove expired devices and old receipts |
| Active Storage jobs | `default` | Analyze and purge attachments |

Start the worker:

```shell
bundle exec sidekiq -C config/sidekiq.yml
```

Job rules:

- Pass record IDs, never records or care content.
- Make jobs idempotent.
- Set explicit retry and discard behavior.
- Never log resident data.
- Protect the Sidekiq dashboard with an `admin`-only constraint.

## Frontend Build

| Command | Purpose |
|---|---|
| `yarn build` | Bundle JavaScript with esbuild |
| `yarn build --watch` | Watch JavaScript during development |
| `bin/rails tailwindcss:build` | Build Tailwind CSS |
| `bin/rails tailwindcss:watch` | Watch Tailwind CSS |

FlyonUI is loaded as a Tailwind plugin. Iconify uses the Tabler icon set. The CSS import paths are relative to `app/assets/tailwind/application.css`.

## Docker and Compose

Docker support is part of the target deployment layout. A `Dockerfile` must be added with the application scaffold.

### Services

| Service | Image | Responsibility |
|---|---|---|
| `db` | PostgreSQL | Primary database |
| `redis` | Redis | Cache and Sidekiq queue |
| `web` | Application image | Rails server |
| `worker` | Application image | Sidekiq and PDF rendering |

Chrome must be installed in the application image used by the worker. PDF generation runs inside the Ruby process, not in a separate browser container.

### Compose example

```yaml
services:
  db:
    image: postgres:17
    environment:
      POSTGRES_USER: medienote
      POSTGRES_PASSWORD: medienote
      POSTGRES_DB: medienote_development
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U medienote -d medienote_development"]
      interval: 5s
      timeout: 5s
      retries: 10

  redis:
    image: redis:7
    command: ["redis-server", "--appendonly", "yes"]
    volumes:
      - redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 5s
      retries: 10

  web:
    build: .
    command: bin/rails server -b 0.0.0.0
    environment: &app_environment
      DATABASE_URL: postgres://medienote:medienote@db:5432/medienote_development
      REDIS_URL: redis://redis:6379/0
      RAILS_ENV: development
    ports:
      - "3000:3000"
    volumes:
      - .:/app
      - storage:/app/storage
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_healthy

  worker:
    build: .
    command: bundle exec sidekiq -C config/sidekiq.yml
    environment: *app_environment
    volumes:
      - .:/app
      - storage:/app/storage
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_healthy

volumes:
  postgres_data:
  redis_data:
  storage:
```

### Commands

```shell
docker compose build
docker compose up -d
docker compose exec web bin/rails db:prepare
docker compose logs -f web worker
```

### Production notes

- Use a managed or private Redis instance.
- Do not expose PostgreSQL or Redis ports publicly.
- Mount durable storage for Active Storage.
- Inject `RAILS_MASTER_KEY` from a secret manager.
- Run migrations before restarting web and worker.
- Back up PostgreSQL and Active Storage, not Redis as business data.

## Testing and Quality

Commands become available after the test setup in T01:

```shell
bundle exec rspec
bundle exec rspec spec/models
bundle exec rspec spec/requests
bundle exec rspec spec/system
bundle exec rubocop
bundle exec brakeman --no-pager
bundle exec bundler-audit check --update
bin/rails zeitwerk:check
```

Quality gates:

- Tests are written before implementation for behavior changes.
- Authorization has request coverage for every role.
- Database constraints are tested, including concurrency where relevant.
- Offline flows are tested in a real browser with an offline mode.
- PDF output has a smoke test with Chrome.
- No N+1 query warnings in changed listings.
- No real resident data in fixtures, screenshots, logs, or reports.

## Offline Mode and PWA

Rails 8 provides a PWA controller, manifest template, service worker template, and icons, but not an offline data layer or synchronization.

MedieNote adds:

- A service worker that caches only the public shell and versioned static assets.
- Network-only handling for authenticated HTML, JSON, photos, PDFs, and synchronization requests.
- IndexedDB stores for the round package, drafts, outbox, and conflicts.
- An explicit online preparation step before the round.
- Synchronization on reconnect, resume, reopen, or manual action while the PWA is open.
- Optional Background Sync only as an enhancement.
- Idempotent mutations with client UUIDs.
- Optimistic locking and manual conflict resolution.

The browser cannot guarantee synchronization while the PWA is closed. Offline data is exposed to anyone with access to the browser profile, so managed devices, disk encryption, screen locks, and short local retention are required.

## Data, Privacy, and Security

This system handles personal and care-related data about older adults.

- Use only synthetic data outside a protected production environment.
- Serve the application over HTTPS.
- Filter names, notes, incident descriptions, phone numbers, passwords, and tokens from logs.
- Store files in durable, access-controlled storage.
- Serve photos and PDFs through authorized controllers, not public blob URLs.
- Do not store care data in `localStorage` or `sessionStorage`.
- Keep Redis free of resident records.
- Restrict offline use to managed devices.
- Enable two-factor authentication (TOTP) under Security in the profile menu; once enabled, every new sign-in asks for a code (or a single-use recovery code). The secret is encrypted with ActiveRecord Encryption (`ACTIVE_RECORD_ENCRYPTION_*`), and the database and backups must still be encrypted at rest.
- Do not treat this documentation as a legal certification of LGPD or healthcare compliance.

### LGPD roles and legal basis

- The **contracting care institution is the controller** and must appoint its own DPO (encarregado) and publish the contact channel (`DPO_EMAIL` shows it on the privacy page). Whoever hosts or operates the system on its behalf acts as operator/subprocessor.
- Care records rely on health protection and legal obligation; **consent is only used for accessory purposes** (photo, family communication, research).
- Consent is recorded on the resident's Privacy page. The **legal guardian grants it for the resident**; the resident grants it when capable. The evidence field records who signed and any capacity assessment. Consent can be revoked and its history is kept.
- Using a resident's photo requires recorded consent. The application blocks a new photo unless a photo consent is active; consent is recorded on the resident's Privacy page.
- Handing data to the family is a **courtesy, not a direct export**: it happens only through a recorded data subject request, handled and authorized by a manager.
- The **family portal** is opt-in per resident: a manager links a family account only with an active family communication consent. The family sees a structured summary (completed rounds, medication counts, low severity incidents), never clinical notes. Every view is logged, and the link is revoked immediately when the resident leaves the active status (death or discharge).
- An **access request** can generate a complete JSON export of the resident's data from the Privacy page. Each export is recorded in the access log.

### Retention

Retention is a declared policy, not a hardcoded legal guess:

| Data | Default | Configuration |
|---|---|---|
| Care records, addenda, incidents | kept | no purge job |
| Audits | kept | `DATA_RETENTION_AUDITS_DAYS` |
| Access logs | kept, IP and user agent anonymized after retention | `DATA_RETENTION_ACCESS_LOGS_DAYS` |
| Finished report exports and PDFs | kept | `DATA_RETENTION_REPORT_EXPORTS_DAYS` |
| Offline sync receipts, expired or revoked devices | 90 days | `OfflineDataCleanupJob::RETENTION` |

`DataRetentionCleanupJob` runs daily and purges only when the variables are set. Care records are never purged automatically. Subject request deadlines come from `DATA_SUBJECT_REQUEST_DEADLINE_DAYS`; without it, no overdue alert is shown.

Set `DATA_RETENTION_LEGAL_HOLD=true` to freeze every purge during litigation or an investigation. `bin/rails retention:report` prints the current configuration and how many records each candidate period would affect, without changing anything.

### Subprocessors

Before production, list every external service that processes personal data. The deployment layout in this repository uses:

| Service | Provider | Country | Data | DPA | Notes |
|---|---|---|---|---|---|
| Hosting and servers | the institution's infrastructure | to confirm | everything | pending | Kamal deployment target |
| PostgreSQL | the institution's database service | to confirm | care data | pending | primary database |
| Redis | the institution's Redis service | to confirm | cache and queues | pending | never resident records |
| File storage | persistent volume on the app server | to confirm | photos, PDFs | pending | Active Storage `:local` |
| SMTP/e-mail | not configured | to confirm | notifications | pending | configure before enabling mail |
| Backups | to be defined by the institution | to confirm | database and files | pending | same retention policy |

Replace each row with the real provider before going live. No third-party SaaS is configured in this repository.

### Incident response

1. Contain: revoke compromised credentials, isolate the device or server, disable affected accounts.
2. Assess: which data, how many subjects, whether there is relevant risk, and what must be preserved.
3. Record: discovery time, systems, timeline and decisions in an incident log - never the care content itself.
4. Notify: the institution's DPO decides with legal counsel. ANPD and the affected subjects are notified when there is relevant risk, within the legal deadline (ANPD currently sets three business days).
5. Remediate: fix the cause, rotate secrets, review audit logs.
6. Review: update this runbook and the risk assessment.

### DPIA

Before using real resident data, the institution must complete a DPIA covering legal basis, necessity and proportionality, safeguards, retention, subject rights and incident response. This documentation does not replace it.

## Deployment

Target topology:

- Rails web process.
- Sidekiq worker process.
- PostgreSQL.
- Redis.
- Chrome headless.
- Persistent Active Storage volume.
- HTTPS reverse proxy.

Deployment steps:

1. Build assets.
2. Set secrets and environment variables.
3. Run database migrations.
4. Restart web and worker processes.
5. Verify login, daily round, offline sync, and PDF export.
6. Confirm Sidekiq queues are draining.
7. Keep a tested rollback path for the application version.

Backups must include PostgreSQL and Active Storage files. Restore must be tested before the pilot.

## Roadmap

| Phase | Task | Outcome |
|---|---|---|
| 0 | T00 | Validate product decisions |
| 1 | T01 | Create the Rails application and quality baseline |
| 2 | T02 | Authentication, profiles, and authorization |
| 3 | T03 | Residents, photos, and listings |
| 4 | T04 | Daily records and the care round |
| 5 | T05 | Monthly history |
| 6 | T06 | Audit trail and data protection |
| 7 | T07 | Landing page, I18n, and accessibility |
| 8 | T08 | PWA, IndexedDB, and device registration |
| 9 | T09 | Round package and idempotent synchronization |
| 10 | T10 | Sidekiq, PDF export, and maintenance |
| 11 | T11 | Release and operational verification |

## Contributing

1. Read the relevant document before changing behavior.
2. Classify the change as MVP, backlog, or a new architectural decision.
3. Write or update the test first.
4. Implement the smallest complete change.
5. Run the affected specs and the quality commands.
6. Update affected documentation.
7. Review the diff for permissions, data exposure, migrations, and N+1 queries.
8. Use a Conventional Commit such as `feat: add daily records` or `test: cover offline conflict`.

Never commit secrets, real resident data, coverage output, or generated local offline databases.

## License

No license has been specified for this project. All rights are reserved by the project owner until a license is added.
