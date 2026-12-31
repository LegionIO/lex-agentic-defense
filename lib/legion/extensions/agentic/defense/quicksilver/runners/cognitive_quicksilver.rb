# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Quicksilver
          module Runners
            module CognitiveQuicksilver
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def create_droplet(form: :droplet, content: '', engine: nil, **)
                raise ArgumentError, "invalid form: #{form}" unless Helpers::Constants::FORM_TYPES.include?(form)

                eng = engine || quicksilver_engine
                droplet = eng.create_droplet(form: form, content: content.to_s)
                log.info("[cognitive_quicksilver] create_droplet id=#{droplet.id} form=#{droplet.form}")
                { success: true, droplet: droplet.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_droplet)
                { success: false, error: e.message }
              end

              def create_pool(surface_type: :glass, engine: nil, **)
                raise ArgumentError, "invalid surface_type: #{surface_type}" unless Helpers::Constants::SURFACE_TYPES.include?(surface_type)

                eng = engine || quicksilver_engine
                pool = eng.create_pool(surface_type: surface_type)
                log.info("[cognitive_quicksilver] create_pool id=#{pool.id} surface=#{pool.surface_type}")
                { success: true, pool: pool.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_pool)
                { success: false, error: e.message }
              end

              def shift_form(droplet_id:, new_form:, engine: nil, **)
                raise ArgumentError, "invalid form: #{new_form}" unless Helpers::Constants::FORM_TYPES.include?(new_form)

                eng = engine || quicksilver_engine
                droplet = eng.shift_form(droplet_id: droplet_id, new_form: new_form)
                log.info("[cognitive_quicksilver] shift_form id=#{droplet_id} new_form=#{new_form}")
                { success: true, droplet: droplet.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :shift_form)
                { success: false, error: e.message }
              end

              def merge(droplet_a_id:, droplet_b_id:, engine: nil, **)
                eng = engine || quicksilver_engine
                droplet = eng.merge_droplets(droplet_a_id: droplet_a_id, droplet_b_id: droplet_b_id)
                log.info("[cognitive_quicksilver] merge a=#{droplet_a_id} b=#{droplet_b_id} result_mass=#{droplet.mass.round(2)}")
                { success: true, droplet: droplet.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :merge)
                { success: false, error: e.message }
              end

              def split(droplet_id:, engine: nil, **)
                eng = engine || quicksilver_engine
                result = eng.split_droplet(droplet_id: droplet_id)
                if result.nil?
                  log.warn("[cognitive_quicksilver] split id=#{droplet_id} too_small")
                  return { success: false, error: 'droplet mass too small to split' }
                end

                original, twin = result
                log.info("[cognitive_quicksilver] split id=#{droplet_id} twin_id=#{twin.id}")
                { success: true, original: original.to_h, twin: twin.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :split)
                { success: false, error: e.message }
              end

              def capture(droplet_id:, engine: nil, **)
                eng = engine || quicksilver_engine
                droplet = eng.capture_droplet(droplet_id: droplet_id)
                log.info("[cognitive_quicksilver] capture id=#{droplet_id} fluidity=#{droplet.fluidity.round(2)}")
                { success: true, droplet: droplet.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :capture)
                { success: false, error: e.message }
              end

              def release(droplet_id:, engine: nil, **)
                eng = engine || quicksilver_engine
                droplet = eng.release_droplet(droplet_id: droplet_id)
                log.info("[cognitive_quicksilver] release id=#{droplet_id} fluidity=#{droplet.fluidity.round(2)}")
                { success: true, droplet: droplet.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :release)
                { success: false, error: e.message }
              end

              def add_to_pool(droplet_id:, pool_id:, engine: nil, **)
                eng = engine || quicksilver_engine
                pool = eng.add_to_pool(droplet_id: droplet_id, pool_id: pool_id)
                log.info("[cognitive_quicksilver] add_to_pool droplet=#{droplet_id} pool=#{pool_id}")
                { success: true, pool: pool.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :add_to_pool)
                { success: false, error: e.message }
              end

              def list_droplets(engine: nil, **)
                eng = engine || quicksilver_engine
                items = eng.droplets
                log.debug("[cognitive_quicksilver] list_droplets count=#{items.size}")
                { success: true, droplets: items, count: items.size }
              end

              def quicksilver_status(engine: nil, **)
                eng = engine || quicksilver_engine
                report = eng.quicksilver_report
                log.debug("[cognitive_quicksilver] status droplets=#{report[:total_droplets]} pools=#{report[:total_pools]}")
                { success: true, **report }
              end

              private

              def quicksilver_engine
                @quicksilver_engine ||= Helpers::QuicksilverEngine.new
              end
            end
          end
        end
      end
    end
  end
end
