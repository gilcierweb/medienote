class DailyRecordAddendaController < AuthenticatedController
  def create
    @daily_record = DailyRecord.find(params[:daily_record_id])
    authorize! :create_addendum, @daily_record

    @addendum = @daily_record.addenda.new(content: params.dig(:daily_record_addendum, :content), author: current_user)

    if @addendum.save
      redirect_to daily_record_path(@daily_record), notice: t(".created")
    else
      redirect_to daily_record_path(@daily_record), alert: @addendum.errors.full_messages.to_sentence
    end
  end
end
