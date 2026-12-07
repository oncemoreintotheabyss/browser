# frozen_string_literal: true

module Changelog
  # Where the repo's changelogs are: one in the root, and one in each package
  # that has a CHANGELOG.md.
  class Repo
    PACKAGES = 'Packages'

    def initialize(root)
      @root = root
    end

    # The root, then the packages by name.
    def directories
      packages = Dir.glob(File.join(@root, PACKAGES, '*'))
      [@root, *packages].select { File.exist?(File.join(it, 'CHANGELOG.md')) }
    end

    # The package whose folder the working directory is in, otherwise the root.
    def directory_for(working_directory)
      parts = File.expand_path(working_directory).delete_prefix("#{@root}/").split('/')
      parts.first == PACKAGES && parts.length > 1 ? package(parts[1]) : @root
    end

    def package(name) = File.join(@root, PACKAGES, name)

    def name(directory) = directory == @root ? 'repo' : File.basename(directory)
  end
end
