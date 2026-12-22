# frozen_string_literal: true

source 'https://rubygems.org'

gemspec

# Only PrivateCore still needs a PR checkout.
companions = File.expand_path('.ci-dependencies', __dir__)

data = File.expand_path('../../legion-data', __dir__)
privatecore = File.directory?(companions) ? File.join(companions, 'lex-privatecore') : '../../extensions/lex-privatecore'
gem 'legion-data', path: data if !File.directory?(companions) && File.directory?(data)
gem 'lex-privatecore', path: privatecore if File.directory?(File.expand_path(privatecore, __dir__))

gem 'rspec', '~> 3.13'
gem 'rubocop', '~> 1.75', require: false
gem 'rubocop-legion', '~> 0.1', require: false
gem 'rubocop-rspec', require: false
