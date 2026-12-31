# frozen_string_literal: true

require 'legion/logging'

# immune_response = reactive immune memory (antigen -> antibody matching).
# Tracks encountered threats, builds antibodies through exposure, and decays
# immunity over time. Contrast with immunology/ which handles proactive
# threat detection and resistance building.

module Legion
  module Extensions
    module Agentic
      module Defense
        module ImmuneResponse
          module Runners
            module CognitiveImmuneResponse
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def register_antigen(pattern:, antigen_type:, threat_level: 0.5, engine: nil, **)
                eng = engine || default_engine
                antigen = eng.register_antigen(
                  pattern: pattern, antigen_type: antigen_type, threat_level: threat_level
                )
                log.info { "action=register_antigen antigen_id=#{antigen.id} threat_level=#{antigen.threat_level}" } if antigen
                { success: true, antigen: antigen.to_h }
              end

              def encounter_antigen(antigen_id:, engine: nil, **)
                eng = engine || default_engine
                response = eng.encounter(antigen_id: antigen_id)
                unless response
                  log.warn('action=encounter_antigen reason=antigen_not_found')
                  return { success: false, error: 'antigen not found' }
                end

                log.info { "action=encounter_antigen response_id=#{response.id} level=#{response.response_level}" }
                { success: true, response: response.to_h }
              end

              def create_antibody(antigen_type:, signature:, immunity_level: 0.3, engine: nil, **)
                eng = engine || default_engine
                antibody = eng.create_antibody(
                  antigen_type: antigen_type, signature: signature, immunity_level: immunity_level
                )
                log.info { "action=create_antibody antibody_id=#{antibody.id} immunity=#{antibody.immunity_level}" } if antibody
                { success: true, antibody: antibody.to_h }
              end

              def vaccinate(antigen_type:, signature:, engine: nil, **)
                eng = engine || default_engine
                antibody = eng.vaccinate(antigen_type: antigen_type, signature: signature)
                log.info { "action=vaccinate antibody_id=#{antibody.id} immunity=#{antibody.immunity_level}" } if antibody
                { success: true, antibody: antibody.to_h, vaccinated: true }
              end

              def escalate_threat(antigen_id:, amount: 0.1, engine: nil, **)
                eng = engine || default_engine
                antigen = eng.escalate_antigen(antigen_id: antigen_id, amount: amount)
                unless antigen
                  log.warn('action=escalate_threat reason=antigen_not_found')
                  return { success: false, error: 'antigen not found' }
                end

                log.info { "action=escalate_threat antigen_id=#{antigen.id} threat_level=#{antigen.threat_level}" }
                { success: true, antigen: antigen.to_h }
              end

              def de_escalate_threat(antigen_id:, amount: 0.1, engine: nil, **)
                eng = engine || default_engine
                antigen = eng.de_escalate_antigen(antigen_id: antigen_id, amount: amount)
                unless antigen
                  log.warn('action=de_escalate_threat reason=antigen_not_found')
                  return { success: false, error: 'antigen not found' }
                end

                log.info { "action=de_escalate_threat antigen_id=#{antigen.id} threat_level=#{antigen.threat_level}" }
                { success: true, antigen: antigen.to_h }
              end

              def immunity_for(antigen_type:, engine: nil, **)
                eng = engine || default_engine
                level = eng.immunity_for(antigen_type: antigen_type)
                label = Helpers::Constants.label_for(Helpers::Constants::IMMUNITY_LABELS, level)
                log.debug { "action=immunity_for level=#{level} label=#{label}" }
                { success: true, antigen_type: antigen_type.to_sym, immunity_level: level, immunity_label: label }
              end

              def decay_all(engine: nil, **)
                eng = engine || default_engine
                result = eng.decay_all!
                log.debug { "action=decay_all antibodies=#{result[:antibodies_decayed]}" }
                { success: true, **result }
              end

              def critical_antigens(engine: nil, **)
                eng = engine || default_engine
                result = eng.critical_antigens.map(&:to_h)
                log.debug { "action=critical_antigens count=#{result.size}" }
                { success: true, antigens: result }
              end

              def memory_cells(engine: nil, **)
                eng = engine || default_engine
                result = eng.memory_cells.map(&:to_h)
                log.debug { "action=memory_cells count=#{result.size}" }
                { success: true, antibodies: result }
              end

              def most_threatening(limit: 5, engine: nil, **)
                eng = engine || default_engine
                result = eng.most_threatening(limit: limit).map(&:to_h)
                log.debug { "action=most_threatening count=#{result.size}" }
                { success: true, antigens: result }
              end

              def strongest_antibodies(limit: 5, engine: nil, **)
                eng = engine || default_engine
                result = eng.strongest_antibodies(limit: limit).map(&:to_h)
                log.debug { "action=strongest_antibodies count=#{result.size}" }
                { success: true, antibodies: result }
              end

              def immune_report(engine: nil, **)
                eng = engine || default_engine
                result = eng.immune_report
                log.debug { "action=immune_report health=#{result[:overall_health]}" }
                { success: true, report: result }
              end

              def immune_status(engine: nil, **)
                eng = engine || default_engine
                health = eng.overall_immune_health
                label = Helpers::Constants.label_for(Helpers::Constants::HEALTH_LABELS, health)
                log.debug { "action=immune_status health=#{health} label=#{label}" }
                { success: true, overall_health: health, health_label: label, **eng.to_h }
              end

              private

              def default_engine
                @default_engine ||= Helpers::ImmuneEngine.new
              end
            end
          end
        end
      end
    end
  end
end
