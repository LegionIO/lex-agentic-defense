# lex-agentic-defense

Domain consolidation gem for cognitive defense, immunity, and error management. Bundles 15 sub-modules into one loadable unit under `Legion::Extensions::Agentic::Defense`.

## Overview

**Gem**: `lex-agentic-defense`
**Version**: 0.1.16
**Namespace**: `Legion::Extensions::Agentic::Defense`

## Sub-Modules

| Sub-Module | Purpose |
|---|---|
| `Defense::ImmuneResponse` | Reactive immune memory — antigen/antibody matching, vaccination, immunity decay |
| `Defense::Immunology` | Proactive threat detection and resistance building |
| `Defense::Erosion` | Gradual degradation of outdated beliefs |
| `Defense::Friction` | Resistance to undesired belief or behavior change |
| `Defense::Quicksand` | Entrapment patterns — stuck states |
| `Defense::Quicksilver` | Rapid adaptive response to threats |
| `Defense::Phantom` | Phantom cognitive states — residual patterns after removal |
| `Defense::EpistemicVigilance` | Critical evaluation of incoming information, deception detection |
| `Defense::Bias` | Cognitive bias catalog and de-biasing strategies |
| `Defense::Confabulation` | False memory generation detection and claim decay |
| `Defense::Dissonance` | Cognitive dissonance detection and reduction |
| `Defense::ErrorMonitoring` | ACC error monitoring — anterior cingulate analog |
| `Defense::Extinction` | Normal operation at level 0 and four authority-gated escalation levels |
| `Defense::Avalanche` | Cascading cognitive failure detection |
| `Defense::Whirlpool` | Circular/recursive thought pattern detection |

## Actors

Defense schedules 11 background actors. The intervals below are defaults. Configure positive, finite seconds under `extensions.agentic.defense` before scheduling the actors. The containment monitor has its own bounds.

- `Defense::Bias::Actor::Update` — every 60s, updates bias calibration
- `Defense::Confabulation::Actor::Decay` — every 300s, decays unverified claims
- `Defense::Dissonance::Actor::Update` — every 300s, updates dissonance model
- `Defense::EpistemicVigilance::Actor::Update` — every 300s, updates vigilance baseline
- `Defense::ErrorMonitoring::Actor::Tick` — every 15s, runs error monitoring tick
- `Defense::Erosion::Actor::Weather` — every 600s, weathers belief formations
- `Defense::Extinction::Actor::ProtocolMonitor` — every 300s by default, monitors containment protocol state
- `Defense::ImmuneResponse::Actor::Decay` — every 300s, decays immune responses
- `Defense::Immunology::Actor::Decay` — every 300s by default, decays immunological resistance
- `Defense::Phantom::Actor::Decay` — every 300s by default, decays phantom states
- `Defense::Whirlpool::Actor::Tick` — every 60s, ticks whirlpool detection

## Containment

`Legion::Extensions::Agentic::Defense::Extinction` checks the supplied authority against the current level for de-escalation and the requested level for escalation. The caller must authenticate that authority. Level 4 is **irreversible**.

An `escalated: true` result means the protocol accepted the transition. Check `effects` for the outcome of mesh isolation and, at level 4, erasure, worker termination and Apollo propagation. A requested operation still needs confirmation from its provider. Privatecore 0.2.2 provides text screening and has no built-in `erase_all` operation. Without a host supplying that operation, the result includes `erasure: :unavailable`.

The local `extinction_state` row is installation-wide. Run the registered local migrations before enabling durable containment. `Legion::Data::Model::Local::Extinction::State` reads and writes through the active SQLite connection. The `revision` column changes on each successful write, including a temporary restriction followed by a return to the original level. A stale writer must reload the latest state before retrying an authorized change. Status and monitoring refresh from the store so they observe transitions made by other clients.

## Conversational evidence

```ruby
require 'legion/extensions/agentic/defense/epistemic_vigilance'

Legion::Extensions::Agentic::Defense::EpistemicVigilance.eligible_text?(text: 'Explique les compromis avec un exemple.')
Legion::Extensions::Agentic::Defense::EpistemicVigilance.safe_label?(text: 'Analyse des compromis')
Legion::Extensions::Agentic::Defense::EpistemicVigilance.eligible_result?(text: 'E = mc²')
```

| Check | Default byte limit | Intended use |
|---|---:|---|
| `eligible_text?` | 8,192 | Human turns screened for role wrappers, quoted material and common structured dumps |
| `safe_label?` | 256 | Short, single-line text used for recall and display |
| `eligible_result?` | 32,768 | Drafts that may include source code, tables and mathematical notation |

Each check returns a boolean and scans the entire value locally. Credential and identifier checks apply in every mode. The results are heuristic. They cannot establish who authored a passage or detect every unsafe instruction. Bind evidence to an authenticated owner and source before use. A successful check grants no permission to invoke a tool or perform an action.

For queued work, capture `Legion::Extensions::Agentic::Defense::EpistemicVigilance.conversation_revision` when screening the text. Compare it again before sending the request and accepting the result. Discard stale work if it changes. This process-local integer reflects the current `conversation_boundary` and Privatecore `private_text` settings. Compare it only within the same process.

## Operational logging

Defense uses `Legion::Logging` and the host's current log level. At `debug`, look for the actor's runner and interval, the text admission decision and the capacity or threshold a helper checked. At `info`, use the complete claim, transition or response ID to follow a state change. A `warn` identifies a refused operation, invalid input or failed effect.

