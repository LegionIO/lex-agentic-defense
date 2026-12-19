# frozen_string_literal: true

require 'legion/logging'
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

              def eligible_text?(text:, max_bytes: 8192, **)
                value = screened_text(text: text, max_bytes: max_bytes)
                return false unless value
                return false if PASTED.any? { |pattern| pattern.match?(value) }

                !structured_dump?(value: value)
              end

              def eligible_result?(text:, max_bytes: 32_768, **)
                !screened_text(text: text, max_bytes: max_bytes).nil?
              end

              def safe_label?(text:, max_bytes: 256, **)
                value = screened_text(text: text, max_bytes: max_bytes)
                return false unless value&.match?(/[\p{L}\p{N}]/)
                return false if value.match?(%r{[\r\n\t<>{}\[\]\x60@\\]|://|(?:^| )/(?:home|Users)/}i)

                PASTED.none? { |pattern| pattern.match?(value) }
              end

              private

              def screened_text(text:, max_bytes:)
                return unless Legion::Extensions::Privatecore::Helpers::PrivateText.eligible?(text: text, max_bytes: max_bytes)

                value = text.unicode_normalize(:nfkc).delete("\uFE0E\uFE0F")
                return if AUTHORITY.match?(value)

                value unless CONTROL.any? { |pattern| pattern.match?(value) }
              end

              def structured_dump?(value:)
                rows = value.lines
                return true if rows.count { |line| line.match?(/^\s*[\w.-]+\s*[:=]\s*\S/) } > 1

                rows.count { |line| line.count("\t|") >= 2 || line.match?(/^\S+,\S+,\S+/) } > 1
              end
            end
          end
        end
      end
    end
  end
end
