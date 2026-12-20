# frozen_string_literal: true

require 'json'
require 'open3'

# Testing packages and apps on this Mac instead of on macOS CI runners, and
# saying so on GitHub with a commit status: what script/ci-local and
# script/backstop-main share.
module LocalRun
  # GitHub keeps this much of a commit status's description.
  DESCRIPTION_LIMIT = 140

  # How many local runs may build at once (#1812).
  SLOTS = 2

  module_function

  # The packages and the apps the changes since `base` affect in the checkout
  # at `directory`, as CI picks them (script/affected-packages); all of them
  # when `base` is nil.
  def affected(base, directory:)
    arguments = [base].compact
    packages = JSON.parse(capture('script/affected-packages', *arguments, directory:))
    apps = JSON.parse(capture('script/affected-packages', '--apps', *arguments, directory:))
    [packages, apps]
  end

  # Bootstraps and builds each package, then builds each app, as CI's package
  # and app jobs do, one after another, each failing when its build changed a
  # Package.resolved. The names of those that failed.
  def test(packages:, apps:, directory:)
    failed_packages = packages.reject do |package|
      run('script/each-package', 'bootstrap', package, directory:) && run('script/cibuild', package, directory:)
    end
    failed_apps = apps.reject do |app|
      run("Apps/#{app}/script/cibuild", directory:) && run('script/check-resolved', directory:)
    end
    failed_packages + failed_apps
  end

  # The one line a commit status shows: what passed or what failed, and the
  # Xcode that built it.
  def description(xcode:, packages:, apps:, failures:)
    text = if failures.any? then "#{xcode}: failed in #{failures.join(', ')}"
           elsif packages.empty? && apps.empty? then "#{xcode}: nothing affected"
           else "#{xcode}: #{count(packages, 'package')} and #{count(apps, 'app')} passed"
           end
    text.length > DESCRIPTION_LIMIT ? "#{text[0, DESCRIPTION_LIMIT - 1]}…" : text
  end

  # Sets the commit status `context` of `sha` on GitHub.
  def post_status(sha, context:, state:, description:, directory:)
    capture('gh', 'api', "repos/{owner}/{repo}/statuses/#{sha}", '--silent',
            '-f', "state=#{state}", '-f', "context=#{context}", '-f', "description=#{description}",
            directory:)
  end

  # Runs the block holding one of the slots that keep these scripts' builds
  # from crowding this Mac: at most SLOTS of them at a time.
  def exclusively(directory:, &)
    common = capture('git', 'rev-parse', '--path-format=absolute', '--git-common-dir', directory:).chomp
    paths = Array.new(SLOTS) { File.join(common, "local-run-#{it}.lock") }
    holding_a_slot(paths, &)
  end

  # Runs the block holding a lock on one of the files at `paths`, checking
  # every `wait` seconds while all of them are held. The lock goes when the
  # block ends, or when the process does.
  def holding_a_slot(paths, wait: 5)
    files = paths.map { File.open(it, File::RDWR | File::CREAT) }
    sleep(wait) until files.any? { it.flock(File::LOCK_EX | File::LOCK_NB) }
    yield
  ensure
    files&.each(&:close)
  end

  # The Xcode that `xcodebuild` runs, with its build number.
  def xcode_version(directory:)
    version, build = capture('xcodebuild', '-version', directory:).lines(chomp: true)
    "#{version} (#{build.delete_prefix('Build version ')})"
  end

  def count(names, noun) = "#{names.length} #{noun}#{'s' unless names.length == 1}"

  def run(*command, directory:)
    puts "==> #{command.join(' ')}"
    system(*command, chdir: directory)
  end

  def capture(*command, directory:)
    output, status = Open3.capture2(*command, chdir: directory)
    abort "failed: #{command.join(' ')}" unless status.success?

    output
  end
end
