# frozen_string_literal: true

require 'legion/extensions/agentic/defense/epistemic_vigilance/version'
require 'legion/extensions/agentic/defense/epistemic_vigilance/helpers/constants'
require 'legion/extensions/agentic/defense/epistemic_vigilance/helpers/conversation_boundary'
require 'legion/extensions/agentic/defense/epistemic_vigilance/helpers/claim'
require 'legion/extensions/agentic/defense/epistemic_vigilance/helpers/source'
require 'legion/extensions/agentic/defense/epistemic_vigilance/helpers/vigilance_engine'
require 'legion/extensions/agentic/defense/epistemic_vigilance/runners/epistemic_vigilance'
require 'legion/extensions/agentic/defense/epistemic_vigilance/client'

module Legion
  module Extensions
    module Agentic
      module Defense
        module EpistemicVigilance
          extend Legion::Extensions::Agentic::Defense::EpistemicVigilance::Helpers::ConversationBoundary
        end
      end
    end
  end
end
