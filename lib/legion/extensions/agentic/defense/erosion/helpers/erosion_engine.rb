# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Defense
        module Erosion
          module Helpers
            class ErosionEngine
              include Legion::Logging::Helper

              def initialize
                @formations = {}
                @channels   = {}
              end

              def create_formation(material_type:, domain:, content:, resistance: nil, **)
                if @formations.size >= Constants::MAX_FORMATIONS
                  log.warn('action=create_formation reason=capacity')
                  return { success: false, error: :max_formations_reached }
                end

                unless Constants::MATERIAL_TYPES.include?(material_type)
                  log.warn('action=create_formation reason=invalid_material_type')
                  return { success: false, error: :invalid_material_type }
                end

                formation = Formation.new(
                  material_type: material_type,
                  domain:        domain,
                  content:       content,
                  resistance:    resistance
                )
                @formations[formation.formation_id] = formation
                { success: true, formation_id: formation.formation_id, formation: formation.to_h }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :create_formation)
                { success: false, error: e.message }
              end

              def erode(formation_id:, agent:, force:, **)
                formation = @formations[formation_id]
                unless formation
                  log.warn('action=erode reason=formation_not_found')
                  return { success: false, error: :formation_not_found }
                end

                unless Constants::EROSION_AGENTS.include?(agent)
                  log.warn('action=erode reason=invalid_agent')
                  return { success: false, error: :invalid_agent }
                end

                result = formation.erode!(agent, force)
                channel = carve_channel(formation_id: formation_id, agent: agent, force: force)

                { success: true, formation_id: formation_id, erosion: result, channel: channel }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :erode)
                { success: false, error: e.message }
              end

              def carve_channel(formation_id:, agent:, force: 0.1, **)
                existing = find_channel(formation_id, agent)
                log.debug { "action=carve_channel formation_id=#{formation_id} reuse=#{!existing.nil?}" }
                if existing
                  existing.deepen!(force.clamp(0.0, 1.0))
                  existing.widen! if existing.depth >= 0.3
                  existing.to_h
                else
                  channel = Channel.new(formation_id: formation_id, agent: agent)
                  channel.deepen!(force.clamp(0.0, 1.0))
                  @channels[channel.channel_id] = channel
                  channel.to_h
                end
              end

              def weather_all!(force: 0.05, agent: :wind, **)
                results = @formations.map do |id, formation|
                  erosion = formation.erode!(agent, force)
                  ch      = carve_channel(formation_id: id, agent: agent, force: force)
                  { formation_id: id, erosion: erosion, channel: ch }
                end
                { success: true, weathered: results.size, results: results }
              rescue ArgumentError => e
                handle_exception(e, level: :warn, operation: :weather_all)
                { success: false, error: e.message }
              end

              def deepest_channels(limit: 5, **)
                limit = limit.clamp(1, @channels.size.positive? ? @channels.size : 1)
                sorted = @channels.values.sort_by { |c| -c.depth }
                sorted.first(limit).map(&:to_h)
              end

              def most_eroded(limit: 5, **)
                limit = limit.clamp(1, @formations.size.positive? ? @formations.size : 1)
                sorted = @formations.values.sort_by(&:erosion_depth).reverse
                sorted.first(limit).map(&:to_h)
              end

              def erosion_report(**)
                {
                  success:           true,
                  total_formations:  @formations.size,
                  total_channels:    @channels.size,
                  canyons:           @formations.values.count(&:canyon?),
                  weathered:         @formations.values.count(&:weathered?),
                  pristine:          @formations.values.count(&:pristine?),
                  average_depth:     average_depth,
                  average_integrity: average_integrity,
                  deepest_channels:  deepest_channels(limit: 3),
                  most_eroded:       most_eroded(limit: 3)
                }
              end

              def get_formation(formation_id)
                formation = @formations[formation_id]
                unless formation
                  log.warn('action=get_formation reason=formation_not_found')
                  return { found: false }
                end

                { found: true, formation: formation.to_h }
              end

              def formation_count
                @formations.size
              end

              def channel_count
                @channels.size
              end

              private

              def average_depth
                return 0.0 if @formations.empty?

                (@formations.values.sum(&:erosion_depth) / @formations.size.to_f).round(10)
              end

              def average_integrity
                return 1.0 if @formations.empty?

                (@formations.values.sum(&:integrity) / @formations.size.to_f).round(10)
              end

              def find_channel(formation_id, agent)
                @channels.values.find { |c| c.formation_id == formation_id && c.agent == agent }
              end
            end
          end
        end
      end
    end
  end
end
