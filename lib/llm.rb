# 앱은 LLM을 이 인터페이스로만 부른다(ADR 0003).
#
#   Llm.client.complete(prompt) # => String
#
# 시간 초과는 Llm::TimeoutError로 알린다. 빈 응답은 빈 문자열로 온다.
module Llm
  class TimeoutError < StandardError; end

  class << self
    attr_writer :client

    # 구현은 아직 가짜 하나다. 실제 어댑터를 더하는 PR이 고르는 방법을 정한다.
    def client
      @client ||= Fake.new(mode: ENV.fetch("FAKE_LLM_MODE", "answer"))
    end
  end
end
