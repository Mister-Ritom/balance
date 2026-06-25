class SupabaseConfig {
  static const url = String.fromEnvironment(
    "SUPABASE_URL",
    defaultValue: "https://iwfsqbcayobbdximzdeq.supabase.co",
  );

  static const anonKey = String.fromEnvironment(
    "SUPABASE_ANON_KEY",
    defaultValue:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Iml3ZnNxYmNheW9iYmR4aW16ZGVxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU1NDUxNDMsImV4cCI6MjA5MTEyMTE0M30.cPF6bFb97lpq3RveXke0sOS3ptn5BfZBqHOJKio_I-s",
  );
}

