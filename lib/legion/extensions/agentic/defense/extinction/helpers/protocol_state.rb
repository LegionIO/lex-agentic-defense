# frozen_string_literal: true

require 'monitor'
require 'time'
require 'legion/logging'
require 'legion/data/helper'
require 'legion/data/local'
require 'legion/json'
require 'legion/extensions/agentic/defense/extinction/helpers/levels'
require 'legion/extensions/agentic/defense/settings'

# The standalone client and the hosted runner both load this persistence owner.
Legion::Data::Local.register_migrations(name: :extinction, path: File.expand_path('../local_migrations', __dir__))

module Legion
  module Extensions
    module Agentic
      module Defense
        module Extinction
          module Helpers
            class ProtocolState
              include Legion::Data::Helper
              include Legion::JSON::Helper

              class InvalidState < IOError; end
              class StaleState < IOError; end

              ACTIONS = %w[escalate deescalate].freeze

              attr_reader :current_level, :history, :active, :revision

              def initialize(**)
                @monitor = Monitor.new
                @current_level = 0
                @active = false
                @history = []
                @revision = 0
                @durable = local_data_connected?
                log.debug { "action=initialize durable=#{@durable}" }
                load_from_local
              end

              def escalate(level:, authority:, reason:, **)
                authority = authority.to_sym if authority.is_a?(String)
                return :invalid_level unless level.is_a?(Integer) && Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.valid_level?(level)

                @monitor.synchronize do
                  return :already_at_or_above if level <= @current_level
                  return :insufficient_authority unless authority == Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.required_authority(level)

                  transition(action: :escalate, level: level, authority: authority, reason: reason)
                end
              end

              def deescalate(target_level:, authority:, reason:, **)
                authority = authority.to_sym if authority.is_a?(String)

                @monitor.synchronize do
                  return :not_active unless @active
                  return :invalid_target unless target_level.is_a?(Integer) && target_level >= 0 && target_level < @current_level
                  return :irreversible unless Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.reversible?(@current_level)
                  unless authority == Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.required_authority(@current_level)
                    return :insufficient_authority
                  end

                  transition(action: :deescalate, level: target_level, authority: authority, reason: reason)
                end
              end

              def to_h(**)
                @monitor.synchronize do
                  {
                    current_level: @current_level,
                    active:        @active,
                    level_info:    Legion::Extensions::Agentic::Defense::Extinction::Helpers::Levels.level_info(@current_level),
                    history_size:  @history.size
                  }
                end
              end

              # A long-lived actor can observe transitions made by other clients.
              # Read the status and alert timestamp from the same revision.
              def current_snapshot(**)
                @monitor.synchronize do
                  load_from_local
                  escalation = @history.reverse_each.find { |entry| entry[:action] == :escalate }
                  { status: to_h, since: escalation&.fetch(:at) }
                end
              end

              def save_to_local(**)
                @monitor.synchronize { persist_snapshot }
              end

              private

              def transition(action:, level:, authority:, reason:)
                original = [@current_level, @active, @history]
                config = Legion::Extensions::Agentic::Defense.settings
                limits = config[:extinction] if config.is_a?(Hash)
                limit = limits[:history_limit] if limits.is_a?(Hash)
                range = Legion::Extensions::Agentic::Defense::HISTORY_RANGE
                limit = range.end unless limit.is_a?(Integer) && range.cover?(limit)
                record = { action: action, level: level, authority: authority, reason: reason, at: Time.now.utc }
                attempted = (@history + [record]).last(limit)
                @current_level = level
                @active = level.positive?
                @history = attempted
                committed = save_to_local != false
                return :persistence_failed unless committed

                action == :escalate ? :escalated : :deescalated
              ensure
                # A stale write reloads the newer history. Preserve that state.
                @current_level, @active, @history = original if !committed && @history.equal?(attempted)
              end

              def persist_snapshot
                return @durable ? false : nil unless local_data_connected?

                @durable = true
                payload = {
                  current_level: @current_level,
                  active:        @active,
                  history:       json_dump(@history.map { |h| h.merge(at: h[:at].iso8601(6)) }),
                  revision:      @revision + 1,
                  updated_at:    Time.now.utc
                }
                database = local_data_connection || raise(IOError, 'Local containment store disconnected')
                write_snapshot(db: database, payload: payload)
                @revision = payload[:revision]
                @persisted_level = @current_level
                true
              rescue Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::StaleState,
                     Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState => e
                load_from_local if e.is_a?(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::StaleState)
                raise e
              rescue Sequel::Error, IOError => e
                raise if @current_level >= 4

                report = IOError.new('Local containment write failed')
                report.set_backtrace(Array(e.backtrace_locations).map do |frame|
                  "#{File.basename(frame.path)}:#{frame.lineno}:in '#{frame.base_label}'"
                end)
                handle_exception(report, level: :error, operation: :save_to_local, error_type: e.class.name)
                false
              end

              def load_from_local
                return unless local_data_connected?

                @durable = true
                database = local_data_connection || raise(IOError, 'Local containment store disconnected')
                row = local_snapshot(db: database)
                return unless row

                history = parse_history(row[:history])
                @revision = row[:revision]
                @current_level = @persisted_level = row[:current_level]
                @active = @current_level.positive?
                @history = history
                true
              end

              def local_snapshot(db:)
                require 'legion/extensions/agentic/defense/extinction/local_models/state'

                rows = Legion::Data::Model::Local::Extinction::State.current_rows(database: db, history: true)
                return if rows.empty?

                row = rows.first
                valid = rows.one? && row[:id].eql?(1) && row[:revision].is_a?(Integer) && row[:revision] >= 0 &&
                        row[:current_level].is_a?(Integer) && row[:current_level].between?(0, 4) &&
                        row[:active].eql?(row[:current_level].positive? ? 1 : 0)
                raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState, 'invalid local containment state' unless valid

                row
              end

              # The row belongs to this installation. A stale process must not
              # lower a newer restriction or miss a restrict-then-lift cycle.
              def write_snapshot(db:, payload:)
                db.transaction(mode: :immediate, savepoint: true) do
                  previous = local_snapshot(db: db)
                  unless previous&.fetch(:current_level) == @persisted_level && (previous.nil? || previous[:revision] == @revision)
                    raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::StaleState, 'local containment state changed'
                  end

                  states = Legion::Data::Model::Local::Extinction::State.on(database: db)
                  saved = previous ? states.where(id: 1, revision: @revision).update(payload) : states.insert(id: 1, **payload)
                  # An ignored SQLite insert may return an earlier insert's ID.
                  written = local_snapshot(db: db)
                  unless saved == 1 && written&.slice(:revision, :current_level, :history) == payload.slice(:revision, :current_level, :history)
                    raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState,
                          'local containment write not acknowledged'
                  end
                end
              end

              def parse_history(raw)
                return [] if raw.nil? || raw == ''
                unless raw.is_a?(String)
                  raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState,
                        'invalid local containment history'
                end

                parsed = json_load(raw)
                unless parsed.is_a?(Array)
                  raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState,
                        'invalid local containment history'
                end

                parsed.map do |entry|
                  valid = entry.is_a?(Hash) && ACTIONS.include?(entry[:action]) &&
                          entry[:authority].is_a?(String) && entry[:at].is_a?(String)
                  raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState, 'invalid local containment record' unless valid

                  entry.merge(action: entry[:action].to_sym, authority: entry[:authority].to_sym, at: history_time(entry[:at]))
                end
              rescue Legion::JSON::ParseError => e
                raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState, 'invalid local containment history', e.backtrace,
                      cause: nil
              end

              # Both the previous Time#to_s format and ISO 8601 timestamps are valid.
              def history_time(value)
                Time.parse(value)
              rescue ArgumentError => e
                raise Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState, 'invalid local containment timestamp',
                      e.backtrace, cause: nil
              end
            end
          end
        end
      end
    end
  end
end
