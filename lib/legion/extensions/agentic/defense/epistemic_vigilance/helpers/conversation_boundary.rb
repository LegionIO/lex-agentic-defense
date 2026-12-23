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

              # Recompute from both live policies so queued callers can detect
              # in-place edits. PrivateText distinguishes omission from an invalid nil.
              def conversation_revision(**)
                defense = Legion::Extensions::Agentic::Defense.settings
                privatecore = Legion::Extensions::Privatecore::Helpers::PrivateText.settings
                boundary = defense[:conversation_boundary] if defense.is_a?(Hash)
                private_text = privatecore.fetch(:private_text, UNSPECIFIED) if privatecore.is_a?(Hash)
                [boundary, private_text].hash
              end

              def eligible_text?(text:, max_bytes: UNSPECIFIED, **)
                value = screened_text(text: text, max_bytes: max_bytes, field: :text_bytes)
                accepted = !value.nil? && PASTED.none? { |pattern| pattern.match?(value) }
                log.debug { "action=eligible_text accepted=#{accepted}" }
                accepted
              end

              def eligible_result?(text:, max_bytes: UNSPECIFIED, **)
                accepted = !screened_text(text: text, max_bytes: max_bytes, field: :result_bytes).nil?
                log.debug { "action=eligible_result accepted=#{accepted}" }
                accepted
              end

              def safe_label?(text:, max_bytes: UNSPECIFIED, **)
                value = screened_text(text: text, max_bytes: max_bytes, field: :label_bytes)
                accepted = !value.nil? && value.match?(/[\p{L}\p{N}]/) &&
                           !value.match?(%r{[\r\n\t<>{}\[\]\x60@\\]|://|(?:^| )/(?:home|Users)/}i) &&
                           PASTED.none? { |pattern| pattern.match?(value) }
                log.debug { "action=safe_label accepted=#{accepted}" }
                accepted
              end

              private

              def valid_limits?(limits:, ranges:)
                limits.is_a?(Hash) && ranges.all? { |key, range| limits[key].is_a?(Integer) && range.cover?(limits[key]) }
              end

              def screened_text(text:, max_bytes:, field:)
                config = Legion::Extensions::Agentic::Defense.settings
                unless config.is_a?(Hash)
                  log.warn('action=screened_text reason=invalid_configuration')
                  return
                end

                limits = config[:conversation_boundary]
                ranges = Legion::Extensions::Agentic::Defense::CONVERSATION_RANGES
                unless valid_limits?(limits: limits, ranges: ranges)
                  log.warn('action=screened_text reason=invalid_limits')
                  return
                end

                # Existing callers have their own budgets, including 320-byte
                # preference values. A tighter deployment policy caps those too.
                limit = limits[field]
                unless max_bytes.equal?(UNSPECIFIED)
                  unless max_bytes.is_a?(Integer) && max_bytes.positive?
                    log.warn('action=screened_text reason=invalid_budget')
                    return
                  end

                  limit = limit == ranges[field].end ? max_bytes : [limit, max_bytes].min
                end
                unless Legion::Extensions::Privatecore::Helpers::PrivateText.eligible?(text: text, max_bytes: limit)
                  log.debug('action=screened_text reason=private_text_rejected')
                  return
                end

                value = text.unicode_normalize(:nfkc).delete("\uFE0E\uFE0F")
                if AUTHORITY.match?(value)
                  log.warn('action=screened_text reason=authority_instruction')
                  return
                end

                if field == :text_bytes && structured_dump?(value: value, max_rows: limits[:max_structured_rows])
                  log.debug('action=screened_text reason=structured_dump')
                  return
                end

                if CONTROL.any? { |pattern| pattern.match?(value) }
                  log.warn { "action=screened_text field=#{field} reason=control_instruction" }
                  return
                end

                value
              end

              def structured_dump?(value:, max_rows:)
                rows = value.each_line.count do |line|
                  line.match?(/^\s*[\w.-]+\s*[:=]\s*\S/) || line.count("\t|") >= 2 || line.match?(/^\S+,\S+,\S+/)
                end
                rows > max_rows
              end
            end
          end
        end
      end
    end
  end
end
