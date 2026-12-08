require "honeybadger/notification_subscriber"

module Honeybadger
  module Plugins
    module ActiveJob
      # Ignore the adapters that we support with their own plugins
      EXCLUDED_ADAPTERS = %i[delayed_job faktory karafka resque shoryuken sidekiq sucker_punch]

      # Matches the depth the sanitizer descends to.
      MAX_ARGUMENT_DEPTH = 20

      class << self
        def perform_around(job, block)
          Honeybadger.clear!
          context = context(job)
          block.call
        rescue => e
          if job.executions >= Honeybadger.config[:"active_job.attempt_threshold"].to_i
            Honeybadger.notify(
              e,
              context: context,
              parameters: {arguments: serialize_arguments(job.arguments)}
            )
          end
          raise e
        end

        # Replaces records (anything that responds to +to_global_id+) with
        # their GlobalID so the sanitizer doesn't reduce them to a class name.
        # Containers that are cyclic or nested too deeply are returned as is
        # and left for the sanitizer to handle.
        def serialize_arguments(argument, seen = {}.compare_by_identity, depth = 0)
          case argument
          when Array, Hash
            return argument if depth >= MAX_ARGUMENT_DEPTH || seen.key?(argument)

            seen[argument] = true
            begin
              if argument.is_a?(Array)
                argument.map { |a| serialize_arguments(a, seen, depth + 1) }
              else
                argument.transform_values { |v| serialize_arguments(v, seen, depth + 1) }
              end
            ensure
              seen.delete(argument)
            end
          else
            global_id(argument)
          end
        end

        def global_id(argument)
          return argument unless argument.respond_to?(:to_global_id)

          # A record may define its own Honeybadger representation. The
          # sanitizer calls #to_honeybadger, which can reshape or redact
          # fields, so let the record through instead of replacing it with
          # its GlobalID.
          return argument if argument.respond_to?(:to_honeybadger)

          value = argument.to_global_id
          # Some implementations return nil when they cannot build an id.
          # Keep the record rather than reporting an empty string.
          return argument if value.nil?

          value.to_s
        rescue
          # Unsaved records have no id to build a GlobalID from.
          argument
        end

        def context(job) # rubocop:disable Metrics/MethodLength
          {
            component: job.class,
            action: "perform",
            enqueued_at: job.try(:enqueued_at),
            executions: job.executions,
            job_class: job.class,
            job_id: job.job_id,
            priority: job.priority,
            queue_name: job.queue_name,
            scheduled_at: job.scheduled_at
          }
        end
      end

      Plugin.register :active_job do
        requirement do
          defined?(::Rails.application) &&
            ::Rails.application.config.respond_to?(:active_job) &&
            ::Rails.application.config.active_job[:queue_adapter].respond_to?(:to_sym) &&
            !EXCLUDED_ADAPTERS.include?(::Rails.application.config.active_job[:queue_adapter].to_sym)
        end

        # Don't report errors if GoodJob is reporting them
        requirement do
          !::Rails.application.config.active_job[:queue_adapter].to_s.match?(/(GoodJob::Adapter|good_job)/) ||
            !::Rails.application.config.respond_to?(:good_job) ||
            ::Rails.application.config.good_job[:on_thread_error].nil?
        end

        execution do
          if Honeybadger.config[:"exceptions.enabled"]
            ::ActiveSupport.on_load(:active_job) do
              ::ActiveJob::Base.set_callback(:perform, :around, prepend: true, &ActiveJob.method(:perform_around))
            end
          end

          if config.load_plugin_insights?(:active_job)
            ::ActiveSupport::Notifications.subscribe(/(enqueue_at|enqueue|enqueue_retry|enqueue_all|perform|retry_stopped|discard)\.active_job/, Honeybadger::ActiveJobSubscriber.new)
          end
        end
      end
    end
  end
end
