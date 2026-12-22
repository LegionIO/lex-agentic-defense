# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table(:extinction_state) do
      add_column :revision, Integer, null: false, default: 0
    end
  end
end
