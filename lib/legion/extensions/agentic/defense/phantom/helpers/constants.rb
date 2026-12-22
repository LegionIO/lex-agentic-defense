# frozen_string_literal: true

require 'legion/extensions/agentic/defense/settings'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Phantom
          module Helpers
            module Constants
              PHANTOM_STATES = %i[acute adapting residual resolved].freeze
              TRIGGER_TYPES  = %i[stimulus_match contextual_association temporal_pattern habitual].freeze

              PHANTOM_LABELS = {
                acute:    'Active phantom — strong ghost signals firing',
                adapting: 'Adapting — agent learning to cope with absence',
                residual: 'Residual — faint ghost signals, near resolution',
                resolved: 'Resolved — phantom fully integrated and silent'
              }.freeze

              module_function

              def label_for(state)
                PHANTOM_LABELS.fetch(state, 'Unknown state')
              end

              def state_for(intensity)
                config = Legion::Extensions::Agentic::Defense.settings[:phantom]
                return :resolved if intensity <= config[:min_intensity].clamp(0.0, 1.0)
                return :acute if intensity >= config[:state_thresholds][:acute]
                return :adapting if intensity >= config[:state_thresholds][:adapting]

                :residual
              end
            end
          end
        end
      end
    end
  end
end
