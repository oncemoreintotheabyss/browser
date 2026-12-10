# frozen_string_literal: true

module Conformance
  module Site
    # A package's expected-failure lists (`Tests/ExpectedFailures/**/*.txt`,
    # one failing test per line), placed on the nodes of its specs' trees.
    # Packages lay their lists out in different ways, so a list is placed by
    # the first of these that fits, with or without the suite's name or a file
    # extension in front of the path:
    #
    # - it names a reported file or directory, or a folder below one;
    # - it starts where a reported path ends (`built-ins/Map` below `test/built-ins`);
    # - its first folder names a spec reported as one directory (`webidl2-syntax`
    #   for "webidl2.js syntax"), and the rest goes below that directory.
    #
    # `place` returns the lists that fit nowhere.
    class ExpectedFailures
      def initialize(folder:)
        @folder = folder
      end

      def lists
        Dir.glob(File.join(@folder, '**', '*.txt')).to_h do |file|
          relative = file.delete_prefix("#{@folder}/").delete_suffix('.txt')
          [relative, File.readlines(file, chomp: true).reject { it.strip.empty? }]
        end
      end

      # Places each list on the node it belongs to; returns the lists it could not place.
      def place(specs)
        lists.reject do |relative, names|
          node = node_for(relative, specs)
          node&.failing_names&.concat(names)
          node
        end
      end

      private

      def node_for(relative, specs)
        specs.lazy.filter_map { by_path(relative, it) }.first || whole(relative, named(relative, specs))
      end

      def by_path(relative, spec)
        paths = reported(spec)
        exact(relative, spec, paths) || overlapping(relative, spec, paths)
      end

      def exact(relative, spec, paths)
        paths.each do |path|
          [path, "#{spec.suite}/#{path}"].each do |candidate|
            return spec.root.descend(path) if names?(relative, candidate)
            next unless relative.start_with?("#{candidate}/")

            return spec.root.descend(path).descend(relative.delete_prefix("#{candidate}/"))
          end
        end
        nil
      end

      def names?(relative, candidate)
        relative == candidate || relative == candidate.delete_suffix(File.extname(candidate))
      end

      def overlapping(relative, spec, paths)
        paths.each do |path|
          parts = path.split('/')
          next unless parts.last && relative.start_with?("#{parts.last}/")

          return spec.root.descend(parts[0...-1].join('/')).descend(relative)
        end
        nil
      end

      def named(relative, specs)
        words = Site.words(relative.split('/').first)
        specs.find { (words - Site.words(it.name)).empty? }
      end

      def whole(relative, spec)
        paths = spec ? reported(spec) : []
        return nil unless paths.length == 1

        spec.root.descend(paths.first).descend(relative.split('/').drop(1).join('/'))
      end

      def reported(spec) = spec.root.reported_paths.sort_by { -it.length }
    end
  end
end
