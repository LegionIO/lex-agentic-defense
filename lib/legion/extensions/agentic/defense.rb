# frozen_string_literal: true

require 'legion/extensions/agentic/defense/settings'
require 'legion/extensions/agentic/defense/version'
require 'legion/extensions/agentic/defense/immune_response'
require 'legion/extensions/agentic/defense/immunology'
require 'legion/extensions/agentic/defense/erosion'
require 'legion/extensions/agentic/defense/friction'
require 'legion/extensions/agentic/defense/quicksand'
require 'legion/extensions/agentic/defense/quicksilver'
require 'legion/extensions/agentic/defense/phantom'
require 'legion/extensions/agentic/defense/epistemic_vigilance'
require 'legion/extensions/agentic/defense/bias'
require 'legion/extensions/agentic/defense/confabulation'
require 'legion/extensions/agentic/defense/dissonance'
require 'legion/extensions/agentic/defense/error_monitoring'
require 'legion/extensions/agentic/defense/extinction'
require 'legion/extensions/agentic/defense/avalanche'
require 'legion/extensions/agentic/defense/whirlpool'

module Legion
  module Extensions
    module Agentic
      module Defense
        extend Legion::Extensions::Core if Legion::Extensions.const_defined? :Core, false

        def self.transport_required?(**) = false
        def self.skills_required?(**) = false
        def self.remote_invocable?(**) = false
        def self.mcp_tools?(**) = false
        def self.mcp_tools_deferred?(**) = false
        def self.sticky_tools?(**) = false
      end
    end
  end
end
