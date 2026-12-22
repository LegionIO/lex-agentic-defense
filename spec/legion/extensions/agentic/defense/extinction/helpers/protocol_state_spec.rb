# frozen_string_literal: true

require 'legion/extensions/agentic/defense/extinction/helpers/levels'
require 'legion/extensions/agentic/defense/extinction/helpers/protocol_state'

RSpec.describe Legion::Extensions::Agentic::Defense::Extinction::Helpers::ProtocolState do
  subject(:state) { described_class.new }

  describe '#initialize' do
    it 'starts at level 0' do
      expect(state.current_level).to eq(0)
    end

    it 'starts as inactive' do
      expect(state.active).to be false
    end

    it 'starts with an empty history' do
      expect(state.history).to eq([])
    end
  end

  describe '#escalate' do
    context 'with an invalid level' do
      it 'rejects non-integer input before checking authority' do
        expect(state.escalate(level: 1.0, authority: nil, reason: 'invalid')).to eq(:invalid_level)
        expect(state.history).to be_empty
      end

      it 'returns :invalid_level for level 0' do
        expect(state.escalate(level: 0, authority: :governance_council, reason: 'test')).to eq(:invalid_level)
      end

      it 'returns :invalid_level for level 5' do
        expect(state.escalate(level: 5, authority: :governance_council, reason: 'test')).to eq(:invalid_level)
      end

      it 'does not change current_level on invalid level' do
        state.escalate(level: 99, authority: :governance_council, reason: 'test')
        expect(state.current_level).to eq(0)
      end

      it 'does not add to history on invalid level' do
        state.escalate(level: 99, authority: :governance_council, reason: 'test')
        expect(state.history).to be_empty
      end
    end

    context 'when already at or above the requested level' do
      before { state.escalate(level: 2, authority: :governance_council, reason: 'setup') }

      it 'returns :already_at_or_above for same level' do
        expect(state.escalate(level: 2, authority: :governance_council, reason: 'test')).to eq(:already_at_or_above)
      end

      it 'returns :already_at_or_above for lower level' do
        expect(state.escalate(level: 1, authority: :governance_council, reason: 'test')).to eq(:already_at_or_above)
      end
    end

    context 'with insufficient authority' do
      it 'returns :insufficient_authority for level 1 with wrong authority' do
        result = state.escalate(level: 1, authority: :physical_keyholders, reason: 'test')
        expect(result).to eq(:insufficient_authority)
      end

      it 'returns :insufficient_authority for level 3 with governance_council' do
        state.escalate(level: 1, authority: :governance_council, reason: 'step1')
        state.escalate(level: 2, authority: :governance_council, reason: 'step2')
        result = state.escalate(level: 3, authority: :governance_council, reason: 'test')
        expect(result).to eq(:insufficient_authority)
      end

      it 'returns :insufficient_authority for level 4 with governance_council' do
        result = state.escalate(level: 4, authority: :governance_council, reason: 'test')
        expect(result).to eq(:insufficient_authority)
      end

      it 'does not change level on insufficient authority' do
        state.escalate(level: 1, authority: :physical_keyholders, reason: 'test')
        expect(state.current_level).to eq(0)
      end
    end

    context 'with valid escalation' do
      it 'accepts string authorities from JSON/API callers' do
        result = state.escalate(level: 1, authority: 'governance_council', reason: 'threat')

        expect(result).to eq(:escalated)
        expect(state.history.last[:authority]).to eq(:governance_council)
      end

      it 'returns :escalated for level 1 with governance_council' do
        expect(state.escalate(level: 1, authority: :governance_council, reason: 'threat')).to eq(:escalated)
      end

      it 'updates current_level to 1' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.current_level).to eq(1)
      end

      it 'sets active to true' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.active).to be true
      end

      it 'appends an entry to history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.size).to eq(1)
      end

      it 'records the correct action in history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.last[:action]).to eq(:escalate)
      end

      it 'records the level in history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.last[:level]).to eq(1)
      end

      it 'records the authority in history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.last[:authority]).to eq(:governance_council)
      end

      it 'records the reason in history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.last[:reason]).to eq('threat')
      end

      it 'records a Time in history' do
        state.escalate(level: 1, authority: :governance_council, reason: 'threat')
        expect(state.history.last[:at]).to be_a(Time)
      end

      it 'escalates to level 4 with physical_keyholders after reaching level 3' do
        state.escalate(level: 1, authority: :governance_council, reason: 's1')
        state.escalate(level: 2, authority: :governance_council, reason: 's2')
        state.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
        result = state.escalate(level: 4, authority: :physical_keyholders, reason: 's4')
        expect(result).to eq(:escalated)
        expect(state.current_level).to eq(4)
      end

      it 'accumulates history across multiple escalations' do
        state.escalate(level: 1, authority: :governance_council, reason: 'r1')
        state.escalate(level: 2, authority: :governance_council, reason: 'r2')
        expect(state.history.size).to eq(2)
      end

      it 'calls save_to_local after escalation' do
        expect(state).to receive(:save_to_local)
        state.escalate(level: 1, authority: :governance_council, reason: 'test')
      end

      it 'retains the latest 500 transitions by default' do
        251.times do |index|
          state.escalate(level: 1, authority: :governance_council, reason: index.to_s)
          state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
        end
        expect(state.history.size).to eq(500)
        expect(state.history.first[:reason]).to eq('1')
      end

      it 'keeps containment available when retention settings are malformed or unsafe' do
        [nil, [], { history_limit: 1 }, { history_limit: -1 }, { history_limit: 501 }, { history_limit: '5' }].each do |invalid|
          Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: invalid } } }) do
            expect(state.escalate(level: 1, authority: :governance_council, reason: 'test')).to eq(:escalated)
            expect(state.deescalate(target_level: 0, authority: :governance_council, reason: 'test')).to eq(:deescalated)
          end
        end
        expect(state.history.size).to eq(12)
      end
    end
  end

  describe '#deescalate' do
    context 'when protocol is not active' do
      it 'returns :not_active' do
        expect(state.deescalate(target_level: 0, authority: :governance_council, reason: 'test')).to eq(:not_active)
      end
    end

    context 'when target_level is invalid (not lower than current)' do
      before { state.escalate(level: 2, authority: :governance_council, reason: 'setup') }

      it 'returns :invalid_target when target equals current' do
        result = state.deescalate(target_level: 2, authority: :governance_council, reason: 'test')
        expect(result).to eq(:invalid_target)
      end

      it 'returns :invalid_target when target is above current' do
        result = state.deescalate(target_level: 3, authority: :governance_council, reason: 'test')
        expect(result).to eq(:invalid_target)
      end
    end

    context 'when the target is outside the containment level domain' do
      before { state.escalate(level: 2, authority: :governance_council, reason: 'setup') }

      [-1, 0.5, nil, '0'].each do |target|
        it "rejects #{target.inspect} without changing containment or history" do
          history = state.history.dup

          result = state.deescalate(target_level: target, authority: :governance_council, reason: 'invalid request')

          expect(result).to eq(:invalid_target)
          expect(state.current_level).to eq(2)
          expect(state.active).to be true
          expect(state.history).to eq(history)
        end
      end
    end

    context 'when current level is irreversible (level 4)' do
      before do
        state.escalate(level: 1, authority: :governance_council, reason: 's1')
        state.escalate(level: 2, authority: :governance_council, reason: 's2')
        state.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
        state.escalate(level: 4, authority: :physical_keyholders, reason: 's4')
      end

      it 'returns :irreversible' do
        result = state.deescalate(target_level: 0, authority: :physical_keyholders, reason: 'try')
        expect(result).to eq(:irreversible)
      end

      it 'does not change current_level' do
        state.deescalate(target_level: 0, authority: :physical_keyholders, reason: 'try')
        expect(state.current_level).to eq(4)
      end
    end

    context 'with insufficient authority for deescalation' do
      before do
        state.escalate(level: 1, authority: :governance_council, reason: 's1')
        state.escalate(level: 2, authority: :governance_council, reason: 's2')
        state.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
      end

      it 'rejects wrong authority for level 3' do
        result = state.deescalate(target_level: 0, authority: :governance_council, reason: 'test')
        expect(result).to eq(:insufficient_authority)
      end

      it 'accepts correct authority for level 3' do
        result = state.deescalate(target_level: 0, authority: :council_plus_executive, reason: 'test')
        expect(result).to eq(:deescalated)
      end

      it 'accepts string authority for deescalation' do
        result = state.deescalate(target_level: 0, authority: 'council_plus_executive', reason: 'test')
        expect(result).to eq(:deescalated)
      end
    end

    context 'with valid de-escalation' do
      before { state.escalate(level: 2, authority: :governance_council, reason: 'setup') }

      it 'returns :deescalated' do
        result = state.deescalate(target_level: 1, authority: :governance_council, reason: 'resolved')
        expect(result).to eq(:deescalated)
      end

      it 'updates current_level to the target' do
        state.deescalate(target_level: 1, authority: :governance_council, reason: 'resolved')
        expect(state.current_level).to eq(1)
      end

      it 'remains active when target_level is positive' do
        state.deescalate(target_level: 1, authority: :governance_council, reason: 'resolved')
        expect(state.active).to be true
      end

      it 'becomes inactive when target_level is 0' do
        state.deescalate(target_level: 0, authority: :governance_council, reason: 'fully resolved')
        expect(state.active).to be false
      end

      it 'appends a deescalate entry to history' do
        state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
        last = state.history.last
        expect(last[:action]).to eq(:deescalate)
        expect(last[:level]).to eq(0)
      end

      it 'records the reason in history' do
        state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
        expect(state.history.last[:reason]).to eq('resolved')
      end

      it 'records a Time in the deescalate history entry' do
        state.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
        expect(state.history.last[:at]).to be_a(Time)
      end

      it 'calls save_to_local after deescalation' do
        expect(state).to receive(:save_to_local)
        state.deescalate(target_level: 0, authority: :governance_council, reason: 'test')
      end
    end
  end

  describe '#to_h' do
    it 'returns a hash' do
      expect(state.to_h).to be_a(Hash)
    end

    it 'includes current_level' do
      expect(state.to_h[:current_level]).to eq(0)
    end

    it 'includes active' do
      expect(state.to_h[:active]).to be false
    end

    it 'includes history_size' do
      expect(state.to_h[:history_size]).to eq(0)
    end

    it 'includes level_info as nil when at level 0' do
      expect(state.to_h[:level_info]).to be_nil
    end

    it 'includes non-nil level_info when escalated' do
      state.escalate(level: 1, authority: :governance_council, reason: 'test')
      expect(state.to_h[:level_info]).not_to be_nil
      expect(state.to_h[:level_info][:name]).to eq(:mesh_isolation)
    end

    it 'reflects updated history_size after escalation' do
      state.escalate(level: 1, authority: :governance_council, reason: 'test')
      expect(state.to_h[:history_size]).to eq(1)
    end
  end

  describe '#save_to_local' do
    [NoMethodError, FrozenError, KeyError].each do |error_type|
      it "propagates #{error_type} during persistence" do
        allow(state).to receive(:local_data_connected?).and_return(true)
        allow(state).to receive(:local_data_connection).and_raise(error_type, 'unexpected call')
        expect { state.save_to_local }.to raise_error(error_type, /unexpected call/)
      end
    end

    it 'logs and returns false when persistence fails below level 4' do
      state.instance_variable_set(:@current_level, 2)
      allow(state).to receive(:local_data_connected?).and_return(true)
      failure = IOError.new('disk full')
      failure.instance_variable_set(:@query, 'private query')
      allow(state).to receive(:local_data_connection) { raise failure, cause: RuntimeError.new('private cause') }

      expect(state).to receive(:handle_exception).with(
        an_instance_of(IOError).and(having_attributes(message: 'Local containment write failed')),
        level: :error, operation: :save_to_local, error_type: 'IOError'
      ) do |report, **|
        expect(report.cause).to be_nil
        expect(report.instance_variables).to be_empty
        expect(report.backtrace).to include(a_string_starting_with('protocol_state_spec.rb:'))
        expect(report.backtrace.join).not_to include('private query', __dir__)
      end
      expect(state.save_to_local).to be false
    end

    it 'raises when persistence fails for level 4 erasure state' do
      state.instance_variable_set(:@current_level, 4)
      allow(state).to receive(:local_data_connected?).and_return(true)
      allow(state).to receive(:local_data_connection).and_raise(IOError, 'disk full')
      expect(state).not_to receive(:handle_exception)

      expect { state.save_to_local }.to raise_error(IOError, /disk full/)
    end
  end
end
