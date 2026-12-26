# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Erosion
          module Runners
            module CognitiveErosion
              extend self
              include Legion::Logging::Helper

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_formation(material_type:, domain:, content:, resistance: nil, engine: nil, **)
                eng = engine || default_engine
                result = eng.create_formation(
                  material_type: material_type,
                  domain:        domain,
                  content:       content,
                  resistance:    resistance
                )
                log.info("[cognitive_erosion] formation created: #{result[:formation_id]}") if result[:success]
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_formation)
                { success: false, error: e.message }
              end

              def erode(formation_id:, agent:, force:, engine: nil, **)
                eng = engine || default_engine
                result = eng.erode(formation_id: formation_id, agent: agent, force: force)
                log.info("[cognitive_erosion] eroded #{formation_id} agent=#{agent} force=#{force.round(3)}") if result[:success]
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :erode)
                { success: false, error: e.message }
              end

              def weather_all(force: 0.05, agent: :wind, engine: nil, **)
                eng = engine || default_engine
                result = eng.weather_all!(force: force, agent: agent)
                log.debug("[cognitive_erosion] weather_all: #{result[:weathered]} formations weathered") if result[:success]
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :weather_all)
                { success: false, error: e.message }
              end

              def deepest_channels(limit: 5, engine: nil, **)
                eng = engine || default_engine
                channels = eng.deepest_channels(limit: limit)
                log.debug { "action=deepest_channels count=#{channels.size}" }
                { success: true, channels: channels, count: channels.size }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :deepest_channels)
                { success: false, error: e.message }
              end

              def most_eroded(limit: 5, engine: nil, **)
                eng = engine || default_engine
                formations = eng.most_eroded(limit: limit)
                log.debug { "action=most_eroded count=#{formations.size}" }
                { success: true, formations: formations, count: formations.size }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :most_eroded)
                { success: false, error: e.message }
              end

              def erosion_report(engine: nil, **)
                eng = engine || default_engine
                result = eng.erosion_report
                log.debug("[cognitive_erosion] report: formations=#{result[:total_formations]} " \
                          "channels=#{result[:total_channels]} canyons=#{result[:canyons]}")
                result
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :erosion_report)
                { success: false, error: e.message }
              end

              def get_formation(formation_id:, engine: nil, **)
                eng = engine || default_engine
                log.debug { "action=get_formation formation_id=#{formation_id}" }
                eng.get_formation(formation_id)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :get_formation)
                { success: false, error: e.message }
              end

              private

              def default_engine
                @default_engine ||= Helpers::ErosionEngine.new
              end
            end
          end
        end
      end
    end
  end
end
