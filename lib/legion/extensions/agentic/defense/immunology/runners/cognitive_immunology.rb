# frozen_string_literal: true

require 'legion/extensions/agentic/defense/immunology/helpers/immune_engine'

# immunology = proactive threat detection and resistance building.
# Scans for adversarial tactics, quarantines threats, creates defensive
# antibodies, and manages inflammatory responses. Contrast with
# immune_response/ which handles reactive antigen-antibody memory.

module Legion
  module Extensions
    module Agentic
      module Defense
        module Immunology
          module Runners
            module CognitiveImmunology
              extend self

              def detect_threat(source:, tactic:, content_hash:,
                                threat_level: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_threat_level], **)
                threat = engine.detect_threat(source: source, tactic: tactic, content_hash: content_hash, threat_level: threat_level)
                { success: true, threat: threat.to_h }
              end

              def quarantine_threat(threat_id:, **)
                result = engine.quarantine_threat(threat_id: threat_id)
                result.merge(success: result.fetch(:success, false))
              end

              def release_threat(threat_id:, **)
                result = engine.release_threat(threat_id: threat_id)
                result.merge(success: result.fetch(:success, false))
              end

              def inoculate(threat_id:, **)
                engine.inoculate(threat_id: threat_id)
              end

              def create_antibody(tactic:, pattern:, strength: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_antibody_strength], **)
                ab = engine.create_antibody(tactic: tactic, pattern: pattern, strength: strength)
                { success: true, antibody: ab.to_h }
              end

              def scan_for_tactic(tactic:, **)
                threats = engine.scan_for_tactic(tactic: tactic)
                { success: true, tactic: tactic, threats: threats.map(&:to_h), count: threats.size }
              end

              def trigger_inflammatory_response(**)
                result = engine.trigger_inflammatory_response
                { success: true }.merge(result)
              end

              def resolve_inflammation(**)
                result = engine.resolve_inflammation
                { success: true }.merge(result)
              end

              def overall_immunity(**)
                score = engine.overall_immunity
                { success: true, score: score, label: engine.immunity_label }
              end

              def vulnerability_report(**)
                report = engine.vulnerability_report
                { success: true }.merge(report)
              end

              def threat_history(limit: Legion::Extensions::Agentic::Defense.settings[:immunology][:history_limit], **)
                threats = engine.threat_history(limit: limit)
                { success: true, threats: threats, count: threats.size }
              end

              def decay_all(**)
                result = engine.decay_all
                { success: true }.merge(result)
              end

              def prune_ineffective(**)
                result = engine.prune_ineffective
                { success: true }.merge(result)
              end

              def immune_status(**)
                { success: true }.merge(engine.to_h)
              end

              private

              def engine
                @engine ||= Legion::Extensions::Agentic::Defense::Immunology::Helpers::ImmuneEngine.new
              end
            end
          end
        end
      end
    end
  end
end
