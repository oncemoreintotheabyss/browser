# frozen_string_literal: true

require 'json'
require 'open3'

# The packages in Packages/ and the local packages each one depends on, read
# from their manifests with `swift package dump-package`, which runs on Linux
# as well as macOS. A manifest is read only when it is needed, once.
class PackageGraph
  def initialize(root:)
    @root = root
    @dependencies = {}
  end

  def packages = Dir.glob('Packages/*/Package.swift', base: @root).map { it.split('/')[1] }.sort

  # The given packages plus everything that depends on them, directly or not.
  def with_dependents(affected)
    return affected if affected.empty?

    loop do
      dependents = packages.select { !affected.include?(it) && local_dependencies(it).intersect?(affected) }
      return affected if dependents.empty?

      affected += dependents
    end
  end

  private

  def local_dependencies(package)
    @dependencies[package] ||= begin
      directory = File.join(@root, 'Packages', package)
      output, status = Open3.capture2('swift', 'package', 'dump-package', chdir: directory)
      abort "failed: swift package dump-package in #{directory}" unless status.success?

      manifest = JSON.parse(output, symbolize_names: true)
      local = manifest.fetch(:dependencies).flat_map { it.fetch(:fileSystem, []) }
      local.map { File.basename(it.fetch(:path)) }
    end
  end
end
