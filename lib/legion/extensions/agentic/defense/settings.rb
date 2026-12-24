# frozen_string_literal: true

require 'legion/settings'

module Legion
  module Extensions
    module Agentic
      module Defense
        extend Legion::Settings::Helper

        # These are fixed safety bounds. Deployments can tighten the limits.
        CONVERSATION_RANGES = {
          text_bytes:          (1..8192),
          result_bytes:        (1..32_768),
          label_bytes:         (1..256),
          max_structured_rows: (0..1)
        }.freeze

        # Containment must retain the last escalation through two partial
        # de-escalations and must never exceed these operational bounds.
        HISTORY_RANGE = (3..500)
        STALE_SECONDS_RANGE = (1..86_400)
        INTERVAL_SECONDS_RANGE = (1..300)

        def self.default_settings(**)
          {
            conversation_boundary: CONVERSATION_RANGES.transform_values(&:end),
            bias: { update_interval_seconds: 60 }, dissonance: { update_interval_seconds: 300 },
            confabulation: { decay_interval_seconds: 300, max_age_seconds: 3600 }, immune_response: { decay_interval_seconds: 300 },
            epistemic_vigilance: { update_interval_seconds: 300 }, erosion: { weather_interval_seconds: 600 },
            error_monitoring: { tick_interval_seconds: 15 }, whirlpool: { tick_interval_seconds: 60 },
            extinction:            {
              history_limit:            HISTORY_RANGE.end,
              stale_after_seconds:      STALE_SECONDS_RANGE.end,
              monitor_interval_seconds: INTERVAL_SECONDS_RANGE.end,
              monitor_on_start:         false
            },
            immunology:            {
              initial_resistance:        0.5,
              resistance_boost:          0.1,
              resistance_decay:          0.02,
              initial_threat_level:      0.5,
              initial_antibody_strength: 0.5,
              antibody_threshold:        0.3,
              antibody_reduction:        0.2,
              exposure_reduction:        0.05,
              escalation_step:           0.1,
              resistance_weight:         0.6,
              antibody_strength_weight:  0.5,
              threat_thresholds:         { critical: 0.8, severe: 0.6, moderate: 0.4, low: 0.2 },
              immunity_thresholds:       { immune: 0.8, resistant: 0.6, normal: 0.4, vulnerable: 0.2 },
              max_threats:               500,
              max_antibodies:            200,
              history_limit:             10,
              decay_interval_seconds:    300,
              decay_on_start:            false
            },
            phantom:               {
              max_phantoms:            100,
              initial_intensity:       0.8,
              intensity_decay:         0.05,
              min_intensity:           0.01,
              state_thresholds:        { acute: 0.6, adapting: 0.3 },
              adapt_decay_multiplier:  2.5,
              trigger_history_limit:   50,
              trigger_boost:           0.05,
              max_trigger_boost:       0.1,
              temporal_window_seconds: 60,
              habitual_after:          10,
              report_limit:            5,
              decay_interval_seconds:  300,
              decay_on_start:          false
            }
          }
        end
      end
    end
  end
end

# Direct consumers can load the boundary or the protocol before host discovery.
Legion::Settings.get.load_module_settings(extensions: { agentic: { defense: Legion::Extensions::Agentic::Defense.default_settings } })
