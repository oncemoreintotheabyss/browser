# frozen_string_literal: true

# The repo's conformance report: see script/conformance.
module Conformance
  # A count with thousands separators: 12,345.
  def self.thousands(number) = number.digits.each_slice(3).map(&:join).join(',').reverse

  # The share of tests that pass, for anything with passing and total counts.
  module Percent
    # Rounded down to one decimal, so that 100% always means every test passes.
    def percent
      tenths = total.zero? ? 0 : passing * 1000 / total
      "#{tenths / 10}.#{tenths % 10}%"
    end
  end

  # Passing and total counts added up over several results: an area, or everything.
  Count = Data.define(:name, :passing, :total) do
    include Percent
  end
end
