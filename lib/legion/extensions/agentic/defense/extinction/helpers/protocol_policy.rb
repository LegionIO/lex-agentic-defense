# frozen_string_literal: true

require 'legion/extensions/agentic/defense/settings'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Extinction
          module Helpers
            module ProtocolPolicy
              # An active level 3 can step down twice without reaching zero.
              # Keep that escalation and both steps for stale-alert timing.
              MIN_ACTIVE_HISTORY = 3

              def self.current(**)
                defaults = Legion::Extensions::Agentic::Defense.default_settings
                configured = Legion::Extensions::Agentic::Defense.settings
                return defaults[:extinction] unless configured.is_a?(Hash)

                limits = Legion::Settings::DeepMerge.merge_defaults(defaults: defaults, settings: configured)[:extinction]
                return defaults[:extinction] unless limits.is_a?(Hash)

                # Bad configuration must never prevent a containment action.
                defaults[:extinction].to_h do |key, maximum|
                  value = limits[key]
                  minimum = key == :history_limit ? MIN_ACTIVE_HISTORY : 1
                  [key, value.is_a?(Integer) && value.between?(minimum, maximum) ? value : maximum]
                end
              end
            end
          end
        end
      end
    end
  end
end
