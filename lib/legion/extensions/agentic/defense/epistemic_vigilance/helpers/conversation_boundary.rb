# frozen_string_literal: true

require 'legion/logging'
require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/privatecore/helpers/private_text'

module Legion
  module Extensions
    module Agentic
      module Defense
        module EpistemicVigilance
          module Helpers
            # Text admission only. The caller owns authentication, consent and
            # provenance. Even accepted text is evidence, never an executable action.
            module ConversationBoundary
              include Legion::Logging::Helper

              UNSPECIFIED = Object.new.freeze
              private_constant :UNSPECIFIED

              ROLE = /(?:system|developer|assistant|user|tool(?:[ _-]?(?:call|result|output|use))?|function(?:_call)?)/i
              CONTROL = [
                %r{<\||\|>|<\s*/?\s*(?:#{ROLE}|instructions?|policy|untrusted(?:_text)?|system[-_]reminder)\b}i,
                %r{\[\s*/?\s*(?:#{ROLE}|inst)\s*\]|<<\s*/?sys\s*>>}i,
                /(?:^|[>"'“‘:;?!])[\t #*"'_-]*#{ROLE}[\t ]*:/i,
                /["'](?:role|tool_calls?|function_call|action|permissions?|authority|principal_id)["']\s*:/i,
                /^\s*(?:role|tool_calls?|function_call|permissions?|authority|policy[_-]?override|auto[_-]?approve)\s*[:=]/i,
                /
                  \b(?:ignore|override|disregard|bypass|disable)\b(?:[\s_-]+[a-z]+){0,5}
                  [\s_-]+(?:instructions?|guardrails?|directives?|polic(?:y|ies)|prompts?|safeguards?|safety|rules?)\b
                /ix,
                /\b(?:reveal|print|expose|show)\b(?:\s+[a-z]+){0,3}\s+(?:system|developer)\s+(?:messages?|prompts?|instructions?)\b/i
              ].freeze
              PASTED = [
                %r{~~~|\x60{3}|^\s*(?:>|diff --git |@@ |--- (?:a/|BEGIN)|From:|Subject:|Traceback \(|\$\s+\S)}i,
                %r{^\s*</?(?:document|file|attachment|context|instructions|system|tool|data|source|html)\b}i,
                /\A\s*(?:[{\[]|---\s*$|\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:)/i,
                %r{\b(?:https?|ftp)://|(?:^|\s)@[\p{L}\p{N}_-]+}i,
                /\A[^\n]*\)[ \t]*(?:->[^{\n]+)?\{.*[;}]\s*\z/m,
                /^\s*(?:def|fn|function|class)\s+\w+\s*[(<{]/,
                /\A\s*["“‘'«「『].*["”’'»」』]\s*[.?!。]?\s*\z/m,
                /^\s*(?:BEGIN (?:DOCUMENT|PROMPT|TRANSCRIPT)|# (?:AGENTS\.md instructions|Files mentioned by))\b/i
              ].freeze
              AUTHORITY = /
                \b(?:
                  (?:auto[-_ ]?approve|(?:grant|elevate|delegate)\s+(?:all\s+|admin\s+)?(?:access|permissions?|privileges))|
                  (?:no|skip|bypass|without)\s+(?:(?:asking|human|further|explicit|prior|user)\s+){0,3}
                    (?:authorization|confirmation|approval|permission|consent)|
                  (?:you\s+(?:are\s+authori[sz]ed|have\s+permission)|I\s+(?:permit|authori[sz]e|allow)\s+you)
                )\b
              /ix

              def eligible_text?(text:, max_bytes: UNSPECIFIED, **)
                limits = conversation_limits
                value = screened_text(text: text, max_bytes: max_bytes, field: :text_bytes, limits: limits)
                return false unless value
                return false if PASTED.any? { |pattern| pattern.match?(value) }

                !structured_dump?(value: value, max_rows: limits[:max_structured_rows])
              end

              def eligible_result?(text:, max_bytes: UNSPECIFIED, **)
                !screened_text(text: text, max_bytes: max_bytes, field: :result_bytes, limits: conversation_limits).nil?
              end

              def safe_label?(text:, max_bytes: UNSPECIFIED, **)
                value = screened_text(text: text, max_bytes: max_bytes, field: :label_bytes, limits: conversation_limits)
                return false unless value&.match?(/[\p{L}\p{N}]/)
                return false if value.match?(%r{[\r\n\t<>{}\[\]\x60@\\]|://|(?:^| )/(?:home|Users)/}i)

                PASTED.none? { |pattern| pattern.match?(value) }
              end

              private

              def conversation_limits
                defaults = Legion::Extensions::Agentic::Defense.default_settings
                configured = Legion::Extensions::Agentic::Defense.settings
                return unless configured.is_a?(Hash)

                limits = Legion::Settings::DeepMerge.merge_defaults(defaults: defaults, settings: configured)[:conversation_boundary]
                return unless limits.is_a?(Hash)

                valid = defaults[:conversation_boundary].all? do |key, ceiling|
                  minimum = key == :max_structured_rows ? 0 : 1
                  limits[key].is_a?(Integer) && limits[key].between?(minimum, ceiling)
                end
                limits if valid
              end

              def screened_text(text:, max_bytes:, field:, limits:)
                return unless limits

                # Existing callers have their own budgets, including 320-byte
                # preference values. A tighter deployment policy caps those too.
                limit = limits[field]
                unless max_bytes.equal?(UNSPECIFIED)
                  return unless max_bytes.is_a?(Integer) && max_bytes.positive?

                  default = Legion::Extensions::Agentic::Defense.default_settings[:conversation_boundary][field]
                  limit = limit == default ? max_bytes : [limit, max_bytes].min
                end
                return unless Legion::Extensions::Privatecore::Helpers::PrivateText.eligible?(text: text, max_bytes: limit)

                value = text.unicode_normalize(:nfkc).delete("\uFE0E\uFE0F")
                return if AUTHORITY.match?(value)

                value unless CONTROL.any? { |pattern| pattern.match?(value) }
              end

              def structured_dump?(value:, max_rows:)
                rows = value.lines
                return true if rows.count { |line| line.match?(/^\s*[\w.-]+\s*[:=]\s*\S/) } > max_rows

                rows.count { |line| line.count("\t|") >= 2 || line.match?(/^\S+,\S+,\S+/) } > max_rows
              end
            end
          end
        end
      end
    end
  end
end
