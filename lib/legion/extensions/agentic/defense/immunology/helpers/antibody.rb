# frozen_string_literal: true

require 'securerandom'
require 'legion/extensions/agentic/defense/settings'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Immunology
          module Helpers
            class Antibody
              attr_reader :id, :tactic, :pattern, :created_at
              attr_accessor :strength, :matches

              def initialize(tactic:, pattern:, strength: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_antibody_strength], **)
                @id       = SecureRandom.uuid
                @tactic   = tactic
                @pattern  = pattern
                @strength = strength.clamp(0.0, 1.0)
                @matches  = 0
                @created_at = Time.now.utc
              end

              def match!(**)
                @matches += 1
                boost = Legion::Extensions::Agentic::Defense.settings[:immunology][:resistance_boost].fdiv(@matches + 1)
                @strength = (@strength + boost.round(10)).clamp(0.0, 1.0).round(10)
              end

              def decay!(**)
                decay = Legion::Extensions::Agentic::Defense.settings[:immunology][:resistance_decay]
                @strength = (@strength - decay).clamp(0.0, 1.0).round(10)
              end

              def effective?(**)
                @strength >= Legion::Extensions::Agentic::Defense.settings[:immunology][:antibody_threshold]
              end

              def to_h
                {
                  id:         @id,
                  tactic:     @tactic,
                  pattern:    @pattern,
                  strength:   @strength,
                  matches:    @matches,
                  effective:  effective?,
                  created_at: @created_at
                }
              end
            end
          end
        end
      end
    end
  end
end
