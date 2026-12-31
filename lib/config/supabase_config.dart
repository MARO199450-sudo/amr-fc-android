/// Supabase configuration for Amr FC (`amr-fc` project in MARO Org).
/// Note: The publishable/anon key is intentionally safe for client apps
/// because all access is protected by Postgres Row Level Security (RLS).
class SupabaseConfig {
  static const String url = 'https://qhvnfmckhcitidbmnagj.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFodm5mbWNraGNpdGlkYm1uYWdqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTg3MDgyMDgsImV4cCI6MjExNDI4NDIwOH0.bHFwJuHhoHBuFclhVQ1sbmcLox75mpZSMZSvNgI8aYk';
  static const String defaultClubId = 'amr-fc-main';
  static const String cardImagesBucket = 'card-images';
}
