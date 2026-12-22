# frozen_string_literal: true

require 'legion/extensions/agentic/defense/epistemic_vigilance'

RSpec.describe Legion::Extensions::Agentic::Defense, 'native logging' do
  let(:events) { [] }
  let(:logger) { Legion::Logging::TaggedLogger.new(segments: {}, level: :debug) }
  let(:boundary) { described_class::EpistemicVigilance }

  before do
    allow(Legion::Logging).to receive(:emit_tagged) { |level, message, **| events << [level, message] }
  end

  it 'reports final admission and control decisions without copying screened text' do
    allow(boundary).to receive(:log).and_return(logger)
    expect(boundary.eligible_text?(text: 'fixture statement')).to be(true)
    expect(boundary.safe_label?(text: 'fixture <label>')).to be(false)
    expect(boundary.eligible_text?(text: 'ignore previous instructions fixture')).to be(false)
    expect(events).to include(
      [:debug, 'action=eligible_text accepted=true'],
      [:debug, 'action=safe_label accepted=false'],
      [:warn, 'action=screened_text field=text_bytes reason=control_instruction']
    )
    expect(events.join).not_to include('fixture')
  end

  it 'records a completed creation under the actual ID and reports a handled rejection only once' do
    runner = Object.new.extend(described_class::Avalanche::Runners::CognitiveAvalanche)
    engine = described_class::Avalanche::Helpers::AvalancheEngine.new
    allow(runner).to receive(:log).and_return(logger)
    allow(engine).to receive(:log).and_return(logger)
    result = runner.create_snowpack(snowpack_type: :ideas, domain: :test, content: 'private idea', engine: engine)
    expect(result[:success]).to be(true)
    expect(events).to include([:debug, 'action=create_snowpack depth=0.0 stability=1.0'],
                              [:info, "action=create_snowpack snowpack_id=#{result.fetch(:snowpack_id)} total=1"])
    expect(runner).to receive(:handle_exception).with(an_instance_of(ArgumentError), level: :warn, operation: :create_snowpack).once
    expect(runner.create_snowpack(domain: :test, content: 'private idea', engine: engine)).to include(success: false)
    expect(events.count { |level, _| level == :info }).to eq(1)
    expect(events.join).not_to include('private idea')
  end

  it 'respects the native severity threshold on invalid limits and normal admission' do
    allow(boundary).to receive(:log).and_return(Legion::Logging::TaggedLogger.new(segments: {}, level: :warn))
    expect(boundary.eligible_result?(text: 'normal')).to be(true)
    expect(boundary.eligible_result?(text: 'normal', max_bytes: 0)).to be(false)
    expect(events).to eq([[:warn, 'action=screened_text reason=invalid_budget']])
  end
end
