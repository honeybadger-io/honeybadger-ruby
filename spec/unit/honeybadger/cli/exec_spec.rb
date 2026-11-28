require "thor"
require "honeybadger/cli/exec"

describe Honeybadger::CLI::Exec do
  let(:backend) { instance_double(Honeybadger::Backend::Null) }
  let(:config) { Honeybadger::Config.new(api_key: "asdf", logger: NULL_LOGGER, backend: :null) }
  let(:options) { {quiet: true} }
  let(:args) { ["echo", "hello"] }

  subject(:cli) { described_class.new(options, args, config) }

  before do
    allow(config).to receive(:backend).and_return(backend)
  end

  describe "#run" do
    context "when the command succeeds with no stderr" do
      let(:status) { instance_double(Process::Status, success?: true, pid: 1234, to_i: 0) }

      before do
        allow(Open3).to receive(:capture3).with("echo hello").and_return(["hello\n", "", status])
      end

      it "does not notify Honeybadger" do
        expect(backend).not_to receive(:notify)
        cli.run
      end
    end

    context "when the command fails" do
      let(:status) { instance_double(Process::Status, success?: false, pid: 1234, to_i: 256) }
      let(:response) { instance_double(Honeybadger::Backend::Response, success?: true) }

      before do
        allow(Open3).to receive(:capture3).with("echo hello").and_return(["out", "err", status])
      end

      it "notifies Honeybadger with the command result details" do
        expect(backend).to receive(:notify).with(
          :notices,
          hash_including(
            error: hash_including(
              class: "honeybadger exec error",
              message: include("PROCESS ID: 1234", "RESULT CODE: 256", "err", "out")
            ),
            request: hash_including(
              component: "echo",
              context: hash_including(command: "echo hello", code: 256, pid: 1234)
            )
          )
        ).and_return(response)

        expect { cli.run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(0) }
      end
    end

    context "when the command is not executable" do
      let(:response) { instance_double(Honeybadger::Backend::Response, success?: true) }

      before do
        allow(Open3).to receive(:capture3).with("echo hello").and_raise(Errno::EACCES)
      end

      it "notifies Honeybadger with exit code 126 and nil pid" do
        expect(backend).to receive(:notify).with(
          :notices,
          hash_including(
            error: hash_including(
              message: include("not executable")
            ),
            request: hash_including(
              context: hash_including(code: 126, pid: nil)
            )
          )
        ).and_return(response)

        expect { cli.run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(0) }
      end
    end

    context "when the command is not found" do
      let(:response) { instance_double(Honeybadger::Backend::Response, success?: true) }

      before do
        allow(Open3).to receive(:capture3).with("echo hello").and_raise(Errno::ENOENT)
      end

      it "notifies Honeybadger with exit code 127 and nil pid" do
        expect(backend).to receive(:notify).with(
          :notices,
          hash_including(
            error: hash_including(
              message: include("not found")
            ),
            request: hash_including(
              context: hash_including(code: 127, pid: nil)
            )
          )
        ).and_return(response)

        expect { cli.run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(0) }
      end
    end
  end
end
