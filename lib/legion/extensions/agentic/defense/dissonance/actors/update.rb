# frozen_string_literal: true

require 'legion/extensions/actors/every'
require 'legion/extensions/agentic/defense/settings'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Dissonance
          module Actor
            class Update < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Defense::Dissonance::Runners::Dissonance
              end

              def runner_function
                'update_dissonance'
              end

              def time
                config = Legion::Extensions::Agentic::Defense.settings
                policy = config[:dissonance] if config.is_a?(Hash)
                seconds = policy[:update_interval_seconds] if policy.is_a?(Hash)
                unless seconds.is_a?(Numeric) && seconds.real? && seconds.finite? && seconds.positive?
                  log.warn('action=schedule reason=invalid_interval setting=dissonance.update_interval_seconds')
                  raise ArgumentError, 'dissonance.update_interval_seconds must be positive and finite'
                end

                log.debug { "action=schedule runner=#{runner_function} interval_seconds=#{seconds}" }
                seconds
              end

              def run_now?
                false
              end

              def use_runner?
                false
              end

              def check_subtask?
                false
              end

              def generate_task?
                false
              end
            end
          end
        end
      end
    end
  end
end
