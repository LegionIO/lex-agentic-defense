# frozen_string_literal: true

RSpec.describe Legion::Extensions::Agentic::Defense::Immunology::Helpers::Constants do
  describe 'immunology defaults' do
    it 'retains the original resistance settings and storage limits' do
      expect(Legion::Extensions::Agentic::Defense.default_settings[:immunology]).to include(
        initial_resistance: 0.5, resistance_boost: 0.1, resistance_decay: 0.02, max_threats: 500, max_antibodies: 200
      )
    end
  end

  describe 'THREAT_LABELS' do
    { 0.9 => :critical, 0.7 => :severe, 0.5 => :moderate, 0.3 => :low, 0.1 => :negligible }.each do |score, label|
      it "labels #{score} as #{label}" do
        threat = Legion::Extensions::Agentic::Defense::Immunology::Helpers::Threat.new(
          source: 'test', tactic: :gaslighting, content_hash: 'fixture', threat_level: score
        )
        expect(threat.threat_label).to eq(label)
      end
    end
  end

  describe 'IMMUNITY_LABELS' do
    { 0.9 => :immune, 0.7 => :resistant, 0.5 => :normal, 0.3 => :vulnerable, 0.1 => :compromised }.each do |score, label|
      it "labels #{score} as #{label}" do
        config = { initial_resistance: score, resistance_weight: 1 }
        Legion::Settings.with_overlay(extensions: { agentic: { defense: { immunology: config } } }) do
          expect(Legion::Extensions::Agentic::Defense::Immunology::Helpers::ImmuneEngine.new.immunity_label).to eq(label)
        end
      end
    end
  end

  describe 'MANIPULATION_TACTICS' do
    it 'has 10 tactics' do
      expect(described_class::MANIPULATION_TACTICS.size).to eq(10)
    end

    it 'includes authority_appeal' do
      expect(described_class::MANIPULATION_TACTICS).to include(:authority_appeal)
    end

    it 'includes gaslighting' do
      expect(described_class::MANIPULATION_TACTICS).to include(:gaslighting)
    end
  end
end
