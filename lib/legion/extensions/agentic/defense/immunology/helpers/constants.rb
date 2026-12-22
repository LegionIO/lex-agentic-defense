# frozen_string_literal: true

module Legion
  module Extensions
    module Agentic
      module Defense
        module Immunology
          module Helpers
            module Constants
              # Fixed precedence for thresholds, independent of JSON key order.
              THREAT_LABELS = %i[critical severe moderate low].freeze
              IMMUNITY_LABELS = %i[immune resistant normal vulnerable].freeze

              MANIPULATION_TACTICS = %i[
                authority_appeal emotional_blackmail false_urgency
                social_proof_abuse gaslighting strawman ad_hominem
                sunk_cost_exploit bandwagon fear_mongering
              ].freeze
            end
          end
        end
      end
    end
  end
end
