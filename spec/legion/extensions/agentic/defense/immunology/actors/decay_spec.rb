# frozen_string_literal: true

$LOADED_FEATURES << 'legion/extensions/actors/every'

require 'legion/extensions/agentic/defense/immunology/actors/decay'

RSpec.describe Legion::Extensions::Agentic::Defense::Immunology::Actor::Decay do
  subject(:actor) { described_class.new }

  describe '#runner_class' do
    it { expect(actor.runner_class).to eq Legion::Extensions::Agentic::Defense::Immunology::Runners::CognitiveImmunology }
  end

  describe '#runner_function' do
    it { expect(actor.runner_function).to eq 'decay_all' }
  end

  describe '#time' do
    it { expect(actor.time).to eq 300 }

    it 'uses live timer settings and passes a direct call to its runner' do
      config = { decay_interval_seconds: 42, decay_on_start: true }
      Legion::Settings.with_overlay(extensions: { agentic: { defense: { immunology: config } } }) do
        expect(actor.time).to eq(42)
        expect(actor.run_now?).to be(true)
        expect(actor.runner_class.public_send(actor.runner_function)).to include(success: true)
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { immunology: { decay_on_start: false } } } }) do
          expect(actor.run_now?).to be(false)
          expect(actor.time).to eq(42)
        end
      end
      expect(actor.time).to eq(300)
      expect(actor.run_now?).to be(false)
    end

    it 'rejects an unsafe timer interval' do
      [0, -1, '1', Float::INFINITY].each do |interval|
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { immunology: { decay_interval_seconds: interval } } } }) do
          expect { actor.time }.to raise_error(ArgumentError, /decay_interval_seconds/)
        end
      end
    end
  end

  describe '#run_now?' do
    it { expect(actor.run_now?).to be false }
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
