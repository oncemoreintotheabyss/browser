# frozen_string_literal: true

require 'json'
require_relative 'count'

module Conformance
  class InvalidResult < StandardError; end

  # One results file written by a package's conformance tests: how many tests
  # of one upstream suite file or directory pass. Packages write them with
  # their copy of Templates/Conformance/ConformanceResult.swift.
  Result = Data.define(:area, :expected_failures, :name, :package, :passing, :path, :revision, :suite, :total) do
    include Percent

    def self.read(file)
      fields = JSON.parse(File.read(file))
      new(**ResultFields.new(fields:, file:).to_h)
    end

    # The fields as a results file has them, keys sorted.
    def to_data
      keys = ResultFields::COUNTS.merge(ResultFields::TEXTS).sort
      keys.to_h { |key, name| [key, public_send(name)] }
    end
  end

  # Checks the JSON of one results file and turns it into Result's fields.
  class ResultFields
    COUNTS = { 'expectedFailures' => :expected_failures, 'passing' => :passing, 'total' => :total }.freeze
    TEXTS = { 'area' => :area, 'name' => :name, 'package' => :package, 'path' => :path, 'revision' => :revision,
              'suite' => :suite }.freeze

    def initialize(fields:, file:)
      @fields = fields
      @file = file
    end

    def to_h
      result = texts.merge(counts)
      invalid('total is zero: was the suite fetched?') if result.fetch(:total).zero?
      invalid('passing is more than total') if result.fetch(:passing) > result.fetch(:total)

      result
    end

    private

    def texts
      TEXTS.to_h do |key, name|
        value = field(key)
        invalid("#{key} must be a non-empty string") unless value.is_a?(String) && !value.empty?

        [name, value]
      end
    end

    def counts
      COUNTS.to_h do |key, name|
        value = field(key)
        invalid("#{key} must be a non-negative integer") unless value.is_a?(Integer) && !value.negative?

        [name, value]
      end
    end

    def field(key)
      invalid("#{key} is missing") unless @fields.key?(key)

      @fields.fetch(key)
    end

    def invalid(message)
      raise InvalidResult, "#{@file}: #{message}"
    end
  end
end
