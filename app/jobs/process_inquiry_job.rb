# 접수된 문의 하나를 답변함 또는 넘김으로 끝낸다.
class ProcessInquiryJob < ApplicationJob
  # 트랜잭션 안에서 넣어도 커밋된 뒤에 큐에 들어간다(ADR 0002).
  self.enqueue_after_transaction_commit = true

  def perform(inquiry_id)
    inquiry = Inquiry.find_by(id: inquiry_id)
    return unless inquiry&.start_processing

    answer = Llm.client.complete(inquiry.body)
    if answer.present?
      inquiry.answer_with(answer)
    else
      inquiry.hand_off("empty_answer")
    end
  rescue Llm::TimeoutError
    inquiry.hand_off("llm_timeout")
  end
end
