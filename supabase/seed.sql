-- Seed data: default categories and badges.
-- Category display names are resolved client-side from `slug` via the
-- app's localization files (see lib/l10n and CategoryX.localizedName).

insert into public.categories (slug, icon_key, sort_order) values
  ('anatomy', 'anatomy', 1),
  ('physiology', 'physiology', 2),
  ('pharmacology', 'pharmacology', 3),
  ('pflege', 'pflege', 4),
  ('clinical_practice', 'clinical_practice', 5),
  ('exams', 'exams', 6),
  ('study', 'study', 7),
  ('ausbildung', 'ausbildung', 8),
  ('life_in_germany', 'life_in_germany', 9),
  ('jobs', 'jobs', 10),
  ('general', 'general', 11)
on conflict (slug) do nothing;

insert into public.badges (key, icon_key, points_threshold) values
  ('rising_star', 'star', 50),
  ('active_member', 'trending_up', 200),
  ('trusted_contributor', 'verified', 500),
  ('nursing_expert', 'workspace_premium', 1000),
  ('community_legend', 'military_tech', 2500)
on conflict (key) do nothing;
