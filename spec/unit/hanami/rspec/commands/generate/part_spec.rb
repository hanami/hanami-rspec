# frozen_string_literal: true

require "hanami"
require "securerandom"

RSpec.describe Hanami::RSpec::Commands::Generate::Part do
  describe "#call" do
    subject { described_class.new(fs: fs) }

    let(:fs) { Hanami::CLI::Files.new(stdout:) }
    let(:stdout) { StringIO.new }

    let(:app_name) { "Bookshelf" }

    let(:part_name) { "client" }

    context "app" do
      context "without base part" do
        it "generates spec file" do
          within_app_dir do
            subject.call(name: part_name)

            base_part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{app_name}::Views::Part do
                subject { described_class.new(value:) }
                let(:value) { double("value") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/views/part_spec.rb")).to eq(base_part_spec)

            part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{app_name}::Views::Parts::Client do
                subject { described_class.new(value:) }
                let(:value) { double("client") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/views/parts/client_spec.rb")).to eq(part_spec)
          end
        end
      end

      context "with base part" do
        it "generates spec file" do
          within_app_dir do
            fs.touch("spec/views/part_spec.rb")

            subject.call(name: part_name)

            part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{app_name}::Views::Parts::Client do
                subject { described_class.new(value:) }
                let(:value) { double("client") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED

            expect(fs.read("spec/views/parts/client_spec.rb")).to eq(part_spec)
          end
        end
      end

      context "skip_tests given" do
        it "does not generate spec file" do
          within_app_dir do
            subject.call(name: part_name, skip_tests: true)

            expect(fs.exist?("spec/views/parts/client_spec.rb")).to be false
          end
        end
      end
    end

    context "spec file" do
      let(:spec_path) { "spec/views/parts/client_spec.rb" }
      let(:base_spec_path) { "spec/views/part_spec.rb" }
      let(:existing_content) { "# my spec\n" }

      it "creates the spec file if it does not exist" do
        within_app_dir do
          subject.call(name: part_name)

          expect(fs.read(spec_path)).to include("RSpec.describe #{app_name}::Views::Parts::Client")
          expect(stdout.string).to include("create  #{spec_path}")
        end
      end

      it "skips the spec file if it exists" do
        within_app_dir do
          fs.write(spec_path, existing_content)

          subject.call(name: part_name)

          expect(fs.read(spec_path)).to eq(existing_content)
          expect(stdout.string).to include("skip  #{spec_path}")
        end
      end

      it "overwrites the spec file if it exists and force given, but keeps the base part spec" do
        within_app_dir do
          fs.write(spec_path, existing_content)
          fs.write(base_spec_path, existing_content)

          subject.call(name: part_name, force: true)

          expect(fs.read(spec_path)).to include("RSpec.describe #{app_name}::Views::Parts::Client")
          expect(stdout.string).to include("update  #{spec_path}")
          expect(fs.read(base_spec_path)).to eq(existing_content)
        end
      end
    end

    context "slice" do
      let(:slice) { "main" }
      let(:slice_name) { "Main" }

      context "without base part" do
        it "generates spec file" do
          within_app_dir do
            subject.call(slice: slice, name: part_name)

            base_part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{app_name}::Views::Part do
                subject { described_class.new(value:) }
                let(:value) { double("value") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/views/part_spec.rb")).to eq(base_part_spec)

            base_slice_part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{slice_name}::Views::Part do
                subject { described_class.new(value:) }
                let(:value) { double("value") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/slices/#{slice}/views/part_spec.rb")).to eq(base_slice_part_spec)

            part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{slice_name}::Views::Parts::Client do
                subject { described_class.new(value:) }
                let(:value) { double("client") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/slices/#{slice}/views/parts/client_spec.rb")).to eq(part_spec)
          end
        end
      end

      context "with base part" do
        it "generates spec file" do
          within_app_dir do
            fs.touch("spec/views/part_spec.rb")
            fs.touch("spec/slices/#{slice}/views/part_spec.rb")

            subject.call(slice: slice, name: part_name)

            part_spec = <<~EXPECTED
              # frozen_string_literal: true

              RSpec.describe #{slice_name}::Views::Parts::Client do
                subject { described_class.new(value:) }
                let(:value) { double("client") }

                it "works" do
                  expect(subject).to be_kind_of(described_class)
                end
              end
            EXPECTED
            expect(fs.read("spec/slices/#{slice}/views/parts/client_spec.rb")).to eq(part_spec)
          end
        end
      end

      context "skip_tests given" do
        it "does not generate spec file" do
          within_app_dir do
            subject.call(slice: slice, name: part_name, skip_tests: true)

            expect(fs.exist?("spec/slices/#{slice}/views/parts/client_spec.rb")).to be false
          end
        end
      end
    end
  end

  private

  def within_app_dir(app: app_name)
    root = fs.join(TMP, SecureRandom.uuid)
    dir = fs.join(root, app)

    fs.mkdir(dir)
    fs.chdir(dir) do
      app_code = <<~CODE
        # frozen_string_literal: true

        require "hanami"

        module #{app}
          class App < Hanami::App
          end
        end
      CODE
      fs.write("config/app.rb", app_code)

      routes = <<~CODE
        # frozen_string_literal: true

        require "hanami/routes"

        module #{app}
          class Routes < Hanami::Routes
            define do
              root { "Hello from Hanami" }
            end
          end
        end
      CODE
      fs.write("config/routes.rb", routes)

      yield
    end
  ensure
    fs.delete_directory(root)
  end
end
