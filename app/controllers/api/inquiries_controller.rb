module Api
  # 접수 API. 문의를 저장하고 큐에 넣은 뒤 바로 응답한다. 처리는 ProcessInquiryJob이 한다.
  class InquiriesController < ActionController::API
    def create
      inquiry = Inquiry.new(body: params[:body].is_a?(String) ? params[:body] : nil)

      if inquiry.save
        ProcessInquiryJob.perform_later(inquiry.id)
        render json: inquiry_json(inquiry), status: :accepted
      else
        render json: { errors: inquiry.errors.full_messages }, status: :unprocessable_content
      end
    end

    def show
      render json: inquiry_json(Inquiry.find(params[:id]))
    end

    private
      def inquiry_json(inquiry)
        inquiry.slice(:id, :status, :answer, :handoff_reason)
      end
  end
end
