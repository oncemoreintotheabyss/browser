# frozen_string_literal: true

# Which test suites to run for the files changed in a package, by the
# convention of one spec unit per file: `Sources/<Module>/…/Name.swift` (or an
# extension file, `Name+Topic.swift`) is tested by a suite in
# `Tests/<Target>/…/NameTests.swift`, named like its file. The result is a list
# of `swift test --filter` patterns, `^Target\.Suite\b` for one suite and
# `^Target\.` for a whole target.
class TestSelection
  def initialize(package:)
    @package = package
    @name = File.basename(package)
  end

  def filters(changed)
    selected = changed.flat_map { selection(it) }.uniq
    whole_targets = selected.select { it.size == 1 }.map(&:first)
    selected.reject { it.size == 2 && whole_targets.include?(it.first) }.map { pattern(*it) }.sort
  end

  private

  def unit_target = ["#{@name}Tests"]

  # `[target]` for a whole target, or `[target, suite]` for one suite.
  def selection(path)
    parts = path.split('/')
    return [unit_target] unless parts.last&.end_with?('.swift') && parts.size >= 3

    name = File.basename(parts.last, '.swift')
    case parts.first
    when 'Tests' then [name.end_with?('Tests') ? [parts[1], name] : [parts[1]]]
    when 'Sources' then suites_for(name.split('+').first)
    else [unit_target]
    end
  end

  def suites_for(type)
    files = Dir.glob("Tests/*/**/#{type}Tests.swift", base: @package)
    suites = files.map { [it.split('/')[1], "#{type}Tests"] }
    suites.empty? ? [unit_target] : suites
  end

  def pattern(target, suite = nil) = suite ? "^#{target}\\.#{suite}\\b" : "^#{target}\\."
end
