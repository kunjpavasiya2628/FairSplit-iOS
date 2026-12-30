import Foundation

/// Configure these two values after creating your free Supabase project (EU Frankfurt `eu-central-1`).
/// See `supabase/README_SUPABASE.md` and `supabase/schema.sql`.
enum SupabaseConfig {
    static let projectURL = "https://YOUR_PROJECT_ID.supabase.co"
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"
    static let region = "eu-central-1 (Frankfurt, GDPR)"

    static var isConfigured: Bool {
        !projectURL.contains("YOUR_PROJECT_ID") && !anonKey.contains("YOUR_SUPABASE_ANON_KEY")
    }
}
