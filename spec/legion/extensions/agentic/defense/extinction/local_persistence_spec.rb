# frozen_string_literal: true

require 'sequel'
require 'sequel/extensions/migration'

require 'legion/extensions/agentic/defense/extinction/helpers/levels'
require 'legion/extensions/agentic/defense/extinction/helpers/protocol_state'

RSpec.describe Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState do
  let(:db) do
    conn = Sequel.sqlite
    path = Legion::Data::Local.registered_migrations.fetch(:extinction)
    Sequel::TimestampMigrator.new(conn, path).run
    conn
  end

  before do
    allow(Legion::Data::Local).to receive_messages(connection: db, connected?: true)
  end

  after { db.disconnect }

  describe 'durable containment revision' do
    it 'loads the full snapshot and applies a reduced history limit on the next authorized transition' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'one')
      state.escalate(level: 2, authority: :governance_council, reason: 'two')
      state.escalate(level: 3, authority: :council_plus_executive, reason: 'three')
      state.deescalate(target_level: 2, authority: :council_plus_executive, reason: 'partial')
      saved = db[:extinction_state].first

      Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: { history_limit: 3 } } } }) do
        restored = described_class.new
        expect(restored.history.size).to eq(4)
        expect(restored.deescalate(target_level: 1, authority: :unknown, reason: 'denied')).to eq(:insufficient_authority)
        expect(db[:extinction_state].first).to eq(saved)
        expect(restored.deescalate(target_level: 1, authority: :governance_council, reason: 'partial')).to eq(:deescalated)
      end

      current = described_class.new
      expect(current.history.map { |entry| entry[:level] }).to eq([3, 2, 1])
      expect(current.history.first[:action]).to eq(:escalate)
      expect(current.revision).to eq(5)
      expect(current.to_h).to include(current_level: 1, active: true, history_size: 3)
    end

    it 'validates older history even beyond the configured retention limit' do
      valid = { action: 'escalate', authority: 'governance_council', at: Time.now.utc.iso8601 }
      history = Legion::JSON.dump([nil, valid, valid, valid])
      db[:extinction_state].insert(id: 1, current_level: 2, active: true, history: history, revision: 4)
      Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: { history_limit: 3 } } } }) do
        expect { described_class.new }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState)
      end
      expect(db[:extinction_state].first).to include(history: history, revision: 4, current_level: 2)
    end

    it 'rejects malformed history without disclosing stored values or overwriting the record' do
      row = db[:extinction_state]
      row.insert(id: 1, current_level: 2, active: true, history: '[]', revision: 3)
      invalid_date = Legion::JSON.dump([{ action: 'escalate', authority: 'governance_council', at: 'private fixture' }])
      ['private fixture', '{}', '[null]', invalid_date].each do |history|
        row.update(history: history)
        expect { described_class.new }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState) do |error|
          expect(error.message).not_to include('private fixture')
          expect(error.cause).to be_nil
        end
        expect(row.first).to include(history: history, current_level: 2, revision: 3)
      end
    end

    it 'records a temporary restriction even when the final level matches the starting level' do
      state = described_class.new
      expect(state.revision).to eq(0)
      state.escalate(level: 1, authority: :governance_council, reason: 'fixture')
      expect(db[:extinction_state].first).to include(revision: 1, current_level: 1, active: true)
      state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
      expect(described_class.new.revision).to eq(2)
      expect(db[:extinction_state].first).to include(revision: 2, current_level: 0, active: false)
    end

    it 'rejects a stale writer even when a restriction was raised and lifted between reads' do
      state = described_class.new
      state.save_to_local
      stale = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'fixture')
      state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
      expect { stale.save_to_local }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::StaleState)
      expect(stale.revision).to eq(state.revision)
      expect(stale.history.size).to eq(2)
    end

    it 'does not report a lifted restriction or retain an uncommitted change on a failed write' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'fixture')
      db.run('PRAGMA query_only=ON')
      expect(state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')).to eq(:persistence_failed)
      expect(state.to_h).to include(current_level: 1, active: true, history_size: 1)
      expect(state.revision).to eq(1)
      expect(described_class.new.current_level).to eq(1)
    end

    it 'stops accepting memory-only changes if the database disconnects after startup' do
      state = described_class.new
      allow(Legion::Data::Local).to receive(:connected?).and_return(false)
      expect(state.escalate(level: 1, authority: :governance_council, reason: 'fixture')).to eq(:persistence_failed)
      expect(state.to_h).to include(current_level: 0, active: false, history_size: 0)
    end

    it 'refuses a write when the database reports no affected rows' do
      state = described_class.new
      state.save_to_local
      db.run('CREATE TRIGGER skip_update BEFORE UPDATE ON extinction_state BEGIN SELECT RAISE(IGNORE); END')
      expect do
        state.escalate(level: 1, authority: :governance_council, reason: 'fixture')
      end.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState)
      expect(state.current_level).to eq(0)
      expect(state.history).to be_empty
      expect(state.revision).to eq(1)
    end

    it 'refuses to overwrite a stronger level recorded by another process' do
      stale = described_class.new
      db[:extinction_state].insert(id: 1, current_level: 4, active: true, history: '[]', revision: 7)
      expect { stale.save_to_local }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::StaleState)
      expect(stale.current_level).to eq(4)
      expect(db[:extinction_state].first).to include(revision: 7, current_level: 4)
    end

    it 'does not treat a corrupted or inconsistent row as level zero' do
      db[:extinction_state].insert(id: 1, current_level: 2, active: false, history: '[]')
      expect { described_class.new }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState)
      db[:extinction_state].where(id: 1).update(active: true, revision: -1)
      expect { described_class.new }.to raise_error(Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState::InvalidState)
    end
  end

  describe 'save and load round-trip' do
    it 'persists current_level via save_to_local and restores it on a new instance' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'test threat')
      state.save_to_local

      restored = described_class.new
      expect(restored.current_level).to eq(1)
    end

    it 'persists active flag' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'threat')
      state.save_to_local

      restored = described_class.new
      expect(restored.active).to be true
    end

    it 'persists history entries' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'threat')
      state.save_to_local

      restored = described_class.new
      expect(restored.history.size).to eq(1)
      expect(restored.history.first[:action]).to eq(:escalate)
      expect(restored.history.first[:level]).to eq(1)
      expect(restored.history.first[:reason]).to eq('threat')
    end

    it 'restores history :at as a Time object' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'threat')
      state.save_to_local

      restored = described_class.new
      expect(restored.history.first[:at]).to be_a(Time)
    end

    it 'saves and loads an inactive protocol at level 0' do
      state = described_class.new
      # state is at level 0, no escalation
      state.save_to_local

      restored = described_class.new
      expect(restored.current_level).to eq(0)
      expect(restored.active).to be false
    end

    it 'updates the existing row on a second save rather than inserting a duplicate' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'first')
      state.save_to_local

      state.escalate(level: 2, authority: :governance_council, reason: 'second')
      state.save_to_local

      expect(db[:extinction_state].count).to eq(1)

      restored = described_class.new
      expect(restored.current_level).to eq(2)
    end
  end

  describe 'level-4 irreversibility across restarts' do
    it 'starts at level 4 when DB contains level 4' do
      # Directly insert a level-4 row to simulate a previous escalation
      db[:extinction_state].insert(
        id:            1,
        current_level: 4,
        active:        true,
        history:       '[]',
        updated_at:    Time.now.utc
      )

      state = described_class.new
      expect(state.current_level).to eq(4)
    end

    it 'cannot be de-escalated after reloading level 4 from DB' do
      db[:extinction_state].insert(
        id:            1,
        current_level: 4,
        active:        true,
        history:       '[]',
        updated_at:    Time.now.utc
      )

      state = described_class.new
      result = state.deescalate(target_level: 0, authority: :physical_keyholders, reason: 'trying to escape')
      expect(result).to eq(:irreversible)
    end

    it 'restores the persisted level on a fresh instance' do
      db[:extinction_state].insert(
        id:            1,
        current_level: 3,
        active:        true,
        history:       '[]',
        updated_at:    Time.now.utc
      )

      state = described_class.new
      expect(state.current_level).to eq(3)
    end
  end

  describe 'graceful no-op when Local is not connected' do
    before do
      allow(Legion::Data::Local).to receive_messages(connection: nil, connected?: false)
    end

    it 'initializes normally when Local is disconnected' do
      state = described_class.new
      expect(state.current_level).to eq(0)
      expect(state.active).to be false
      expect(state.history).to eq([])
    end

    it 'save_to_local returns nil without raising when disconnected' do
      state = described_class.new
      expect { state.save_to_local }.not_to raise_error
    end

    it 'does not mutate state during save_to_local when disconnected' do
      state = described_class.new
      state.escalate(level: 1, authority: :governance_council, reason: 'test')
      state.save_to_local
      expect(state.current_level).to eq(1)
    end
  end
end
