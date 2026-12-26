# frozen_string_literal: true

$LOADED_FEATURES << 'legion/extensions/actors/every'

require 'legion/extensions/agentic/defense/bias/actors/update'
require 'legion/extensions/agentic/defense/confabulation/actors/decay'
require 'legion/extensions/agentic/defense/dissonance/actors/update'
require 'legion/extensions/agentic/defense/epistemic_vigilance/actors/update'
require 'legion/extensions/agentic/defense/erosion/actors/weather'
require 'legion/extensions/agentic/defense/error_monitoring/actors/tick'
require 'legion/extensions/agentic/defense/immune_response/actors/decay'
require 'legion/extensions/agentic/defense/whirlpool/actors/tick'

RSpec.describe Legion::Extensions::Agentic::Defense do
  [
    [Legion::Extensions::Agentic::Defense::Bias::Actor::Update, :bias, :update_interval_seconds, 60],
    [Legion::Extensions::Agentic::Defense::Confabulation::Actor::Decay, :confabulation, :decay_interval_seconds, 300],
    [Legion::Extensions::Agentic::Defense::Dissonance::Actor::Update, :dissonance, :update_interval_seconds, 300],
    [Legion::Extensions::Agentic::Defense::EpistemicVigilance::Actor::Update, :epistemic_vigilance, :update_interval_seconds, 300],
    [Legion::Extensions::Agentic::Defense::Erosion::Actor::Weather, :erosion, :weather_interval_seconds, 600],
    [Legion::Extensions::Agentic::Defense::ErrorMonitoring::Actor::Tick, :error_monitoring, :tick_interval_seconds, 15],
    [Legion::Extensions::Agentic::Defense::ImmuneResponse::Actor::Decay, :immune_response, :decay_interval_seconds, 300],
    [Legion::Extensions::Agentic::Defense::Whirlpool::Actor::Tick, :whirlpool, :tick_interval_seconds, 60]
  ].each do |timer, section, key, default|
    describe "#{section}.#{key}" do
      subject(:actor) { timer.allocate }

      it 'uses the configured interval without changing the default or dispatch policy' do
        expect(actor.time).to eq(default)
        policy = { section => { key => 17.5 } }
        Legion::Settings.with_overlay(extensions: { agentic: { defense: policy } }) do
          expect(actor.time).to eq(17.5)
          expect(actor.use_runner?).to be(false)
          expect(actor.run_now?).to be(false)
          expect(actor.runner_class.public_method(actor.runner_function)).to be_a(Method)
        end
        expect(actor.time).to eq(default)
      end

      it 'rejects invalid intervals before starting the timer' do
        [nil, false, '17', 0, -1, Float::INFINITY, Float::NAN].each do |value|
          policy = { section => { key => value } }
          Legion::Settings.with_overlay(extensions: { agentic: { defense: policy } }) do
            expect { actor.time }.to raise_error(ArgumentError, /#{key}/)
          end
        end
      end

      it 'rejects a malformed settings section' do
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { section => false } } }) do
          expect { actor.time }.to raise_error(ArgumentError, /#{key}/)
        end
      end
      it 'rejects a malformed settings root' do
        Legion::Settings.with_overlay(extensions: { agentic: { defense: false } }) do
          expect { actor.time }.to raise_error(ArgumentError, /#{key}/)
        end
      end
    end
  end
end
