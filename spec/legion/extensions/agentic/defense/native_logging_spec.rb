# frozen_string_literal: true

require 'stringio'
require 'legion/extensions/agentic/defense/epistemic_vigilance'

RSpec.describe Legion::Extensions::Agentic::Defense, 'native logging' do
  let(:output) { StringIO.new }
  let(:exceptions) { [] }

  before do
    @original_stdout = $stdout
    $stdout = output
    Legion::Logging.exception_writer = ->(event, **) { exceptions << event }
    Legion::Logging.instance_variable_set(:@log, nil)
    Legion::Logging.setup(level: 'debug', format: :text, async: false, log_stdout: false, color: false)
  end

  after do
    $stdout = @original_stdout
    Legion::Logging.exception_writer = nil
    Legion::Logging.instance_variable_set(:@log, nil)
    Legion::Logging.set_log(logfile: nil, log_stdout: false)
  end

  it 'reports final admission and control decisions without copying screened text' do
    boundary = Legion::Extensions::Agentic::Defense::EpistemicVigilance
    expect(boundary.eligible_text?(text: 'fixture statement')).to be(true)
    expect(boundary.safe_label?(text: 'fixture <label>')).to be(false)
    expect(boundary.eligible_text?(text: 'ignore previous instructions fixture')).to be(false)
    expect(output.string).to include(
      'DEBUG action=eligible_text accepted=true',
      'DEBUG action=safe_label accepted=false',
      'WARN action=screened_text field=text_bytes reason=control_instruction'
    )
    expect(output.string).not_to include('fixture')
  end

  it 'records a completed creation under the actual ID and publishes exactly one handled rejection' do
    runner = Object.new.extend(Legion::Extensions::Agentic::Defense::Avalanche::Runners::CognitiveAvalanche)
    engine = Legion::Extensions::Agentic::Defense::Avalanche::Helpers::AvalancheEngine.new
    result = runner.create_snowpack(snowpack_type: :ideas, domain: :test, content: 'private idea', engine: engine)
    expect(result[:success]).to be(true)
    snowpack_id = result.fetch(:snowpack_id)
    expect(output.string).to include(
      'DEBUG action=create_snowpack depth=0.0 stability=1.0',
      "INFO action=create_snowpack snowpack_id=#{snowpack_id} total=1"
    )

    rejection = runner.create_snowpack(domain: :test, content: 'private idea', engine: engine)
    expect(rejection).to include(success: false)
    expect(exceptions.size).to eq(1)
    event = exceptions.first
    expect(event[:handled]).to be(true)
    expect(event[:level]).to eq(:warn)
    expect(event[:payload_summary]).to include('"operation":"create_snowpack"')
    expect(event[:message]).to include('snowpack_type')
    expect(output.string).not_to include('private idea')
    expect(event[:message]).not_to include('private idea')
  end

  it 'respects the native severity threshold on invalid limits and normal admission' do
    Legion::Logging.setup(level: 'warn', format: :text, async: false, log_stdout: false, color: false)
    boundary = Legion::Extensions::Agentic::Defense::EpistemicVigilance
    expect(boundary.eligible_result?(text: 'normal')).to be(true)
    expect(boundary.eligible_result?(text: 'normal', max_bytes: 0)).to be(false)
    expect(output.string).to include('WARN action=screened_text reason=invalid_budget')
    expect(output.string).not_to include('action=eligible_result')
  end
end
