# frozen_string_literal: true

require 'erb'
require_relative '../count'

module Conformance
  module Site
    # What the templates call: escaping, numbers, and status bars.
    module Helpers
      def h(text) = ERB::Util.html_escape(text)

      def thousands(number) = Conformance.thousands(number)

      # A bar split into passing, failing, and not run yet, drawn to the exact
      # counts, after the share passing as a whole percent rounded down, so
      # 100% always means every test passes.
      def bar(tally)
        segments = { 'passing' => tally.passing, 'failing' => tally.failing, 'not-run' => tally.not_run }
        parts = segments.reject { |_, count| count.zero? }.map do |status, count|
          share = format('%.4f', count * 100.0 / tally.upstream)
          %(<span class="#{status}" style="width: #{share}%"></span>)
        end
        bar = %(<div class="bar">#{parts.join}</div>)
        %(<div class="progress" title="#{h(summary(tally))}"><span class="percent">#{percent(tally)}</span>#{bar}</div>)
      end

      def percent(tally)
        whole = tally.upstream.zero? ? 0 : tally.passing * 100 / tally.upstream
        "#{whole}%"
      end

      # A folder with no result of its own, only a list of failing test names.
      def listed_bar
        bar = %(<div class="bar"><span class="failing" style="width: 100%"></span></div>)
        %(<div class="progress"><span class="percent">0%</span>#{bar}</div>)
      end

      def summary(tally)
        [["#{thousands(tally.passing)} passing"],
         tally.failing.positive? ? ["#{thousands(tally.failing)} failing"] : [],
         tally.not_run.positive? ? ["#{thousands(tally.not_run)} not run yet"] : [],
         tally.known ? [] : ['more upstream, not counted yet']].flatten.join(' · ')
      end

      def upstream_label(tally) = tally.known ? thousands(tally.upstream) : "≥ #{thousands(tally.upstream)}"

      def anchor(path) = path.empty? ? 'top' : Site.slug(path)
    end
  end
end
