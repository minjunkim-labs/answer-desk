# 임시: Ruby 4.0.10에서 bin/dev(Puma)와 bin/jobs를 실제로 띄워 본다. 다음 커밋에서 지운다.
require "test_helper"
require "net/http"

class TmpBootSmokeTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  CHILD_ENV = { "RAILS_ENV" => "test", "RUBYOPT" => "-W:deprecated", "PORT" => "3999" }.freeze

  test "bin/dev가 뜨고 /up이 200을 돌려준다" do
    run_child("bin/dev") do
      wait_until { Net::HTTP.get_response(URI("http://127.0.0.1:3999/up")).code == "200" rescue false }
    end
  end

  test "bin/jobs가 넣은 작업을 실행한다" do
    marker = Rails.root.join("tmp/smoke_marker")
    marker.delete if marker.exist?
    SolidQueue::RecurringJob.queue_adapter = :solid_queue
    SolidQueue::RecurringJob.perform_later("File.write(#{marker.to_s.inspect}, RUBY_VERSION)")
    run_child("bin/jobs") do
      wait_until { marker.exist? && SolidQueue::Job.where.not(finished_at: nil).exists? }
    end
    puts "SMOKE job ran on Ruby #{marker.read}"
    assert_equal RUBY_VERSION, marker.read
  ensure
    SolidQueue::Job.delete_all
  end

  private
    def run_child(command)
      out = Rails.root.join("tmp/smoke_#{File.basename(command)}.log").to_s
      pid = Process.spawn(CHILD_ENV, command, out: out, err: [ :child, :out ])
      ok = yield
      Process.kill("TERM", pid)
      Process.wait(pid)
      puts "SMOKE #{command} ok=#{ok.inspect} exit=#{$?.exitstatus.inspect}", File.read(out)
      assert ok, "#{command} 응답 없음"
    end

    def wait_until(seconds: 40)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
      until (value = yield)
        return false if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
        sleep 0.5
      end
      value
    end
end
