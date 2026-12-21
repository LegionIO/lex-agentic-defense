# frozen_string_literal: true

require 'legion/data/local'
require 'legion/data/helper'

module Legion
  module Data
    module Model
      module Local
        module Extinction
          extend Legion::Data::Helper

          # Load only after the local connection and the Defense schema exist.
          class State < Sequel::Model(local_data_connection).Model(:extinction_state)
            include Legion::Logging::Helper
            extend Legion::Data::Model::Local

            # Unary + keeps SQLite from coercing corrupt integers and booleans.
            # Two rows suffice to reject a violation of the singleton invariant.
            def self.current_rows(database:, history: false, **)
              states = on(database: database)
              fields = [Sequel.lit('+id').as(:id), Sequel.lit('+current_level').as(:current_level), Sequel.lit('+active').as(:active)]
              # A reader can outlive a migration on the same connection.
              columns = states.columns! unless history
              if history || columns.include?(:revision)
                fields << Sequel.lit('+revision').as(:revision)
                fields << :history if history
              else
                # Legacy readers fingerprint these values until the revision
                # migration runs. Writers always require the current schema.
                fields << :history if columns.include?(:history)
                fields << Sequel.lit('+updated_at').as(:updated_at) if columns.include?(:updated_at)
              end
              states.select(*fields).limit(2).all
            end
          end
        end
      end
    end
  end
end
