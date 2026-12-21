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
            extinction:            {
              history_limit:            HISTORY_RANGE.end,
              stale_after_seconds:      STALE_SECONDS_RANGE.end,
              monitor_interval_seconds: INTERVAL_SECONDS_RANGE.end
            }
          }
        end
      end
    end
  end
end

# Direct consumers can load the boundary or the protocol before host discovery.
Legion::Settings.get.load_module_settings(extensions: { agentic: { defense: Legion::Extensions::Agentic::Defense.default_settings } })
