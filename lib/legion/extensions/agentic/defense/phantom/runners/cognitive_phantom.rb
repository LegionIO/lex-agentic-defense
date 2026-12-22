# frozen_string_literal: true

require 'legion/extensions/agentic/defense/phantom/helpers/phantom_engine'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Phantom
          module Runners
            module CognitivePhantom
              extend self
              include Legion::Logging::Helper

              def register_removal(capability_name:, capability_domain: :general, engine: nil, **)
                if capability_name.to_s.strip.empty?
                  log.warn('action=register_removal reason=missing_capability')
                  return { success: false, error: 'capability_name is required' }
                end

                eng  = engine || phantom_engine
                limb = eng.register_removal(capability_name: capability_name, capability_domain: capability_domain)
                unless limb
                  log.warn('action=register_removal reason=registration_limit')
                  return { success: false, error: 'phantom registration limit reached' }
                end

                log.debug("[cognitive_phantom] register_removal capability=#{capability_name}")
                { success: true, phantom_id: limb.id, capability_name: capability_name, state: limb.state, intensity: limb.intensity }
              end

              def process_stimulus(stimulus:, domain: :general, engine: nil, **)
                if stimulus.nil?
                  log.warn('action=process_stimulus reason=missing_stimulus')
                  return { success: false, error: 'stimulus is required' }
                end

                eng    = engine || phantom_engine
                fired  = eng.process_stimulus(stimulus: stimulus, domain: domain)
                log.debug("[cognitive_phantom] process_stimulus domain=#{domain} fired=#{fired.size}")
                {
                  success:     true,
                  fired_count: fired.size,
                  signals:     fired.map(&:to_h),
                  domain:      domain
                }
              end

              def acknowledge_phantom(phantom_id:, engine: nil, **)
                if phantom_id.to_s.strip.empty?
                  log.warn('action=acknowledge_phantom reason=missing_phantom_id')
                  return { success: false, error: 'phantom_id is required' }
                end

                eng    = engine || phantom_engine
                result = eng.acknowledge(phantom_id: phantom_id)
                log.debug("[cognitive_phantom] acknowledge phantom_id=#{phantom_id}")
                log.warn { "action=acknowledge_phantom phantom_id=#{phantom_id} reason=not_found" } unless result[:acknowledged]
                result.merge(success: result[:acknowledged])
              end

              def phantom_status(engine: nil, **)
                eng    = engine || phantom_engine
                report = eng.phantom_activity_report
                log.debug("[cognitive_phantom] phantom_status total=#{report[:total]} active=#{report[:active]}")
                { success: true, **report }
              end

              def decay_all(engine: nil, **)
                eng = engine || phantom_engine
                resolved_count = eng.decay_all!
                report = eng.phantom_activity_report
                log.debug("[cognitive_phantom] decay_all resolved=#{resolved_count}")
                { success: true, resolved_this_cycle: resolved_count, **report }
              end

              private

              def phantom_engine
                @phantom_engine ||= Legion::Extensions::Agentic::Defense::Phantom::Helpers::PhantomEngine.new
              end
            end
          end
        end
      end
    end
  end
end
