# Changelog

## [0.1.17] - 2026-12-30

### Changed
- Build SQLite from source only for Ruby 4.1 preview development and CI, preserving stable Ruby dependency selection and exercising the full persistence suite against the preview ABI.
- Qualify CI and security checks against published dependencies, including Privatecore 0.2.5, and remove obsolete sibling-checkout overrides from development setup.

## [0.1.16] - 2026-12-26

### Fixed
- Qualify Defense capacity constants, validate malformed settings roots before component lookup, avoid duplicate Phantom capacity warnings and exercise native logging through the real logger and exception publisher.

## [0.1.15] - 2026-12-24

### Added
- Configure `confabulation.max_age_seconds` separately from the cleanup schedule. Keep the one-hour default, explicit per-call overrides and verified claims. Invalid configured ages stop cleanup before any removal.

## [0.1.14] - 2026-12-22

### Added
- Configure the eight remaining Defense maintenance intervals in `extensions.agentic.defense`. Each timer accepts positive finite seconds and retains its previous default and dispatch behavior.
- Let queued readers detect changes to Defense and Privatecore screening settings with `EpistemicVigilance.conversation_revision`.
- Trace actor schedules, text admission decisions, capacity checks and state changes through the framework logger in standalone and hosted Defense.
- Report containment refusals, unavailable effects and invalid inputs at warning level. Keep native object IDs in successful outcomes and exclude screened text from admission messages.

## [0.1.13] - 2026-12-18

### Dependencies
- Require `legion-data` 1.11.12 or later for the connection-scoped Extinction model.
- Require `legion-logging` 1.5.0 or later for native exception reporting in standalone and hosted use.
- Require `legion-settings` 1.4.5 or later for registered Defense defaults, partial configuration and reloads.

### Added
- Add local text admission checks under EpistemicVigilance for conversational observations, multilingual labels and generated drafts. These use the non-networked Privatecore 0.2.2 scanner and grant no permissions.
- Read `extensions.agentic.defense.conversation_boundary` to tighten text, draft and label budgets and the structured-row limit. Keep existing caller budgets at the defaults.
- Configure containment history retention, stale-alert delay and monitor interval under `extensions.agentic.defense.extinction`. Preserve existing snapshot validation and authority checks.
- Read Immunology and Phantom capacities, initial values, decay rates, scoring weights, thresholds and query limits from `extensions.agentic.defense`. Preserve explicit zero values and per-call overrides.
- Configure the two decay timers independently with `decay_interval_seconds` and `decay_on_start`. The containment monitor accepts `monitor_on_start` for immediate status checks.

### Fixed
- Register Defense defaults once for hosted and standalone use. Allow the full extension to load without a running LegionIO host.
- Count mixed key-value and tabular lines together against the conversation row limit, counting each line once.
- Route Extinction 0.1.1 storage through `Legion::Data::Model::Local::Extinction::State`. Register the migrations for direct clients and check the stored revision after each write.
- Refresh monitor status and alert timestamps together when another client changes the installation-wide state.
- Protect authority and reversibility metadata from mutation. Report unavailable or failed escalation effects separately from the accepted containment level.
- Connect containment state to the existing local database helper, increment a durable revision on writes and refuse stale overwrites. Preserve the installed integer-only de-escalation guard.
- Reject malformed local history without logging private fields and report storage failures through the framework. The protocol state helper accepts `level:` and `target_level:` keywords.
- Restore the previously excluded in-memory SQLite persistence suite with scoped fixtures and the registered migration path.

## [0.1.12] - 2026-10-29
### Fixed
- Reject negative, fractional, missing, and nonnumeric extinction de-escalation targets without releasing containment or mutating protocol history.

## [0.1.11] - 2026-06-01
### Fixed
- Extinction sub-module `VERSION` corrected from `0.2.0` to `0.1.0` — aligns with sibling sub-modules.
- `ProtocolState#load_from_local` no longer uses `.max()` to reconcile in-memory vs. DB level, preventing silent reversion of de-escalation on restart.
- `ProtocolState#save_to_local` now uses an atomic upsert (update-then-insert-if-zero) instead of a check-then-act pattern, eliminating a race condition.
- `ProtocolState#parse_history` now logs errors instead of silently returning an empty array.

## [0.1.10] - 2026-05-07
### Fixed
- Extinction protocol authority checks now accept string authorities from JSON/API callers.
- Extinction state persistence failures are logged and return false below level 4, while level 4 erasure state failures raise instead of being swallowed.
- Level 4 Apollo erasure propagation now prefers the Apollo client when available.

## [0.1.9] - 2026-04-22
### Fixed
- Confabulation decay actor now calls `decay_claims` instead of read-only `confabulation_report`; added `decay_claims` method to age out stale unverified claims
- Extinction `rescue nil` blocks replaced with `rescue StandardError => e` + `log.error`
### Added
- 6 new maintenance actors: ImmuneResponse::Decay (300s), Immunology::Decay (300s), Erosion::Weather (600s), Whirlpool::Tick (60s), Dissonance::Update (300s), Phantom::Decay (300s)

## [0.1.8] - 2026-04-15
### Changed
- Set `mcp_tools?`, `mcp_tools_deferred?`, and `transport_required?` to `false` — internal cognitive pipeline extension

## [0.1.7] - 2026-03-30

### Changed
- update to rubocop-legion 0.1.7, resolve all offenses

## [0.1.6] - 2026-03-26

### Changed
- fix remote_invocable? to use class method for local dispatch

## [0.1.5] - 2026-03-22

### Changed
- Add 7 runtime sub-gem dependencies to gemspec: legion-cache, legion-crypt, legion-data, legion-json, legion-logging, legion-settings, legion-transport
- Update spec_helper to require real sub-gem helpers and build Helpers::Lex from them (replaces inline stubs)
- Bump rubocop dev dependency to ~> 1.75

## [0.1.3] - 2026-03-21

### Added
- Right-to-erasure propagation from extinction level 4 to Apollo knowledge store
- Apollo erasure wired in enforce_escalation_effects (delete non-confirmed, redact confirmed)

### Changed
- enforce_escalation_effects restructured: DigitalWorker termination uses if-block instead of early return

## [0.1.2] - 2026-03-18

### Changed
- Enforce ANTIGEN_TYPES at ImmuneResponse::ImmuneEngine method boundaries: `register_antigen` and `create_antibody` return nil for invalid antigen_type values (v0.1.1)
- Enforce MANIPULATION_TACTICS at Immunology::ImmuneEngine method boundaries: `detect_threat` and `create_antibody` return nil for invalid tactic values (v0.1.1)
- Added 8 new enum validation specs (2 per enforced constant)

## [0.1.1] - 2026-03-18

### Changed
- Enforce STATE_TYPES at FrictionEngine method boundaries: `set_current_state`, `set_friction`, `get_friction`, `attempt_transition`, `force_transition` return nil for invalid state values
- Enforce CLAIM_VERDICTS at VigilanceEngine#adjudicate_claim: returns nil for invalid verdict values
- Updated specs to use valid STATE_TYPES values; added 8 new enum validation specs

## [0.1.0] - 2026-03-18

### Added
- Initial release as domain consolidation gem
- Consolidated source extensions into unified domain gem under `Legion::Extensions::Agentic::<Domain>`
- All sub-modules loaded from single entry point
- Full spec suite with zero failures
- RuboCop compliance across all files
