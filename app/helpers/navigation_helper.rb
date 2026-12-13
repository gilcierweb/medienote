module NavigationHelper
  # Single source of truth for the app navigation. Both the public navbar and
  # the authenticated sidebar render from this list, filtered by CanCan.
  def navigation_sections
    sections = [
      {
        title: nil,
        items: [
          navigation_item(:dashboard, dashboard_path, "icon-[tabler--dashboard]"),
          navigation_item(:round, daily_records_path, "icon-[tabler--clipboard-list]"),
          navigation_item(:residents, residents_path, "icon-[tabler--users]"),
          navigation_item(:devices, devices_path, "icon-[tabler--device-tablet]")
        ]
      }
    ]

    administration = []
    administration << navigation_item(:audits, audits_path, "icon-[tabler--history]") if can?(:read, Audited::Audit)
    administration << navigation_item(:access_logs, access_logs_path, "icon-[tabler--eye]") if can?(:read, AccessLog)
    administration << navigation_item(:accounts, admin_users_path, "icon-[tabler--users-group]") if can?(:manage, User)
    sections << { title: t("navigation.administration"), items: administration } if administration.any?

    sections
  end

  def navigation_items
    navigation_sections.flat_map { |section| section[:items] }
  end

  def navigation_active?(path)
    current_page?(path) || request.path.start_with?("#{path}/")
  end

  def user_initials(user)
    name = user.profile&.full_name.presence || user.email
    name.split(/[\s@._-]+/).reject(&:blank?).first(2).map { |part| part.first.upcase }.join
  end

  def role_names(user)
    user.roles.map { |role| t("roles.#{role.name}", default: role.name.humanize) }.join(", ")
  end

  private

  def navigation_item(key, path, icon)
    { key: key, path: path, icon: icon, label: t("navigation.#{key}") }
  end
end
