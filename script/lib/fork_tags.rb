# frozen_string_literal: true

# The tags upstream has and a fork lacks, from each one's `git ls-remote --tags`
# listing. An annotated tag is listed twice, the second time peeled
# (`refs/tags/<name>^{}`) to the commit it points to; a copied tag points at
# that commit. A tag the fork already has is never in the list, so a pinned
# version never changes under the packages that pin it.
class ForkTags
  PREFIX = 'refs/tags/'
  PEELED = '^{}'

  def initialize(upstream:, fork:)
    @upstream = commits(upstream)
    @fork = commits(fork)
  end

  # Each missing tag's name and commit, sorted by name.
  def missing = @upstream.except(*@fork.keys).sort.to_h

  private

  # Each tag's commit: the peeled line's where there is one.
  def commits(listing)
    tags = {}
    listing.each_line(chomp: true) do |line|
      sha, ref = line.split("\t")
      next unless ref&.start_with?(PREFIX)

      add(tags, name: ref.delete_prefix(PREFIX), sha:)
    end
    tags
  end

  def add(tags, name:, sha:)
    return tags[name.delete_suffix(PEELED)] = sha if name.end_with?(PEELED)

    tags[name] ||= sha
  end
end
