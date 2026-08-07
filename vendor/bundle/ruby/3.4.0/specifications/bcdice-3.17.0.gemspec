# -*- encoding: utf-8 -*-
# stub: bcdice 3.17.0 ruby lib

Gem::Specification.new do |s|
  s.name = "bcdice".freeze
  s.version = "3.17.0".freeze

  s.required_rubygems_version = Gem::Requirement.new(">= 0".freeze) if s.respond_to? :required_rubygems_version=
  s.metadata = { "allowed_push_host" => "https://rubygems.org", "changelog_uri" => "https://github.com/bcdice/BCDice/blob/master/CHANGELOG.md", "homepage_uri" => "https://bcdice.org", "source_code_uri" => "https://github.com/bcdice/BCDice" } if s.respond_to? :metadata=
  s.require_paths = ["lib".freeze]
  s.authors = ["SAKATA Sinji".freeze]
  s.date = "1980-01-02"
  s.description = "BCDice is a rolling dice engine for TRPG".freeze
  s.email = ["ysakasin@gmail.com".freeze]
  s.homepage = "https://bcdice.org".freeze
  s.licenses = ["BSD-3-Clause".freeze]
  s.required_ruby_version = Gem::Requirement.new(">= 2.7".freeze)
  s.rubygems_version = "3.7.1".freeze
  s.summary = "BCDice is a rolling dice engine for TRPG".freeze

  s.installed_by_version = "3.6.9".freeze

  s.specification_version = 4

  s.add_runtime_dependency(%q<i18n>.freeze, ["~> 1.8.5".freeze])
  s.add_runtime_dependency(%q<racc>.freeze, ["~> 1.7.3".freeze])
end
