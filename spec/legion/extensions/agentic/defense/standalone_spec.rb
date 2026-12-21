# frozen_string_literal: true

require 'open3'
require 'rbconfig'
require 'tmpdir'

RSpec.describe Legion::Extensions::Agentic::Defense do
  it 'registers defaults and local migrations before host discovery, including direct client loads' do
    script = <<~RUBY
      require 'legion/settings'
      path = File.join(Dir.home, 'settings.json')
      File.write(path, Legion::JSON.dump({
        extensions: { agentic: { defense: { conversation_boundary: { label_bytes: 4, max_structured_rows: 0 } }, sibling: { enabled: false } } }
      }))
      Legion::Settings.load(config_file: path, force: true)
      require 'legion/extensions/agentic/defense/extinction/client'
      Legion::Data::Local.setup(database: File.join(Dir.home, 'local.db'))
      begin
        client = Legion::Extensions::Agentic::Defense::Extinction::Client.new
        raise 'missing local migration' unless client.extinction_status[:current_level] == 0
      ensure
        Legion::Data::Local.shutdown
      end

      require 'legion/extensions/agentic/defense'
      boundary = Legion::Extensions::Agentic::Defense::EpistemicVigilance
      raise 'lost sibling' unless Legion::Settings[:extensions][:agentic][:sibling][:enabled] == false
      raise 'lost zero' if boundary.eligible_text?(text: 'key=value')
      raise 'missing defaults' unless boundary.safe_label?(text: 'word')
      raise 'ignored cap' if boundary.safe_label?(text: 'words', max_bytes: 320)

      File.write(path, Legion::JSON.dump({ extensions: { agentic: { defense: { conversation_boundary: { text_bytes: 3 } } } } }))
      Legion::Settings.reload!
      raise 'stale settings' if boundary.eligible_text?(text: 'word')
      raise 'defaults lost on reload' unless boundary.safe_label?(text: 'words')
    RUBY

    Dir.mktmpdir do |home|
      environment = { 'HOME' => home, 'LEGION_DNS_BOOTSTRAP' => 'false' }
      output, status = Open3.capture2e(environment, RbConfig.ruby, '-Ilib', '-e', script)
      expect(status).to be_success, output
    end
  end

  it 'keeps simultaneous conversation settings local to the caller' do
    results = [2, 3].map do |limit|
      Thread.new do
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { conversation_boundary: { label_bytes: limit } } } }) do
          Legion::Extensions::Agentic::Defense::EpistemicVigilance.safe_label?(text: 'abc')
        end
      end
    end
    expect(results.map(&:value)).to eq([false, true])
    expect(Legion::Extensions::Agentic::Defense::EpistemicVigilance.safe_label?(text: 'words')).to be(true)
  end
end
