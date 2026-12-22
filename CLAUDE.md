# lex-agentic-defense

The 15 modules under `Legion::Extensions::Agentic::Defense` handle cognitive defense, immunity and error monitoring. See [the gemspec](lex-agentic-defense.gemspec) for dependency versions and [the README](README.md) for installation and verification.

## Sub-Modules

| Sub-Module | Purpose | Runner Methods |
|---|---|---|
| `ImmuneResponse` | Reactive antigen and antibody matching | `register_antigen`, `encounter_antigen`, `create_antibody`, `vaccinate`, `escalate_threat`, `de_escalate_threat`, `immunity_for`, `decay_all`, `critical_antigens`, `memory_cells`, `most_threatening`, `strongest_antibodies`, `immune_report`, `immune_status` |
| `Immunology` | Proactive threat detection and resistance building | `detect_threat`, `inoculate`, `decay_all`, `immune_status` |
| `Erosion` | Gradual degradation of outdated beliefs | `weather_all`, `erode`, `erosion_report` |
| `Friction` | Resistance to undesired belief or behavior change | `set_friction`, `attempt_transition`, `friction_report` |
| `Quicksand` | Entrapment patterns — stuck states | `create_pit`, `attempt_escape`, `quicksand_status` |
| `Quicksilver` | Rapid adaptive response to threats | `create_droplet`, `quicksilver_status` |
| `Phantom` | Phantom cognitive states — residual patterns after removal | `decay_all`, `phantom_status` |
| `EpistemicVigilance` | Critical evaluation of incoming information, deception detection | `update_epistemic_vigilance`, `assess_epistemic_claim`, `source_reliability_report` |
| `Bias` | Cognitive bias catalog and de-biasing strategies | `update_bias`, `check_for_bias`, `bias_report` |
| `Confabulation` | False memory generation detection and claim decay | `register_claim`, `verify_claim`, `flag_confabulation`, `confabulation_report`, `high_risk_claims`, `confabulation_status`, `decay_claims` |
| `Dissonance` | Cognitive dissonance detection and reduction | `update_dissonance`, `add_belief`, `dissonance_status` |
| `ErrorMonitoring` | Error reports and monitoring state | `update_error_monitoring`, `report_error`, `monitoring_state`, `error_monitoring_stats` |
| `Extinction` | Normal operation at level 0 and four authority-gated escalation levels | `escalate`, `deescalate`, `extinction_status`, `monitor_protocol`, `check_reversibility` |
| `Avalanche` | Cascading cognitive failure detection | `trigger`, `terrain_status` |
| `Whirlpool` | Circular/recursive thought pattern detection | `tick_all`, `vortex_report` |

## Actors

These nested timers use `Legion::Extensions::Actors::Every`. Bind the actors explicitly in hosts that only discover top-level actor files.

| Actor | Default interval | Target Method |
|---|---|---|
| `Legion::Extensions::Agentic::Defense::Bias::Actor::Update` | 60s | `update_bias` |
| `Legion::Extensions::Agentic::Defense::Confabulation::Actor::Decay` | 300s | `decay_claims` |
| `Legion::Extensions::Agentic::Defense::Dissonance::Actor::Update` | 300s | `update_dissonance` |
| `Legion::Extensions::Agentic::Defense::EpistemicVigilance::Actor::Update` | 300s | `update_epistemic_vigilance` |
| `Legion::Extensions::Agentic::Defense::ErrorMonitoring::Actor::Tick` | 15s | `update_error_monitoring` |
| `Legion::Extensions::Agentic::Defense::Erosion::Actor::Weather` | 600s | `weather_all` |
| `Legion::Extensions::Agentic::Defense::Extinction::Actor::ProtocolMonitor` | 300s | `monitor_protocol` |
| `Legion::Extensions::Agentic::Defense::ImmuneResponse::Actor::Decay` | 300s | `decay_all` |
| `Legion::Extensions::Agentic::Defense::Immunology::Actor::Decay` | 300s | `decay_all` |
| `Legion::Extensions::Agentic::Defense::Phantom::Actor::Decay` | 300s | `decay_all` |
| `Legion::Extensions::Agentic::Defense::Whirlpool::Actor::Tick` | 60s | `tick_all` |

## Key Architecture Notes

- ImmuneResponse matches antigens against antibodies on encounter. Immunology builds resistance before the next encounter. The `immunology` and `phantom` sections each define `decay_interval_seconds` and `decay_on_start`.
- [Settings](lib/legion/extensions/agentic/defense/settings.rb) live under `extensions.agentic.defense`. Use `conversation_boundary` to tighten the local text, label, result and row limits. Passing screening grants no execution or data access rights.
- Extinction uses five states. Level 0 is normal operation. Levels 1 through 4 require the authority declared in [levels.rb](lib/legion/extensions/agentic/defense/extinction/helpers/levels.rb). Authenticate the caller before passing authority. Level 4 is irreversible.
- A successful transition reports `escalated: true`. Inspect `effects` separately for mesh isolation, erasure, worker termination and Apollo propagation. Privatecore 0.2.2 has no built-in `erase_all` operation. An unavailable provider can leave an effect unconfirmed.
- Run the registered [local migrations](lib/legion/extensions/agentic/defense/extinction/local_migrations) before using durable state. `Legion::Data::Model::Local::Extinction::State` tracks the installation-wide revision. Reload after a stale write and recheck authorization before retrying.
- The monitor checks a nonzero level every 300 seconds by default. The default stale threshold is 24 hours. Configure `extinction.monitor_interval_seconds`, `extinction.monitor_on_start` and `extinction.stale_after_seconds` to change scheduling and the `extinction.stale_escalation` alert.
