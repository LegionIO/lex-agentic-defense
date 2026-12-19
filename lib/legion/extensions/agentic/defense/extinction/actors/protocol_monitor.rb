# frozen_string_literal: true

require 'legion/extensions/actors/every'
require 'legion/extensions/agentic/defense/extinction/helpers/protocol_policy'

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
                Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolPolicy.current[:monitor_interval_seconds]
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
