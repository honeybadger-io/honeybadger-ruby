require_relative "../rails_helper"

# Solid Queue requires Rails >= 7.1, which has Rails.error.
return unless defined?(::ActiveSupport::ErrorReporter)

describe "Solid Queue thread error handler", if: RAILS_PRESENT do
  load_rails_hooks(self)

  let(:railtie) { Honeybadger::Init::Rails::Railtie }
  let(:honeybadger_config) { Honeybadger::Config.new(logger: NULL_LOGGER, api_key: "abc123") }
  let(:app_config) { Struct.new(:solid_queue).new(ActiveSupport::OrderedOptions.new) }
  let(:error) { RuntimeError.new("poll failed") }

  it "sets a handler that notifies Honeybadger and reports to Rails.error" do
    railtie.install_solid_queue_error_handler(app_config, honeybadger_config)

    expect(Honeybadger).to receive(:notify).with(error, component: "solid_queue")
    expect(Rails.error).to receive(:report).with(error, handled: false)
    app_config.solid_queue.on_thread_error.call(error)
  end

  it "leaves a handler the app set alone" do
    custom = ->(exception) {}
    app_config.solid_queue.on_thread_error = custom

    railtie.install_solid_queue_error_handler(app_config, honeybadger_config)

    expect(app_config.solid_queue.on_thread_error).to equal(custom)
  end

  it "does nothing when exceptions are disabled" do
    honeybadger_config[:"exceptions.enabled"] = false

    railtie.install_solid_queue_error_handler(app_config, honeybadger_config)

    expect(app_config.solid_queue.on_thread_error).to be_nil
  end

  it "does nothing when Solid Queue is not loaded" do
    expect {
      railtie.install_solid_queue_error_handler(Object.new, honeybadger_config)
    }.not_to raise_error
  end
end