For example, `action=screened_text` gives the reason for rejecting a control instruction without copying the conversation. A containment level can be accepted even when an external effect fails. Check the effect result alongside the escalation message.

## Settings

Standalone and hosted calls read `extensions.agentic.defense`. Defense registers its [defaults](lib/legion/extensions/agentic/defense/settings.rb) when loaded. Partial overrides and configuration reloads retain the other defaults.

```json
{
  "extensions": {
    "agentic": {
      "defense": {
        "bias": { "update_interval_seconds": 60 },
        "confabulation": { "decay_interval_seconds": 300, "max_age_seconds": 3600 },
        "dissonance": { "update_interval_seconds": 300 },
        "epistemic_vigilance": { "update_interval_seconds": 300 },
        "erosion": { "weather_interval_seconds": 600 },
        "error_monitoring": { "tick_interval_seconds": 15 },
        "immune_response": { "decay_interval_seconds": 300 },
        "whirlpool": { "tick_interval_seconds": 60 },
        "conversation_boundary": {
          "text_bytes": 8192,
          "result_bytes": 32768,
          "label_bytes": 256,
          "max_structured_rows": 1
        },
        "extinction": {
          "history_limit": 500,
          "stale_after_seconds": 86400,
          "monitor_interval_seconds": 300,
          "monitor_on_start": false
        },
        "immunology": {
          "initial_resistance": 0.5,
          "resistance_boost": 0.1,
          "resistance_decay": 0.02,
          "initial_threat_level": 0.5,
          "initial_antibody_strength": 0.5,
          "antibody_threshold": 0.3,
          "antibody_reduction": 0.2,
          "exposure_reduction": 0.05,
          "escalation_step": 0.1,
          "resistance_weight": 0.6,
          "antibody_strength_weight": 0.5,
          "threat_thresholds": { "critical": 0.8, "severe": 0.6, "moderate": 0.4, "low": 0.2 },
          "immunity_thresholds": { "immune": 0.8, "resistant": 0.6, "normal": 0.4, "vulnerable": 0.2 },
          "max_threats": 500,
          "max_antibodies": 200,
          "history_limit": 10,
          "decay_interval_seconds": 300,
          "decay_on_start": false
        },
        "phantom": {
          "max_phantoms": 100,
          "initial_intensity": 0.8,
          "intensity_decay": 0.05,
          "min_intensity": 0.01,
          "state_thresholds": { "acute": 0.6, "adapting": 0.3 },
          "adapt_decay_multiplier": 2.5,
          "trigger_history_limit": 50,
          "trigger_boost": 0.05,
          "max_trigger_boost": 0.1,
          "temporal_window_seconds": 60,
          "habitual_after": 10,
          "report_limit": 5,
          "decay_interval_seconds": 300,
          "decay_on_start": false
        }
      }
    }
  }
}
```

Conversation byte settings accept positive integers up to their defaults. At the default, callers retain their explicit `max_bytes:` budgets, including 320-byte preference labels. Lowering a setting caps explicit budgets too. Privatecore always enforces its own configured limit and 65,536-byte ceiling. Set `max_structured_rows` to zero to reject even one key-value or tabular row in a human turn. Invalid conversation settings reject the text.

The claim cleanup timer runs every 300 seconds by default. Each sweep reads `confabulation.max_age_seconds` and removes only unverified claims older than that age. The default is 3,600 seconds. Set a positive finite duration, or pass `max_age_seconds:` directly to `decay_claims` to override it for one call.

The containment monitor checks for stale escalation after 86,400 seconds by default. Set `stale_after_seconds` to 1–86,400 and `monitor_interval_seconds` to 1–300 to alert or check sooner. Enable `monitor_on_start` for an immediate first check. The alert threshold is read at each check and the interval when the actor is scheduled. The event still reports elapsed hours.

`extinction.history_limit` accepts 3–500 records. Three records preserve the latest escalation even after stepping down from level 3 to 2 to 1. The protocol validates an entire stored snapshot on load and trims history on the next authorized transition. Invalid containment settings use the corresponding defaults. No setting changes escalation authority, reversibility or the stored revision format.

### Immunology and Phantom

Initial values apply when an engine or record is created. Existing records use the current rates and thresholds on subsequent operations. Each decay actor reads its positive `decay_interval_seconds` and boolean `decay_on_start` when scheduled.

- **Immunology** combines resistance and antibody coverage using `resistance_weight`. Within coverage, `antibody_strength_weight` controls the share attributed to average strength. The remaining share measures tactic coverage. Weights range from 0 to 1. Lowering a storage cap evicts older threats or weaker antibodies on the next insertion. Zero disables retention for that collection. `history_limit` controls how many threats a query returns by default.
- **Phantom** rejects new registrations at `max_phantoms` and keeps existing entries. `trigger_history_limit` bounds each limb’s recent signals. Zero retains none. A matching capability name takes priority over the temporal window and habitual trigger count. `report_limit` controls the default ranking length.

## Installation

```ruby
gem 'lex-agentic-defense'
```

Version 0.1.17 requires Ruby 3.4 or newer, `legion-data` 1.11.12 or newer and `lex-privatecore` 0.2.2 or newer.

## Development

Development and CI resolve published dependencies from RubyGems, including Privatecore text screening. No companion checkout is required. Ruby 4.1 preview builds compile SQLite from source for its preview ABI; stable Ruby versions keep normal platform selection.

```bash
bundle install
mkdir -p tmp
bundle exec rspec --format json --out tmp/rspec_results.json --format progress --out tmp/rspec_progress.txt
bundle exec rubocop -A
```

## License

MIT
