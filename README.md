# Honeybadger for Ruby

[![Ruby](https://github.com/honeybadger-io/honeybadger-ruby/actions/workflows/ruby.yml/badge.svg)](https://github.com/honeybadger-io/honeybadger-ruby/actions/workflows/ruby.yml)
[![Gem Version](https://badge.fury.io/rb/honeybadger.svg)](https://rubygems.org/gems/honeybadger)

This is the notifier gem for integrating apps with :zap: [Honeybadger — Error Tracking & Application Monitoring for Ruby and Rails](https://www.honeybadger.io/for/ruby/).

When an uncaught exception occurs, Honeybadger will POST the relevant data to the Honeybadger server specified in your environment. Honeybadger can also send [automatic performance events](https://docs.honeybadger.io/lib/ruby/insights/automatic-instrumentation/) from Rails, Sidekiq, Solid Queue, Karafka, and more.

## Documentation and Support

For comprehensive documentation and support, [check out our documentation site](https://docs.honeybadger.io/lib/ruby/).

API documentation is available on [RubyDoc](https://www.rubydoc.info/gems/honeybadger).

Having trouble? Check the [FAQ](https://docs.honeybadger.io/lib/ruby/support/faq/) and [troubleshooting guide](https://docs.honeybadger.io/lib/ruby/support/troubleshooting/), or email [support@honeybadger.io](mailto:support@honeybadger.io).

## Changelog

The [CHANGELOG](CHANGELOG.md) is generated automatically as part of the release process, using [conventional commits](https://www.conventionalcommits.org/).

## Development

Pull requests are welcome. If you're adding a new feature, please [submit an issue](https://github.com/honeybadger-io/honeybadger-ruby/issues/new) as a preliminary step; that way you can be (moderately) sure that your pull request will be accepted.

If you're integrating your gem or open source project with Honeybadger, please consider submitting an official plugin to our gem. [Submit an issue](https://github.com/honeybadger-io/honeybadger-ruby/issues/new) to discuss with us!

We use [YARD](https://yardoc.org/) to document our API. Classes and methods that are safe to depend on in your gems and projects are marked "Public". All other classes and methods are considered internal and may change without notice, so don't depend on them! If you need a new public API, we're happy to work with you. [Submit an issue](https://github.com/honeybadger-io/honeybadger-ruby/issues/new) to discuss.

### To contribute your code:

1. Fork it.
2. Create a topic branch `git checkout -b my_branch`
3. Commit your changes `git commit -am "feat: add a thing"`
4. Push to your branch `git push origin my_branch`
5. Send a [pull request](https://github.com/honeybadger-io/honeybadger-ruby/pulls)

PR titles must follow the [conventional commits](https://www.conventionalcommits.org/) format.

### Running the tests

We use [Appraisal](https://github.com/thoughtbot/appraisal) to run our [RSpec](https://rspec.info/) test suite against multiple versions of Rails and other supported libraries.

To run the full suite (units, integrations, and features):

```sh
bundle install
bundle exec rake
```

To run one part of the suite:

```sh
bundle exec rake spec:units
bundle exec rake spec:integrations
bundle exec rake spec:features
```

To run the suite against a specific gemfile, as CI does:

```sh
BUNDLE_GEMFILE=gemfiles/rails8.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/rails8.gemfile bundle exec rake
```

### Releasing

Releases are automated, using [GitHub Actions](.github/workflows/release.yml):
- When a PR is merged on master, the [ruby.yml](.github/workflows/ruby.yml) workflow is executed, which runs the tests.
- If the tests pass, the [release.yml](.github/workflows/release.yml) workflow uses [release-please](https://github.com/googleapis/release-please) to open or update a release PR with the suggested version bump and changelog, based on the commit messages.
  Note: Not all commit messages trigger a new release, for example, `chore: ...` will not trigger a release.
- When the release PR is merged and the tests pass again, the [release.yml](.github/workflows/release.yml) workflow runs again, creates a GitHub release, and publishes the gem to [RubyGems](https://rubygems.org/gems/honeybadger).

### License

The Honeybadger gem is MIT licensed. See the [LICENSE](https://github.com/honeybadger-io/honeybadger-ruby/blob/master/LICENSE) file in this repository for details.
