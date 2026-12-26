# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/agentic/defense/immunology/helpers/constants'
require 'legion/extensions/agentic/defense/immunology/helpers/threat'
require 'legion/extensions/agentic/defense/immunology/helpers/antibody'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Immunology
          module Helpers
            class ImmuneEngine
              include Legion::Logging::Helper

              attr_reader :resistance, :inflammatory

              def initialize(**)
                @threats      = {}
                @antibodies   = {}
                @resistance   = Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_resistance].clamp(0.0, 1.0)
                @inflammatory = false
              end

              def detect_threat(source:, tactic:, content_hash:,
                                threat_level: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_threat_level], **)
                unless Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants::MANIPULATION_TACTICS.include?(tactic.to_sym)
                  log.warn('action=detect_threat reason=invalid_tactic')
                  return nil
                end

                config = Legion::Extensions::Agentic::Defense.settings[:immunology]
                limit = config[:max_threats]
                raise ArgumentError, 'max_threats must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                threat = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Threat.new(
                  source:       source,
                  tactic:       tactic,
                  content_hash: content_hash,
                  threat_level: threat_level
                )

                matched = match_antibodies_for_tactic(tactic)
                matched.each do |ab|
                  ab.match!
                  reduction = (ab.strength * config[:antibody_reduction]).round(10)
                  threat.threat_level = (threat.threat_level - reduction).clamp(0.0, 1.0).round(10)
                end

                log.debug { "action=match_antibodies matched=#{matched.size} capacity=#{limit}" }
                @threats[threat.id] = threat
                (@threats.size - limit).times { @threats.shift }
                log.info("[cognitive_immunology] threat detected: id=#{threat.id} tactic=#{tactic} level=#{threat.threat_level.round(2)}")
                threat
              end

              def quarantine_threat(threat_id:, **)
                threat = @threats.fetch(threat_id, nil)
                unless threat
                  log.warn('action=quarantine_threat reason=threat_not_found')
                  return { success: false, reason: 'not found' }
                end

                threat.quarantine!
                log.info("[cognitive_immunology] quarantined: id=#{threat_id} tactic=#{threat.tactic}")
                { success: true, threat_id: threat_id }
              end

              def release_threat(threat_id:, **)
                threat = @threats.fetch(threat_id, nil)
                unless threat
                  log.warn('action=release_threat reason=threat_not_found')
                  return { success: false, reason: 'not found' }
                end

                threat.release!
                log.info("[cognitive_immunology] released: id=#{threat_id}")
                { success: true, threat_id: threat_id }
              end

              def inoculate(threat_id:, **)
                threat = @threats.fetch(threat_id, nil)
                unless threat
                  log.warn('action=inoculate reason=threat_not_found')
                  return { success: false, reason: 'not found' }
                end

                threat.expose!
                boost = Legion::Extensions::Agentic::Defense.settings[:immunology][:resistance_boost].fdiv(threat.exposure_count + 1).round(10)
                @resistance = (@resistance + boost).clamp(0.0, 1.0).round(10)
                log.info("[cognitive_immunology] inoculate: id=#{threat_id} exposure=#{threat.exposure_count} resistance=#{@resistance.round(2)}")
                { success: true, threat_id: threat_id, exposure_count: threat.exposure_count, resistance: @resistance }
              end

              def create_antibody(tactic:, pattern:, strength: Legion::Extensions::Agentic::Defense.settings[:immunology][:initial_antibody_strength], **)
                unless Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants::MANIPULATION_TACTICS.include?(tactic.to_sym)
                  log.warn('action=create_antibody reason=invalid_tactic')
                  return nil
                end

                limit = Legion::Extensions::Agentic::Defense.settings[:immunology][:max_antibodies]
                raise ArgumentError, 'max_antibodies must be a nonnegative integer' unless limit.is_a?(Integer) && limit >= 0

                ab = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Antibody.new(tactic: tactic, pattern: pattern, strength: strength)
                # Evict the weakest existing antibodies before retaining the new one.
                excess = @antibodies.size - [limit - 1, 0].max
                @antibodies.values.min_by(excess, &:strength).each { |weak| @antibodies.delete(weak.id) } if excess.positive?
                @antibodies[ab.id] = ab if limit.positive?
                log.info("[cognitive_immunology] antibody created: id=#{ab.id} tactic=#{tactic} strength=#{strength}")
                ab
              end

              def scan_for_tactic(tactic:, **)
                @threats.values.select { |t| t.tactic == tactic }
              end

              def trigger_inflammatory_response
                @inflammatory = true
                log.warn('[cognitive_immunology] inflammatory response triggered — heightened scrutiny mode')
                { inflammatory: true }
              end

              def resolve_inflammation
                @inflammatory = false
                log.info('[cognitive_immunology] inflammation resolved — returning to normal scrutiny')
                { inflammatory: false }
              end

              def overall_immunity(**)
                weight = Legion::Extensions::Agentic::Defense.settings[:immunology][:resistance_weight].clamp(0.0, 1.0)
                ab_coverage = antibody_coverage_score
                score = ((@resistance * weight) + (ab_coverage * (1.0 - weight))).round(10)
                score.clamp(0.0, 1.0)
              end

              def immunity_label(**)
                score = overall_immunity
                thresholds = Legion::Extensions::Agentic::Defense.settings[:immunology][:immunity_thresholds]
                labels = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants::IMMUNITY_LABELS
                labels.find { |label| score >= thresholds[label] } || :compromised
              end

              def vulnerability_report(**)
                covered_tactics = @antibodies.values.map(&:tactic).uniq
                tactics = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants::MANIPULATION_TACTICS
                uncovered = tactics.reject { |t| covered_tactics.include?(t) }
                {
                  covered:   covered_tactics,
                  uncovered: uncovered,
                  coverage:  covered_tactics.size.fdiv(tactics.size).round(10)
                }
              end

              def threat_history(limit: Legion::Extensions::Agentic::Defense.settings[:immunology][:history_limit], **)
                @threats.values
                        .sort_by(&:created_at)
                        .last(limit)
                        .map(&:to_h)
              end

              def decay_all(**)
                decay = Legion::Extensions::Agentic::Defense.settings[:immunology][:resistance_decay]
                @antibodies.each_value(&:decay!)
                @resistance = (@resistance - decay).clamp(0.0, 1.0).round(10)
                log.debug("[cognitive_immunology] decay cycle: resistance=#{@resistance.round(2)} antibodies=#{@antibodies.size}")
                { resistance: @resistance, antibodies_decayed: @antibodies.size }
              end

              def prune_ineffective
                before = @antibodies.size
                @antibodies.select! { |_, ab| ab.effective? }
                pruned = before - @antibodies.size
                log.debug("[cognitive_immunology] pruned #{pruned} ineffective antibodies")
                { pruned: pruned, remaining: @antibodies.size }
              end

              def to_h
                {
                  threat_count:             @threats.size,
                  quarantined_count:        @threats.values.count(&:quarantined),
                  antibody_count:           @antibodies.size,
                  effective_antibody_count: @antibodies.values.count(&:effective?),
                  resistance:               @resistance,
                  inflammatory:             @inflammatory,
                  overall_immunity:         overall_immunity,
                  immunity_label:           immunity_label
                }
              end

              private

              def match_antibodies_for_tactic(tactic)
                @antibodies.values.select { |ab| ab.tactic == tactic && ab.effective? }
              end

              def antibody_coverage_score
                return 0.0 if @antibodies.empty?

                effective = @antibodies.values.select(&:effective?)
                return 0.0 if effective.empty?

                avg_strength = effective.sum(&:strength) / effective.size.to_f
                tactic_coverage = vulnerability_report[:coverage]
                weight = Legion::Extensions::Agentic::Defense.settings[:immunology][:antibody_strength_weight].clamp(0.0, 1.0)
                ((avg_strength * weight) + (tactic_coverage * (1.0 - weight))).round(10)
              end
            end
          end
        end
      end
    end
  end
end
