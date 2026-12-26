# frozen_string_literal: true

require 'legion/extensions/actors/every'
require 'legion/extensions/agentic/defense/phantom/runners/cognitive_phantom'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Phantom
          module Actor
            class Decay < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Defense::Phantom::Runners::CognitivePhantom
              end

              def runner_function
                'decay_all'
              end

              def time
                interval = Legion::Extensions::Agentic::Defense.settings[:phantom][:decay_interval_seconds]
                unless interval.is_a?(Numeric) && interval.finite? && interval.positive?
                  log.warn('action=schedule reason=invalid_decay_interval')
                  raise ArgumentError, 'phantom.decay_interval_seconds must be positive'
                end

                log.debug { "action=schedule runner=#{runner_function} interval_seconds=#{interval}" }
                interval
              end

              def run_now?
                Legion::Extensions::Agentic::Defense.settings[:phantom][:decay_on_start] == true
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
