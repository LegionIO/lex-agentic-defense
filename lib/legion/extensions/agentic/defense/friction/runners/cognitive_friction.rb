# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Friction
          module Runners
            module CognitiveFriction
              include Legion::Logging::Helper
              include Helpers::Constants

              include Legion::Extensions::Helpers::Lex if defined?(Legion::Extensions::Helpers::Lex)

              def set_current_state(state:, engine: nil, **)
                eng = engine || default_engine
                selected = eng.set_current_state(state: state)
                log.info { "action=set_current_state state=#{selected}" } if selected
                { success: true, state: eng.current_state }
              end

              def set_friction(from_state:, to_state:, friction:, engine: nil, **)
                eng = engine || default_engine
                stored = eng.set_friction(from_state: from_state, to_state: to_state, friction: friction)
                log.info { "action=set_friction value=#{stored}" } if stored
                { success: true, from_state: from_state, to_state: to_state, friction: friction }
              end

              def get_friction(from_state:, to_state:, engine: nil, **)
                eng = engine || default_engine
                friction = eng.get_friction(from_state: from_state, to_state: to_state)
                log.debug { "action=get_friction value=#{friction}" }
                { success: true, from_state: from_state, to_state: to_state, friction: friction }
              end

              def attempt_transition(to_state:, engine: nil, force: 0.5, **)
                eng = engine || default_engine
                transition = eng.attempt_transition(to_state: to_state, force: force)
                if transition&.completed?
                  log.info { "action=attempt_transition transition_id=#{transition.id} outcome=#{transition.outcome}" }
                elsif transition
                  log.warn { "action=attempt_transition transition_id=#{transition.id} outcome=#{transition.outcome}" }
                end
                { success: true, transition: transition.to_h, current_state: eng.current_state }
              end

              def force_transition(to_state:, engine: nil, **)
                eng = engine || default_engine
                transition = eng.force_transition(to_state: to_state)
                log.info { "action=force_transition transition_id=#{transition.id} outcome=#{transition.outcome}" } if transition
                { success: true, transition: transition.to_h, current_state: eng.current_state }
              end

              def transition_history(engine: nil, limit: 10, **)
                eng = engine || default_engine
                history = eng.transition_history(limit: limit).map(&:to_h)
                log.debug { "action=transition_history count=#{history.size}" }
                { success: true, history: history, count: history.size }
              end

              def success_rate(engine: nil, **)
                eng = engine || default_engine
                result = eng.success_rate
                log.debug { "action=success_rate value=#{result}" }
                { success: true, success_rate: result }
              end

              def average_friction(engine: nil, **)
                eng = engine || default_engine
                result = eng.average_friction
                log.debug { "action=average_friction value=#{result}" }
                { success: true, average_friction: result }
              end

              def highest_friction_paths(engine: nil, limit: 5, **)
                eng = engine || default_engine
                paths = eng.highest_friction_paths(limit: limit)
                log.debug { "action=highest_friction_paths count=#{paths.size}" }
                { success: true, paths: paths, count: paths.size }
              end

              def friction_report(engine: nil, **)
                eng = engine || default_engine
                result = eng.friction_report
                log.debug { "action=friction_report fields=#{result.size}" }
                { success: true, report: result }
              end

              private

              def default_engine
                @default_engine ||= Helpers::FrictionEngine.new
              end
            end
          end
        end
      end
    end
  end
end
