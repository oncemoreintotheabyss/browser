# frozen_string_literal: true

require 'erb'
require 'fileutils'
require_relative 'helpers'

module Conformance
  module Site
    # Writes the site: `spec/index.html`, a page per area, and a page per spec,
    # with links relative to each page so it works from any folder or host.
    class Pages
      include Helpers

      TEMPLATES = File.join(__dir__, 'templates')

      attr_reader :catalog, :commit, :sources, :updated

      # `commit` is the link and label of the commit the results are from.
      def initialize(catalog:, commit:, sources:, updated:)
        @catalog = catalog
        @commit = commit
        @sources = sources
        @updated = updated
      end

      def write(folder)
        spec_folder = File.join(folder, 'spec')
        FileUtils.mkdir_p(spec_folder)
        FileUtils.cp(File.join(TEMPLATES, 'style.css'), spec_folder)
        page(spec_folder, 'home', title: 'Conformance', depth: 0, areas: catalog.areas)
        catalog.areas.each { |area, specs| write_area(spec_folder, area, specs) }
      end

      private

      def write_area(spec_folder, area, specs)
        area_folder = File.join(spec_folder, Site.slug(area))
        page(area_folder, 'area', title: area, depth: 1, area:, specs: by_progress(specs))
        specs.each do |spec|
          page(File.join(area_folder, spec.slug), 'spec', title: spec.name, depth: 2, area:, spec:)
        end
      end

      # The most passing first, by share of upstream; then the larger suite,
      # then by name, so the order never depends on how results were read.
      def by_progress(specs) = specs.sort_by { [-it.tally.share, -it.tally.upstream, it.name] }

      def page(folder, template, title:, depth:, **locals)
        FileUtils.mkdir_p(folder)
        body = render(template, **locals, depth:)
        html = render('layout', title:, depth:, body:, crumbs: crumbs(depth, locals))
        File.write(File.join(folder, 'index.html'), html)
      end

      def render(template, **locals)
        source = File.read(File.join(TEMPLATES, "#{template}.html.erb"))
        ERB.new(source, trim_mode: '-').result_with_hash(locals.merge(page: self))
      end

      def crumbs(depth, locals)
        return [] if depth.zero?

        trail = [['Conformance', '../' * depth]]
        trail << [locals[:area], '../' * (depth - 1)] if depth >= 2
        trail
      end

      public

      def area_total(specs) = specs.map(&:tally).reduce(Tally.zero, :+)

      def node_html(node, spec, open: false) = render('node', node:, spec:, open:)

      def suite_link(spec) = sources.suite_link(suite: spec.suite, revision: spec.revision)

      def source_link(spec, node) = sources.link(suite: spec.suite, revision: spec.revision, path: node.path)
    end
  end
end
