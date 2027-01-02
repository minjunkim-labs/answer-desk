require "test_helper"

class InquiryTest < ActiveSupport::TestCase
  setup do
    @inquiry = Inquiry.create!(body: "환불은 어떻게 하나요?")
  end

  test "새 문의는 접수됨 상태로 저장된다" do
    assert_equal "received", @inquiry.reload.status
  end

  test "본문이 비었거나 한도보다 길면 저장하지 않는다" do
    assert_not Inquiry.new(body: " ").save
    assert_not Inquiry.new(body: "가" * (Inquiry::MAX_BODY_LENGTH + 1)).save
    assert Inquiry.new(body: "가" * Inquiry::MAX_BODY_LENGTH).save
  end

  test "본문에 NUL 문자가 있으면 저장하지 않는다" do
    assert_not Inquiry.new(body: "환불\u0000문의").save
  end

  test "같은 문의의 처리 시작은 한 번만 성공한다" do
    same_inquiry = Inquiry.find(@inquiry.id)

    assert @inquiry.start_processing
    assert_not same_inquiry.start_processing
    assert_equal "processing", same_inquiry.status
  end

  test "처리 중인 문의는 답변함으로 끝난다" do
    @inquiry.start_processing

    assert @inquiry.answer_with("영업일 3일 안에 환불됩니다.")
    assert_equal [ "answered", "영업일 3일 안에 환불됩니다.", nil ], result_of(@inquiry)
  end

  test "처리 중인 문의는 넘김으로 끝난다" do
    @inquiry.start_processing

    assert @inquiry.hand_off("empty_answer")
    assert_equal [ "handed_off", nil, "empty_answer" ], result_of(@inquiry)
  end

  test "처리를 시작하지 않은 문의는 끝낼 수 없다" do
    assert_not @inquiry.answer_with("답")
    assert_not @inquiry.hand_off("empty_answer")
    assert_equal [ "received", nil, nil ], result_of(@inquiry)
  end

  test "끝난 문의는 다시 바뀌지 않는다" do
    @inquiry.start_processing
    @inquiry.answer_with("첫 답")

    assert_not @inquiry.start_processing
    assert_not @inquiry.answer_with("늦게 온 답")
    assert_not @inquiry.hand_off("llm_timeout")
    assert_equal [ "answered", "첫 답", nil ], result_of(@inquiry)
  end

  test "상태와 결과는 전이 메서드 밖에서 고칠 수 없다" do
    assert_raises(ActiveRecord::ReadonlyAttributeError) { @inquiry.update!(status: "answered") }
    assert_raises(ActiveRecord::ReadonlyAttributeError) { @inquiry.update!(answer: "전이 없이 쓴 답") }
    assert_equal [ "received", nil, nil ], result_of(@inquiry)
  end

  test "정해진 상태 밖의 값은 데이터베이스가 거절한다" do
    assert_raises(ActiveRecord::StatementInvalid) do
      Inquiry.where(id: @inquiry.id).update_all(status: "lost")
    end
  end

  private
    def result_of(inquiry)
      Inquiry.where(id: inquiry.id).pick(:status, :answer, :handoff_reason)
    end
end
