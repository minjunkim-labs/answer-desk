module Llm
  # 모델 없이 도는 가짜 LLM. 실제 LLM의 실패(시간 초과, 빈 응답)를 mode로 흉내 낸다.
  class Fake
    MODES = %w[ answer timeout empty ].freeze

    def initialize(mode: "answer")
      @mode = mode.to_s
      raise ArgumentError, "mode는 #{MODES.join(", ")} 가운데 하나다: #{mode.inspect}" unless MODES.include?(@mode)
    end

    def complete(prompt)
      case @mode
      when "timeout" then raise TimeoutError, "가짜 LLM: 시간 초과"
      when "empty" then ""
      else "가짜 답변: #{prompt.truncate(80)}"
      end
    end
  end
end
