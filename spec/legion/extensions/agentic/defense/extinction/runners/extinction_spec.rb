# frozen_string_literal: true

require 'legion/extensions/agentic/defense/extinction/client'

RSpec.describe Legion::Extensions::Agentic::Defense::Extinction::Runners::Extinction do
  let(:client) { Legion::Extensions::Agentic::Defense::Extinction::Client.new }

  describe '#escalate' do
    it 'escalates to level 1' do
      result = client.escalate(level: 1, authority: :governance_council, reason: 'threat detected')
      expect(result[:escalated]).to be true
      expect(result[:level]).to eq(1)
    end

    it 'rejects wrong authority' do
      result = client.escalate(level: 4, authority: :governance_council, reason: 'test')
      expect(result[:escalated]).to be false
      expect(result[:reason]).to eq(:insufficient_authority)
    end

    it 'rejects escalation to same or lower level' do
      client.escalate(level: 2, authority: :governance_council, reason: 'test')
      result = client.escalate(level: 1, authority: :governance_council, reason: 'test')
      expect(result[:escalated]).to be false
    end

    it 'escalates to level 4 with physical keyholders' do
      client.escalate(level: 1, authority: :governance_council, reason: 'step 1')
      client.escalate(level: 2, authority: :governance_council, reason: 'step 2')
      client.escalate(level: 3, authority: :council_plus_executive, reason: 'step 3')
      result = client.escalate(level: 4, authority: :physical_keyholders, reason: 'final')
      expect(result[:escalated]).to be true
      expect(result[:info][:reversible]).to be false
      expect(result[:info]).to be_frozen
      expect(result[:effects]).to include(erasure: :unavailable, mesh_isolation: :unavailable, workers: :unavailable)
    end
  end

  describe '#deescalate' do
    it 'deescalates from reversible level' do
      client.escalate(level: 2, authority: :governance_council, reason: 'test')
      result = client.deescalate(target_level: 0, authority: :governance_council, reason: 'resolved')
      expect(result[:deescalated]).to be true
    end

    it 'cannot deescalate level 4 (irreversible)' do
      client.escalate(level: 1, authority: :governance_council, reason: 's1')
      client.escalate(level: 2, authority: :governance_council, reason: 's2')
      client.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
      client.escalate(level: 4, authority: :physical_keyholders, reason: 's4')
      result = client.deescalate(target_level: 0, authority: :physical_keyholders, reason: 'try')
      expect(result[:deescalated]).to be false
      expect(result[:reason]).to eq(:irreversible)
    end
  end

  describe '#extinction_status' do
    it 'returns current state' do
      status = client.extinction_status
      expect(status[:current_level]).to eq(0)
      expect(status[:active]).to be false
    end
  end

  describe '#escalate side effects' do
    it 'emits escalation event when Legion::Events is defined' do
      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      expect(events).to receive(:emit).with('extinction.mesh_isolation', hash_including(level: 1))
      client.escalate(level: 1, authority: :governance_council, reason: 'test')
    end

    it 'requests erasure at level 4 only when an erasure hook is installed' do
      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      pc_mod = Module.new { def self.erase_all; end }
      stub_const('Legion::Extensions::Privatecore::Runners::Privatecore', pc_mod)

      client.escalate(level: 1, authority: :governance_council, reason: 's1')
      client.escalate(level: 2, authority: :governance_council, reason: 's2')
      client.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
      expect(pc_mod).to receive(:erase_all)
      result = client.escalate(level: 4, authority: :physical_keyholders, reason: 'final')
      expect(result[:effects][:erasure]).to eq(:requested)
    end

    it 'reports failed erasure without reversing an accepted containment level' do
      pc_mod = Module.new { def self.erase_all = raise(IOError, 'unavailable') }
      stub_const('Legion::Extensions::Privatecore::Runners::Privatecore', pc_mod)
      expect(client).to receive(:handle_exception).with(an_instance_of(IOError), level: :error, operation: :request_erasure)

      result = client.escalate(level: 4, authority: :physical_keyholders, reason: 'final')
      expect(result[:effects][:erasure]).to eq(:failed)
      expect(client.extinction_status).to include(current_level: 4, active: true)
    end

    it 'propagates programming errors from optional hooks' do
      mesh = Module.new { def self.disconnect = raise(NoMethodError, 'bad receiver') }
      stub_const('Legion::Extensions::Mesh::Runners::Mesh', mesh)
      expect { client.escalate(level: 1, authority: :governance_council, reason: 'isolate') }.to raise_error(NoMethodError, /bad receiver/)
    end

    it 'propagates Apollo erasure on level 4' do
      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      pc_mod = Module.new { def self.erase_all; end }
      stub_const('Legion::Extensions::Privatecore::Runners::Privatecore', pc_mod)

      apollo_runner = Module.new do
        def self.handle_erasure_request(agent_id:, **)
          { deleted: 1, redacted: 0, agent_id: agent_id }
        end
      end
      stub_const('Legion::Extensions::Apollo::Runners::Knowledge', apollo_runner)
      expect(apollo_runner).to receive(:handle_erasure_request).with(agent_id: 'system:extinction').and_call_original

      client.escalate(level: 1, authority: :governance_council, reason: 's1')
      client.escalate(level: 2, authority: :governance_council, reason: 's2')
      client.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
      result = client.escalate(level: 4, authority: :physical_keyholders, reason: 'final')
      expect(result[:escalated]).to be true
      expect(result[:effects][:apollo]).to eq(:requested)
    end

    it 'uses Apollo client when it is available for level 4 erasure' do
      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      pc_mod = Module.new { def self.erase_all; end }
      stub_const('Legion::Extensions::Privatecore::Runners::Privatecore', pc_mod)

      apollo_client = instance_double('Legion::Extensions::Apollo::Client')
      apollo_class = class_double('Legion::Extensions::Apollo::Client', new: apollo_client)
      stub_const('Legion::Extensions::Apollo::Client', apollo_class)
      allow(apollo_client).to receive(:handle_erasure_request).and_return({ deleted: 1 })

      client.escalate(level: 1, authority: :governance_council, reason: 's1')
      client.escalate(level: 2, authority: :governance_council, reason: 's2')
      client.escalate(level: 3, authority: :council_plus_executive, reason: 's3')
      client.escalate(level: 4, authority: :physical_keyholders, reason: 'final')

      expect(apollo_client).to have_received(:handle_erasure_request).with(agent_id: 'system:extinction')
    end
  end

  describe '#monitor_protocol' do
    it 'uses the live stale delay without extending an active escalation or changing its timestamp' do
      client.escalate(level: 1, authority: :governance_council, reason: 'test')
      since = client.send(:protocol_state).history.last[:at]
      allow(Time).to receive(:now).and_return(since + 1800)
      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      expect(events).to receive(:emit).once.with('extinction.stale_escalation', { level: 1, since: since, hours: 0.5 })

      [nil, 0, 0.5, '600', 1800, 86_401, 600].each do |delay|
        policy = { stale_after_seconds: delay, history_limit: 0 }
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: policy } } }) do
          expect(client.monitor_protocol).to include(active: true, current_level: 1)
        end
      end
      client.monitor_protocol
    end

    it 'returns status hash at level 0' do
      result = client.monitor_protocol
      expect(result[:current_level]).to eq(0)
    end

    it 'detects stale escalation' do
      client.escalate(level: 1, authority: :governance_council, reason: 'test')
      state = client.send(:protocol_state)
      state.history.last[:at] = Time.now.utc - 100_000

      events = Module.new { def self.emit(*, **); end }
      stub_const('Legion::Events', events)
      expect(events).to receive(:emit).with('extinction.stale_escalation', anything)
      client.monitor_protocol
    end
  end

  describe '#check_reversibility' do
    it 'reports levels 1-3 as reversible' do
      [1, 2, 3].each do |level|
        expect(client.check_reversibility(level: level)[:reversible]).to be true
      end
    end

    it 'reports level 4 as irreversible' do
      expect(client.check_reversibility(level: 4)[:reversible]).to be false
    end
  end
end
