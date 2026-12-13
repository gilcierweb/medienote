# Pagy ships its translations as gem locale files; Rails does not load them automatically.
I18n.load_path += Dir[Pagy::ROOT.join("locales", "*.yml").to_s]
