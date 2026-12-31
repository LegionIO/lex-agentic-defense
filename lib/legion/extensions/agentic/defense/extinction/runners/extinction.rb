# frozen_string_literal: true

require 'legion/logging'
require 'legion/data/helper'
require 'legion/extensions/privatecore/runners/privatecore'
require 'legion/extensions/agentic/defense/extinction/helpers/levels'
require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/agentic/defense/extinction/helpers/protocol_state'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Extinction
          module Runners
            module Extinction
              extend self
              include Legion::Data::Helper

              def escalate(level:, authority:, reason:, **)
                log.debug { "action=escalate target=#{level}" }
                result = protocol_state.escalate(level: level, authority: authority, reason: reason)
                case result
                when :escalated
                  info = Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.level_info(level)
                  log.warn("[extinction] ESCALATED: level=#{level} name=#{info[:name]} authority=#{authority}")
                  effects = enforce_escalation_effects(level: level)
                  emit_escalation_event(level: level, authority: authority, reason: reason)
                  log.info { "action=escalate level=#{level} mesh_isolation=#{effects[:mesh_isolation]}" }
                  { escalated: true, level: level, info: info, effects: effects }
                else
                  log.warn("[extinction] escalation denied: level=#{level} reason=#{result}")
                  { escalated: false, reason: result }
                end
              end

              def deescalate(authority:, reason:, target_level: 0, **)
                log.debug { "action=deescalate target=#{target_level}" }
                result = protocol_state.deescalate(target_level: target_level, authority: authority, reason: reason)
                case result
                when :deescalated
                  log.info("[extinction] de-escalated: target=#{target_level} authority=#{authority}")
                  { deescalated: true, level: target_level }
                else
                  log.warn("[extinction] de-escalation denied: target=#{target_level} reason=#{result}")
                  { deescalated: false, reason: result }
                end
              end

              def extinction_status(**)
                status = protocol_state.current_snapshot[:status]
                log.debug("[extinction] status: level=#{status[:current_level]} active=#{status[:active]}")
                status
              end

              def monitor_protocol(**)
                snapshot = protocol_state.current_snapshot
                status = snapshot[:status]
                level = status[:current_level]

                if level.positive?
                  log.warn("[extinction] ACTIVE: level=#{level} active=#{status[:active]}")
                  detect_stale_escalation(level: level, since: snapshot[:since])
                else
                  log.debug('[extinction] status: level=0 active=false')
                end

                status
              end

              def check_reversibility(level:, **)
                reversible = Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.reversible?(level)
                log.debug("[extinction] reversibility: level=#{level} reversible=#{reversible}")
                {
                  level:      level,
                  reversible: reversible,
                  authority:  Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.required_authority(level)
                }
              end

              private

              def enforce_escalation_effects(level:)
                effects = isolate_mesh
                if level == 4
                  effects.merge!(request_erasure, terminate_workers, propagate_erasure)
                  log.warn("[extinction] level=4 effects=#{effects}")
                end
                effects
              end

              # The optional Mesh extension does not always provide a disconnect hook.
              def isolate_mesh
                unless defined?(Legion::Extensions::Mesh::Runners::Mesh) && Legion::Extensions::Mesh::Runners::Mesh.respond_to?(:disconnect)
                  log.warn('action=isolate_mesh reason=mesh_unavailable')
                  return { mesh_isolation: :unavailable }
                end

                response = Legion::Extensions::Mesh::Runners::Mesh.disconnect
                log.warn('action=isolate_mesh reason=disconnect_failed') if response == false
                { mesh_isolation: response == false ? :failed : :requested }
              rescue IOError, SystemCallError, Sequel::Error => e
                handle_exception(e, level: :error, operation: :isolate_mesh)
                { mesh_isolation: :failed }
              end

              # Privatecore 0.2.2 supplies the scanner. Only a host with the
              # optional erase_all operation can also process an erasure request.
              def request_erasure
                unless Legion::Extensions::Privatecore::Runners::Privatecore.respond_to?(:erase_all)
                  log.warn('action=request_erasure reason=erasure_unavailable')
                  return { erasure: :unavailable }
                end

                response = Legion::Extensions::Privatecore::Runners::Privatecore.erase_all
                failed = response == false || (response.is_a?(Hash) && (response[:error] || response[:success] == false))
                log.warn('action=request_erasure reason=provider_refused') if failed
                { erasure: failed ? :failed : :requested }
              rescue IOError, SystemCallError, Sequel::Error => e
                handle_exception(e, level: :error, operation: :request_erasure)
                { erasure: :failed }
              end

              def terminate_workers
                unless data_connected?
                  log.warn('action=terminate_workers reason=data_unavailable')
                  return { workers: :unavailable }
                end

                workers = Legion::Data::Model::DigitalWorker.where(lifecycle_state: 'active').update(
                  lifecycle_state: 'terminated', updated_at: Time.now.utc
                )
                log.info { "action=terminate_workers updated=#{workers}" }
                { workers: :completed }
              rescue Sequel::Error => e
                handle_exception(e, level: :error, operation: :terminate_workers)
                { workers: :failed }
              end

              # Apollo can be hosted as a runner or loaded through its client.
              # Never retry an ambiguous erasure through a second receiver.
              def propagate_erasure
                target = if defined?(Legion::Extensions::Apollo::Client)
                           Legion::Extensions::Apollo::Client.new
                         elsif defined?(Legion::Extensions::Apollo::Runners::Knowledge)
                           Legion::Extensions::Apollo::Runners::Knowledge
                         end
                unless target
                  log.warn('action=propagate_erasure reason=apollo_unavailable')
                  return { apollo: :unavailable }
                end

                response = target.handle_erasure_request(agent_id: 'system:extinction')
                { apollo: response.is_a?(Hash) && !response[:error] ? :requested : :failed }
              rescue IOError, SystemCallError, Sequel::Error => e
                handle_exception(e, level: :error, operation: :propagate_erasure)
                { apollo: :failed }
              end

              # The optional host event bus is absent in standalone clients.
              def emit_escalation_event(level:, authority:, reason:)
                return unless defined?(Legion::Events)

                info = Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.level_info(level)
                Legion::Events.emit("extinction.#{info[:name]}", {
                                      level: level, authority: authority, reason: reason, at: Time.now.utc
                                    })
              end

              def detect_stale_escalation(level:, since:)
                return unless since

                config = Legion::Extensions::Agentic::Defense.settings
                limits = config[:extinction] if config.is_a?(Hash)
                threshold = limits[:stale_after_seconds] if limits.is_a?(Hash)
                range = Legion::Extensions::Agentic::Defense::STALE_SECONDS_RANGE
                threshold = range.end unless threshold.is_a?(Integer) && range.cover?(threshold)
                elapsed = Time.now.utc - since
                return unless elapsed > threshold

                log.warn("[extinction] STALE: level=#{level} has been active > #{threshold} seconds")
                return unless defined?(Legion::Events)

                Legion::Events.emit('extinction.stale_escalation', {
                                      level: level, since: since,
                                      hours: (elapsed / 3600).round(1)
                                    })
              end

              def protocol_state
                @protocol_state ||= Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState.new
              end
            end
          end
        end
      end
    end
  end
end
