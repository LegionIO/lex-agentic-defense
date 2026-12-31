# frozen_string_literal: true

require 'legion/extensions/actors/every'
require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/agentic/defense/extinction/runners/extinction'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Extinction
          module Actor
            class ProtocolMonitor < Legion::Extensions::Actors::Every
              def runner_class
                Legion::Extensions::Agentic::Defense::Extinction::Runners::Extinction
              end

              def runner_function
                'monitor_protocol'
              end

              def time
                config = Legion::Extensions::Agentic::Defense.settings
                limits = config[:extinction] if config.is_a?(Hash)
                interval = limits[:monitor_interval_seconds] if limits.is_a?(Hash)
                range = Legion::Extensions::Agentic::Defense::INTERVAL_SECONDS_RANGE
                seconds = interval.is_a?(Integer) && range.cover?(interval) ? interval : range.end
                log.debug { "action=schedule runner=#{runner_function} interval_seconds=#{seconds}" }
                seconds
              end

              def run_now?
                config = Legion::Extensions::Agentic::Defense.settings
                limits = config[:extinction] if config.is_a?(Hash)
                limits.is_a?(Hash) && limits[:monitor_on_start] == true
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
