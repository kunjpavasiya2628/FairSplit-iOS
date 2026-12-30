# Supabase Setup (5 Minutes — EU Frankfurt, GDPR Safe)

1. Go to [supabase.com](https://supabase.com) and create a **Free** project.
2. Select Region: **EU Central (Frankfurt — `eu-central-1`)**.
3. Open **SQL Editor** → paste and run `supabase/schema.sql`.
4. Go to **Authentication → Providers** and enable:
   - **Email** (supports Password + Magic Link)
   - **Apple** (Sign in with Apple)
   - **Google** (OAuth)
5. Copy **Project URL** and **Anon Key** into `FairSplit/Services/SupabaseConfig.swift`.
6. In **Xcode → File → Add Package Dependencies**, add:
   `https://github.com/supabase/supabase-swift`
7. Enable Xcode Capabilities under **Signing & Capabilities**:
   - `Sign in with Apple`
   - `Push Notifications`
   - `Associated Domains` (`applinks:your-domain.de`)
