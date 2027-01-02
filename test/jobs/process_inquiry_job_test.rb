require "test_helper"

class ProcessInquiryJobTest < ActiveJob::TestCase
  class CountingLlm
    attr_reader :calls

    def initialize
      @calls = 0
    end

    def complete(_prompt)
      @calls += 1
      "센 답"
    end
  end

  setup do
    @inquiry = Inquiry.create!(body: "배송은 얼마나 걸리나요?")
  end

  teardown do
    Llm.client = nil
  end

  test "LLM이 답하면 문의가 답변함으로 끝난다" do
    Llm.client = Llm::Fake.new(mode: "answer")

    ProcessInquiryJob.perform_now(@inquiry.id)

    @inquiry.reload
    assert_equal "answered", @inquiry.status
    assert_includes @inquiry.answer, "배송은 얼마나 걸리나요?"
    assert_nil @inquiry.handoff_reason
  end

  test "LLM이 시간 초과하면 문의를 넘긴다" do
    Llm.client = Llm::Fake.new(mode: "timeout")

    ProcessInquiryJob.perform_now(@inquiry.id)

    @inquiry.reload
    assert_equal [ "handed_off", "llm_timeout", nil ], [ @inquiry.status, @inquiry.handoff_reason, @inquiry.answer ]
  end

  test "LLM이 빈 응답을 주면 문의를 넘긴다" do
    Llm.client = Llm::Fake.new(mode: "empty")

    ProcessInquiryJob.perform_now(@inquiry.id)

    @inquiry.reload
    assert_equal [ "handed_off", "empty_answer", nil ], [ @inquiry.status, @inquiry.handoff_reason, @inquiry.answer ]
  end

  test "같은 문의의 작업이 두 번 돌면 두 번째는 하던 일을 버린다" do
    Llm.client = llm = CountingLlm.new

    2.times { ProcessInquiryJob.perform_now(@inquiry.id) }

    assert_equal 1, llm.calls
    assert_equal "answered", @inquiry.reload.status
  end

  test "어댑터 설정이 틀리면 문의를 처리 중으로 바꾸지 않고 실패한다" do
    Llm.client = nil
    mode_before = ENV["FAKE_LLM_MODE"]
    ENV["FAKE_LLM_MODE"] = "없는 모드"

    assert_raises(ArgumentError) { ProcessInquiryJob.perform_now(@inquiry.id) }
    assert_equal "received", @inquiry.reload.status
  ensure
    ENV["FAKE_LLM_MODE"] = mode_before
  end

  test "없는 문의의 작업은 LLM을 부르지 않고 끝난다" do
    Llm.client = llm = CountingLlm.new

    ProcessInquiryJob.perform_now("00000000-0000-0000-0000-000000000000")

    assert_equal 0, llm.calls
  end

  test "트랜잭션 안에서 넣은 작업은 커밋된 뒤에 큐에 들어간다" do
    Inquiry.transaction do
      ProcessInquiryJob.perform_later(@inquiry.id)

      assert_no_enqueued_jobs
    end

    assert_enqueued_with job: ProcessInquiryJob, args: [ @inquiry.id ]
  end

  test "되돌린 트랜잭션에서 넣은 작업은 큐에 들어가지 않는다" do
    Inquiry.transaction do
      ProcessInquiryJob.perform_later(@inquiry.id)

      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs
  end
end
