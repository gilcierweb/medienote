# Synthetic accounts for local development. Never use these credentials in production.
seed_password = ENV.fetch('SEED_PASSWORD', 'ChangeMe123!')

seed_users = {
  admin: { email: 'admin@medienote.test', full_name: 'Administrador' },
  manager: { email: 'manager@medienote.test', full_name: 'Gestor' },
  nurse: { email: 'nurse@medienote.test', full_name: 'Enfermeiro(a)' },
  caregiver: { email: 'caregiver@medienote.test', full_name: 'Cuidador(a)' }
}

seed_users.each do |role_name, attributes|
  user = User.find_or_initialize_by(email: attributes[:email])
  user.password = seed_password if user.new_record?
  user.save!
  user.profile || user.build_profile(full_name: attributes[:full_name])
  user.profile.save!
  user.add_role(role_name) unless user.has_role?(role_name)
end
