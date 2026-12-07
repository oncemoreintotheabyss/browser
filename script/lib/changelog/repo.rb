# frozen_string_literal: true

module Changelog
  # Where the repo's changelogs are: one in the root, and one in each package
  # and each app that has a CHANGELOG.md.
  class Repo
    APPS = 'Apps'
    PACKAGES = 'Packages'

    def initialize(root)
      @root = root
    end

    # The root, then the packages by name, then the apps by name.
    def directories
      folders = [PACKAGES, APPS].flat_map { Dir.glob(File.join(@root, it, '*')) }
      [@root, *folders].select { File.exist?(File.join(it, 'CHANGELOG.md')) }
    end

    # The package or app whose folder the working directory is in, otherwise the root.
    def directory_for(working_directory)
      parts = File.expand_path(working_directory).delete_prefix("#{@root}/").split('/')
      return @root unless [PACKAGES, APPS].include?(parts.first) && parts.length > 1

      File.join(@root, *parts.take(2))
    end

    def app(name) = File.join(@root, APPS, name)

    def package(name) = File.join(@root, PACKAGES, name)

    def name(directory) = directory == @root ? 'repo' : File.basename(directory)
  end
end
