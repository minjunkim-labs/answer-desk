require "test_helper"

class Llm::FakeTest < ActiveSupport::TestCase
  test "answer 모드는 받은 글이 든 답을 돌려준다" do
    assert_includes Llm::Fake.new(mode: "answer").complete("환불 문의"), "환불 문의"
  end

  test "timeout 모드는 시간 초과를 낸다" do
    assert_raises(Llm::TimeoutError) { Llm::Fake.new(mode: "timeout").complete("환불 문의") }
  end

  test "empty 모드는 빈 응답을 돌려준다" do
    assert_equal "", Llm::Fake.new(mode: "empty").complete("환불 문의")
  end

  test "모르는 모드로는 만들 수 없다" do
    assert_raises(ArgumentError) { Llm::Fake.new(mode: "slow") }
  end
end
