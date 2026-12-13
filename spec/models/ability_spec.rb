require 'rails_helper'

RSpec.describe Ability do
  subject(:ability) { described_class.new(user) }

  context 'when anonymous' do
    let(:user) { nil }

    it { is_expected.not_to be_able_to(:manage, User) }
    it { is_expected.not_to be_able_to(:read, Profile.new) }
  end

  context 'when admin' do
    let(:user) { create(:user, :admin) }
    let(:other_profile) { create(:profile) }

    it { is_expected.to be_able_to(:manage, User) }
    it { is_expected.to be_able_to(:manage, other_profile) }
  end

  context 'when manager' do
    let(:user) { create(:user, :manager) }
    let!(:own_profile) { create(:profile, user: user) }
    let(:resident) { create(:resident) }

    it { is_expected.not_to be_able_to(:manage, User) }
    it { is_expected.to be_able_to(:read, own_profile) }
    it { is_expected.not_to be_able_to(:read, create(:profile)) }
    it { is_expected.to be_able_to(:manage, resident) }
    it { is_expected.to be_able_to(:manage, DataSubjectRequest) }
    it { is_expected.to be_able_to(:manage, Consent) }
  end

  context 'when nurse' do
    let(:user) { create(:user, :nurse) }
    let!(:own_profile) { create(:profile, user: user) }
    let(:resident) { create(:resident) }

    it { is_expected.not_to be_able_to(:manage, User) }
    it { is_expected.to be_able_to(:update, own_profile) }
    it { is_expected.not_to be_able_to(:update, create(:profile)) }
    it { is_expected.not_to be_able_to(:read, DataSubjectRequest) }
    it { is_expected.not_to be_able_to(:read, Consent) }
    it { is_expected.to be_able_to(:read, resident) }
    it { is_expected.not_to be_able_to(:create, resident) }
    it { is_expected.to be_able_to(:create, DailyRecord) }

    it 'updates only their own draft' do
      own_draft = create(:daily_record, author: user)
      other_draft = create(:daily_record)
      own_completed = create(:daily_record, :completed, author: user)

      expect(ability).to be_able_to(:update, own_draft)
      expect(ability).not_to be_able_to(:update, other_draft)
      expect(ability).not_to be_able_to(:update, own_completed)
    end
  end

  context 'when manager' do
    let(:user) { create(:user, :manager) }

    it 'updates any daily record, including completed ones' do
      expect(ability).to be_able_to(:update, create(:daily_record))
      expect(ability).to be_able_to(:update, create(:daily_record, :completed))
    end
  end

  context 'when caregiver' do
    let(:user) { create(:user, :caregiver) }

    it { is_expected.not_to be_able_to(:manage, User) }
    it { is_expected.to be_able_to(:read, create(:resident)) }
    it { is_expected.not_to be_able_to(:update, create(:resident)) }
  end

  context 'when a user has no role' do
    let(:user) { create(:user) }

    it { is_expected.not_to be_able_to(:manage, User) }
  end
end
