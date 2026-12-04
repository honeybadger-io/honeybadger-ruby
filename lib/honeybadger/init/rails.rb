require "rails"
require "yaml"

require "honeybadger/ruby"
require "honeybadger/rack/request_id"

module Honeybadger
  module Init
    module Rails
      class Railtie < ::Rails::Railtie
        rake_tasks do
          load "honeybadger/tasks.rb"
        end

        initializer "honeybadger.install_middleware" do |app|
          honeybadger_config = Honeybadger::Agent.instance.config

          # ErrorNotifier also sets up the request context that Insights events
          # read. Agent#notify does nothing when exceptions are disabled.
          if honeybadger_config[:"exceptions.enabled"] || honeybadger_config[:"insights.enabled"]
            app.config.middleware.insert(0, Honeybadger::Rack::ErrorNotifier)
            app.config.middleware.insert_after(::ActionDispatch::RequestId, Honeybadger::Rack::RequestId)
          end

          if honeybadger_config[:"exceptions.enabled"]
            app.config.middleware.insert_before(Honeybadger::Rack::ErrorNotifier, Honeybadger::Rack::UserInformer) if honeybadger_config[:"user_informer.enabled"]
            app.config.middleware.insert_before(Honeybadger::Rack::ErrorNotifier, Honeybadger::Rack::UserFeedback) if honeybadger_config[:"feedback.enabled"]
          end
        end

        config.before_initialize do
          Honeybadger.init!({
            root: ::Rails.root.to_s,
            env: ::Rails.env,
            "config.path": ::Rails.root.join("config", "honeybadger.yml"),
            logger: Logging::FormattedLogger.new(::Rails.logger),
            framework: :rails
          })

          Railtie.install_solid_queue_error_handler(::Rails.application.config, Honeybadger.config)
        end

        # Solid Queue's engine sets `config.solid_queue.on_thread_error ||=` a
        # handler that reports to Rails.error as unhandled, which our error
        # subscriber skips. That initializer runs after before_initialize, so
        # if the app hasn't set a handler we set ours first and the engine
        # keeps it.
        def self.install_solid_queue_error_handler(app_config, honeybadger_config)
          return unless honeybadger_config[:"exceptions.enabled"]
          return unless app_config.respond_to?(:solid_queue)
          return unless app_config.solid_queue.on_thread_error.nil?

          app_config.solid_queue.on_thread_error = ->(exception) do
            Honeybadger.notify(exception, component: "solid_queue")
            ::Rails.error.report(exception, handled: false)
          end
        end

        config.after_initialize do
          Honeybadger.load_plugins!
        end

        console do
          unless (Honeybadger::Agent.instance.config[:"insights.enabled"] = Honeybadger::Agent.instance.config[:"insights.console.enabled"])
            Honeybadger::Agent.instance.config.logger.debug("Rails console detected, shutting down Honeybadger Insights workers.")
            Honeybadger::Agent.instance.stop_insights
          end
        end
      end
    end
  end
end

Honeybadger.install_at_exit_callback
