class SearchesController < AuthenticatedController
  RESULT_LIMIT = 10

  before_action :deny_family_only

  def show
    @query = params[:q].to_s.strip
    @residents = search(Resident, :full_name)
    @prescriptions = search(MedicationPrescription, :name).includes(:resident)
    @records = search_records
  end

  private

  def deny_family_only
    return unless current_user.has_role?(:family) && !current_user.staff?

    redirect_to family_residents_path
  end

  def search(model, column)
    return model.none if @query.blank? || !can?(:read, model)

    model.where("unaccent(#{column}) ILIKE unaccent(?)", like_pattern(@query)).order(column, :id).limit(RESULT_LIMIT)
  end

  # Staff can find a record by the resident's name or by its own text.
  def search_records
    return DailyRecord.none if @query.blank? || !can?(:read, DailyRecord)

    DailyRecord.joins(:resident)
               .where("unaccent(residents.full_name) ILIKE unaccent(:query) OR unaccent(daily_records.general_notes) ILIKE unaccent(:query)",
                      query: like_pattern(@query))
               .includes(:resident, :shift)
               .order(recorded_on: :desc, id: :desc)
               .limit(RESULT_LIMIT)
  end
end
