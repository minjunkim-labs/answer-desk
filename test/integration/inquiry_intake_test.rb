require "test_helper"

class InquiryIntakeTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  teardown do
    Llm.client = nil
  end

  test "접수한 문의가 가짜 LLM의 답으로 끝난다" do
    Llm.client = Llm::Fake.new(mode: "answer")

    post api_inquiries_path, params: { body: "배송은 얼마나 걸리나요?" }, as: :json

    assert_response :accepted
    assert_equal "received", response.parsed_body["status"]
    id = response.parsed_body["id"]

    perform_enqueued_jobs
    get api_inquiry_path(id)

    assert_response :success
    assert_equal "answered", response.parsed_body["status"]
    assert_includes response.parsed_body["answer"], "배송은 얼마나 걸리나요?"
    assert_nil response.parsed_body["handoff_reason"]
  end

  test "LLM이 시간 초과하면 접수한 문의가 넘김으로 끝난다" do
    Llm.client = Llm::Fake.new(mode: "timeout")

    post api_inquiries_path, params: { body: "배송은 얼마나 걸리나요?" }, as: :json
    id = response.parsed_body["id"]

    perform_enqueued_jobs
    get api_inquiry_path(id)

    assert_equal "handed_off", response.parsed_body["status"]
    assert_equal "llm_timeout", response.parsed_body["handoff_reason"]
    assert_nil response.parsed_body["answer"]
  end

  test "접수하면 그 문의의 처리 작업이 큐에 들어간다" do
    assert_enqueued_jobs 1, only: ProcessInquiryJob do
      post api_inquiries_path, params: { body: "영수증을 다시 받을 수 있나요?" }, as: :json
    end

    assert_enqueued_with job: ProcessInquiryJob, args: [ response.parsed_body["id"] ]
  end

  test "본문이 없거나 글이 아니면 접수하지 않는다" do
    rejected = [ {}, { body: "" }, { body: { text: "글이 아닌 값" } }, { body: "환불\u0000문의" }, { body: "가" * (Inquiry::MAX_BODY_LENGTH + 1) } ]

    rejected.each do |params|
      assert_no_difference -> { Inquiry.count } do
        post api_inquiries_path, params: params, as: :json
      end

      assert_response :unprocessable_content
      assert response.parsed_body["errors"].any?
    end

    assert_no_enqueued_jobs
  end

  test "문의 글은 요청 로그에 남지 않게 가린다" do
    post api_inquiries_path, params: { body: "주문자 연락처는 010-0000-0000입니다." }, as: :json

    assert_response :accepted
    assert_equal "[FILTERED]", request.filtered_parameters["body"]
    assert_not_includes request.filtered_parameters.to_s, "010-0000-0000"
  end

  test "없는 문의를 물으면 404다" do
    get api_inquiry_path("00000000-0000-0000-0000-000000000000")

    assert_response :not_found
  end
end
