# frozen_string_literal: true

require 'securerandom'
require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/agentic/defense/immunology/helpers/constants'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Immunology
          module Helpers
            class Threat
              attr_reader :id, :source, :tactic, :content_hash, :created_at
              attr_accessor :threat_level, :quarantined, :exposure_count

              def initialize(source:, tactic:, content_hash:, threat_level: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_threat_level],
                             **)
                @id             = SecureRandom.uuid
                @source         = source
                @tactic         = tactic
                @content_hash   = content_hash
                @threat_level   = threat_level.clamp(0.0, 1.0)
                @quarantined    = false
                @exposure_count = 0
                @created_at     = Time.now.utc
              end

              def threat_label(**)
                thresholds = Legion::Extensions::Agentic::Defense.settings[:immunology][:threat_thresholds]
                labels = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants::THREAT_LABELS
                labels.find { |label| @threat_level >= thresholds[label] } || :negligible
              end

              def quarantine!
                @quarantined = true
              end

              def release!
                @quarantined = false
              end

              def expose!(**)
                @exposure_count += 1
                reduction = Legion::Extensions::Agentic::Defense.settings[:immunology][:exposure_reduction].fdiv(@exposure_count + 1).round(10)
                @threat_level = (@threat_level - reduction).clamp(0.0, 1.0).round(10)
              end

              def escalate!(amount: Legion::Extensions::Agentic::Defense.settings[:immunology][:escalation_step], **)
                @threat_level = (@threat_level + amount).clamp(0.0, 1.0).round(10)
              end

              def to_h
                {
                  id:             @id,
                  source:         @source,
                  tactic:         @tactic,
                  content_hash:   @content_hash,
                  threat_level:   @threat_level,
                  threat_label:   threat_label,
                  quarantined:    @quarantined,
                  exposure_count: @exposure_count,
                  created_at:     @created_at
                }
              end
            end
          end
        end
      end
    end
  end
end
