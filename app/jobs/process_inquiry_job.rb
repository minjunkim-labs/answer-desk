# 접수된 문의 하나를 답변함 또는 넘김으로 끝낸다.
class ProcessInquiryJob < ApplicationJob
  # 트랜잭션 안에서 넣어도 커밋된 뒤에 큐에 들어간다(ADR 0002).
  self.enqueue_after_transaction_commit = true

  def perform(inquiry_id)
    # 전이보다 먼저 만든다. 어댑터 설정이 틀려 예외가 나도 문의가 처리 중에 묶이지 않는다.
    llm = Llm.client
    inquiry = Inquiry.find_by(id: inquiry_id)
    return unless inquiry&.start_processing

    answer = llm.complete(inquiry.body)
    if answer.present?
      inquiry.answer_with(answer)
    else
      inquiry.hand_off("empty_answer")
    end
  rescue Llm::TimeoutError
    inquiry.hand_off("llm_timeout")
  end
end
