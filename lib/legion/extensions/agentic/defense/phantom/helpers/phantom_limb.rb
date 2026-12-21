# frozen_string_literal: true

require 'securerandom'
require 'legion/extensions/agentic/defense/phantom/helpers/constants'
require 'legion/extensions/agentic/defense/phantom/helpers/phantom_signal'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Phantom
          module Helpers
            class PhantomLimb
              attr_reader :id, :capability_name, :capability_domain, :removed_at,
                          :activation_count, :last_triggered, :trigger_history

              def initialize(capability_name:, capability_domain:, **)
                @id                 = SecureRandom.uuid
                @capability_name    = capability_name
                @capability_domain  = capability_domain
                @removed_at         = Time.now.utc
                @intensity          = Legion::Extensions::Agentic::Defense.settings[:phantom][:initial_intensity].clamp(0.0, 1.0)
                @activation_count   = 0
                @last_triggered     = nil
                @trigger_history    = []
              end

              def intensity
                @intensity.round(10)
              end

              def state
                Legion::Extensions::Agentic::Defense::Phantom::Helpers::Constants.state_for(@intensity)
              end

              def trigger!(stimulus)
                return false if resolved?

                config = Legion::Extensions::Agentic::Defense.settings[:phantom]
                limit = config[:trigger_history_limit]
                raise ArgumentError, 'trigger_history_limit must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                @activation_count += 1
                prev_triggered = @last_triggered
                @last_triggered = Time.now.utc
                signal = Legion::Extensions::Agentic::Defense::Phantom::Helpers::PhantomSignal.new(
                  phantom_limb_id:      @id,
                  stimulus:             stimulus,
                  trigger_type:         classify_trigger(stimulus, prev_triggered),
                  intensity_at_trigger: @intensity
                )
                @trigger_history << signal
                @trigger_history.shift(@trigger_history.size - limit) if @trigger_history.size > limit
                boost = (@intensity * config[:trigger_boost]).clamp(0.0, config[:max_trigger_boost])
                adjust_intensity(by: boost, floor: config[:min_intensity])
                signal
              end

              def decay!(**)
                return if resolved?

                config = Legion::Extensions::Agentic::Defense.settings[:phantom]
                adjust_intensity(by: -config[:intensity_decay], floor: config[:min_intensity])
              end

              def adapt!(**)
                return if resolved?

                config = Legion::Extensions::Agentic::Defense.settings[:phantom]
                accelerated = config[:intensity_decay] * config[:adapt_decay_multiplier]
                adjust_intensity(by: -accelerated, floor: config[:min_intensity])
              end

              def resolved?(**)
                state == :resolved
              end

              def to_h
                {
                  id:                @id,
                  capability_name:   @capability_name,
                  capability_domain: @capability_domain,
                  removed_at:        @removed_at,
                  intensity:         intensity,
                  activation_count:  @activation_count,
                  last_triggered:    @last_triggered,
                  state:             state,
                  resolved:          resolved?
                }
              end

              private

              def adjust_intensity(by:, floor:)
                @intensity = (@intensity + by).clamp(floor.clamp(0.0, 1.0), 1.0).round(10)
              end

              def classify_trigger(stimulus, prev_triggered)
                return :stimulus_match if stimulus.is_a?(String) && stimulus.include?(@capability_name.to_s)

                config = Legion::Extensions::Agentic::Defense.settings[:phantom]
                return :temporal_pattern if prev_triggered && (@last_triggered - prev_triggered) < config[:temporal_window_seconds]
                return :habitual if @activation_count > config[:habitual_after]

                :contextual_association
              end
            end
          end
        end
      end
    end
  end
end
