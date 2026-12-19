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
- `Defense::Extinction::Actor::ProtocolMonitor` — every 300s, monitors containment protocol state
- `Defense::ImmuneResponse::Actor::Decay` — every 300s, decays immune responses
- `Defense::Immunology::Actor::Decay` — every 300s, decays immunological resistance
- `Defense::Phantom::Actor::Decay` — every 300s, decays phantom states
- `Defense::Whirlpool::Actor::Tick` — every 60s, ticks whirlpool detection

## Safety Note

`Defense::Extinction` level 4 is **irreversible** and triggers cryptographic erasure. Level escalation requires authority-gated governance approval.

The local `extinction_state` row is installation-wide. Run the registered local migrations before enabling durable containment. The `revision` column changes on each successful write, including a temporary restriction followed by a return to the original level. A stale writer must reload the latest state before retrying an authorized change.

### Conversational evidence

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

Pass `max_bytes:` to set a limit within Privatecore's 65,536-byte ceiling. Each check returns a boolean and scans the entire value locally. Credential and identifier checks apply in every mode. The results are heuristic. They cannot establish who authored a passage or detect every unsafe instruction. Bind evidence to an authenticated owner and source before use. A successful check grants no permission to invoke a tool or perform an action.

## Installation

```ruby
gem 'lex-agentic-defense'
```

## Development

```bash
bundle install
bundle exec rspec
bundle exec rubocop
```

## License

MIT
