# 고객 문의 하나. 접수됨(received) → 처리 중(processing) → 답변함(answered) 또는 넘김(handed_off)으로 간다.
class Inquiry < ApplicationRecord
  MAX_BODY_LENGTH = 4000

  # 저장한 뒤에는 아래 전이 메서드로만 바뀐다(ADR 0002의 조건부 갱신).
  attr_readonly :body, :status, :answer, :handoff_reason

  validates :body, presence: true, length: { maximum: MAX_BODY_LENGTH }
  # PostgreSQL의 text는 NUL 문자를 담지 못한다. 저장에서 예외가 나기 전에 거절한다.
  validates :body, format: { without: /\0/ }

  # 전이 메서드는 이 호출이 행을 바꿨을 때만 true를 돌려준다.
  # false면 다른 작업이 먼저 가져갔거나 이미 끝난 문의다. 부른 쪽은 하던 일을 버린다.
  def start_processing
    transition from: "received", to: "processing"
  end

  def answer_with(text)
    transition from: "processing", to: "answered", answer: text
  end

  def hand_off(reason)
    transition from: "processing", to: "handed_off", handoff_reason: reason
  end

  private
    def transition(from:, to:, **result)
      changed = self.class.where(id: id, status: from).update_all(status: to, updated_at: Time.current, **result)
      reload
      changed == 1
    end
end
