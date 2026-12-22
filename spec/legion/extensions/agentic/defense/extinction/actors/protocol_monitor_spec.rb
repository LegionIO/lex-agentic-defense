# frozen_string_literal: true

# The host's Every test double is already provided by spec_helper.
$LOADED_FEATURES << 'legion/extensions/actors/every'

require 'legion/extensions/agentic/defense/extinction/actors/protocol_monitor'

RSpec.describe Legion::Extensions::Agentic::Defense::Extinction::Actor::ProtocolMonitor do
  subject(:actor) { described_class.new }

  describe '#runner_class' do
    it { expect(actor.runner_class).to eq Legion::Extensions::Agentic::Defense::Extinction::Runners::Extinction }
  end

  describe '#runner_function' do
    it { expect(actor.runner_function).to eq 'monitor_protocol' }

    it 'targets a callable operation for manual dispatch' do
      expect(actor.runner_class.public_send(actor.runner_function)).to include(current_level: 0, active: false)
    end
  end

  describe '#time' do
    it { expect(actor.time).to eq 300 }

    it 'uses the configured interval and keeps the default for unsafe values' do
      [15, 0, -1, 3.5, '30', 301].each do |interval|
        policy = { monitor_interval_seconds: interval }
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: policy } } }) do
          expect(actor.time).to eq(interval == 15 ? 15 : 300)
        end
      end
      expect(actor.time).to eq(300)
    end
  end

  describe '#run_now?' do
    it { expect(actor.run_now?).to be false }

    it 'starts immediately only when explicitly enabled' do
      [true, false, 'true', 1].each do |enabled|
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { extinction: { monitor_on_start: enabled } } } }) do
          expect(actor.run_now?).to eq(enabled == true)
        end
      end
    end
  end

  describe '#use_runner?' do
    it { expect(actor.use_runner?).to be false }
  end

  describe '#check_subtask?' do
    it { expect(actor.check_subtask?).to be false }
  end

  describe '#generate_task?' do
    it { expect(actor.generate_task?).to be false }
  end
end
