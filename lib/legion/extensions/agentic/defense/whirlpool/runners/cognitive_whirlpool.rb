# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Whirlpool
          module Runners
            module CognitiveWhirlpool
              extend self
              include Legion::Logging::Helper

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def create_vortex(vortex_type:, angular_velocity: 0.5, depth: 0.0, capture_radius: 0.5,
                                engine: nil, **)
                eng = engine || default_engine
                vortex = eng.create_vortex(
                  vortex_type:      vortex_type,
                  angular_velocity: angular_velocity,
                  depth:            depth,
                  capture_radius:   capture_radius
                )
                log.info("[cognitive_whirlpool] created vortex id=#{vortex.vortex_id} type=#{vortex_type}")
                { success: true, vortex: vortex.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_vortex)
                { success: false, error: e.message }
              end

              def inject_thought(vortex_id:, content:, domain: :general, distance_from_core: 1.0,
                                 engine: nil, **)
                eng = engine || default_engine
                result = eng.inject_thought(
                  vortex_id:          vortex_id,
                  content:            content,
                  domain:             domain,
                  distance_from_core: distance_from_core
                )
                log.info("[cognitive_whirlpool] injected thought=#{result[:thought_id]} into vortex=#{vortex_id}")
                result.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :inject_thought)
                { success: false, error: e.message }
              end

              def tick_all(spiral_rate: nil, engine: nil, **)
                eng = engine || default_engine
                result = eng.tick_all!(spiral_rate: spiral_rate)
                log.debug("[cognitive_whirlpool] tick: vortices=#{result[:ticked]}")
                result.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :tick_all)
                { success: false, error: e.message }
              end

              def dissipate_all(rate: Helpers::Constants::VELOCITY_DECAY, engine: nil, **)
                eng = engine || default_engine
                result = eng.dissipate_all!(rate: rate)
                log.debug("[cognitive_whirlpool] dissipate: removed=#{result[:dissipated]} remaining=#{result[:remaining]}")
                result.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :dissipate_all)
                { success: false, error: e.message }
              end

              def vortex_report(engine: nil, **)
                eng = engine || default_engine
                report = eng.vortex_report
                log.debug("[cognitive_whirlpool] report: vortices=#{report[:total_vortices]}")
                report.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :vortex_report)
                { success: false, error: e.message }
              end

              def deepest_vortices(limit: 3, engine: nil, **)
                eng = engine || default_engine
                vortices = eng.deepest_vortices(limit: limit)
                log.debug("[cognitive_whirlpool] deepest: count=#{vortices.size}")
                { success: true, vortices: vortices }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :deepest_vortices)
                { success: false, error: e.message }
              end

              def remove_vortex(vortex_id:, engine: nil, **)
                eng = engine || default_engine
                result = eng.remove_vortex(vortex_id)
                if result[:removed].positive?
                  log.info { "action=remove_vortex vortex_id=#{vortex_id}" }
                else
                  log.warn { "action=remove_vortex vortex_id=#{vortex_id} reason=not_found" }
                end
                result.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :remove_vortex)
                { success: false, error: e.message }
              end

              def clear_engine(engine: nil, **)
                eng = engine || default_engine
                result = eng.clear
                log.info('[cognitive_whirlpool] engine cleared')
                result.merge(success: true)
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :clear_engine)
                { success: false, error: e.message }
              end

              private

              def default_engine
                @default_engine ||= Helpers::WhirlpoolEngine.new
              end
            end
          end
        end
      end
    end
  end
end
