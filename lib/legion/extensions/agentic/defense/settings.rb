# frozen_string_literal: true

require 'legion/settings'
require 'legion/settings/deep_merge'

module Legion
  module Extensions
    module Agentic
      module Defense
        # Direct consumers can load the boundary or the protocol before host discovery.
        extend Legion::Settings::Helper

        def self.default_settings(**)
          {
            conversation_boundary: {
              text_bytes:          8192,
              result_bytes:        32_768,
              label_bytes:         256,
              max_structured_rows: 1
            },
            extinction:            {
              history_limit:            500,
              stale_after_seconds:      86_400,
              monitor_interval_seconds: 300
            }
          }
        end
      end
    end
  end
end
