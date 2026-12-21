# lex-agentic-defense

Domain consolidation gem for cognitive defense, immunity, and error management. Bundles 15 sub-modules into one loadable unit under `Legion::Extensions::Agentic::Defense`.

## Overview

**Gem**: `lex-agentic-defense`
**Version**: 0.1.13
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
| `Defense::Extinction` | Four-level containment ladder with authority-gated escalation |
| `Defense::Avalanche` | Cascading cognitive failure detection |
| `Defense::Whirlpool` | Circular/recursive thought pattern detection |

## Actors

11 interval-based actors handle autonomous background processing:

- `Defense::Bias::Actor::Update` — every 60s, updates bias calibration
- `Defense::Confabulation::Actor::Decay` — every 300s, decays unverified claims
- `Defense::Dissonance::Actor::Update` — every 300s, updates dissonance model
- `Defense::EpistemicVigilance::Actor::Update` — every 300s, updates vigilance baseline
- `Defense::ErrorMonitoring::Actor::Tick` — every 15s, runs error monitoring tick
- `Defense::Erosion::Actor::Weather` — every 600s, weathers belief formations
- `Defense::Extinction::Actor::ProtocolMonitor` — every 300s by default, monitors containment protocol state
- `Defense::ImmuneResponse::Actor::Decay` — every 300s, decays immune responses
- `Defense::Immunology::Actor::Decay` — every 300s, decays immunological resistance
- `Defense::Phantom::Actor::Decay` — every 300s, decays phantom states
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

## Settings

Standalone and hosted calls read `extensions.agentic.defense`. Defense registers its [defaults](lib/legion/extensions/agentic/defense/settings.rb) when loaded. Partial overrides and configuration reloads retain the other defaults.

```json
{
  "extensions": {
    "agentic": {
      "defense": {
        "conversation_boundary": {
          "text_bytes": 8192,
          "result_bytes": 32768,
          "label_bytes": 256,
          "max_structured_rows": 1
        },
        "extinction": {
          "history_limit": 500,
          "stale_after_seconds": 86400,
          "monitor_interval_seconds": 300
        }
      }
    }
  }
}
```

Conversation byte settings accept positive integers up to their defaults. At the default, callers retain their explicit `max_bytes:` budgets, including 320-byte preference labels. Lowering a setting caps explicit budgets too. Privatecore always enforces its own configured limit and 65,536-byte ceiling. Set `max_structured_rows` to zero to reject even one key-value or tabular row in a human turn. Invalid conversation settings reject the text.

The containment monitor checks for stale escalation after 86,400 seconds by default. Set `stale_after_seconds` to 1–86,400 and `monitor_interval_seconds` to 1–300 to alert or check sooner. The alert threshold is read at each check and the interval when the actor is scheduled. The event still reports elapsed hours.

`history_limit` accepts 3–500 records. Three records preserve the latest escalation even after stepping down from level 3 to 2 to 1. The protocol validates an entire stored snapshot on load and trims history on the next authorized transition. Invalid containment settings use the corresponding defaults. No setting changes escalation authority, reversibility or the stored revision format.

## Installation

```ruby
gem 'lex-agentic-defense'
```

Version 0.1.13 requires Ruby 3.4 or newer, `legion-data` 1.11.12 or newer and `lex-privatecore` 0.2.2 or newer.

## Development

```bash
bundle install
mkdir -p tmp
bundle exec rspec --format json --out tmp/rspec_results.json --format progress --out tmp/rspec_progress.txt
bundle exec rubocop -A
```

## License

MIT
