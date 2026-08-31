import Foundation

enum AppConfig {
    /// Same Supabase project as Eat Sattvic (anon key is public client-side).
    /// Override with env DRUIDLOOP_SUPABASE_URL / DRUIDLOOP_SUPABASE_ANON_KEY if needed.
    static let supabaseURL = URL(
        string: ProcessInfo.processInfo.environment["DRUIDLOOP_SUPABASE_URL"]
            ?? "https://npcdmiksjnqoooyxyllu.supabase.co"
    )!

    static let supabaseAnonKey =
        ProcessInfo.processInfo.environment["DRUIDLOOP_SUPABASE_ANON_KEY"]
        ?? "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wY2RtaWtzam5xb29veXh5bGx1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTcwODg5MDQsImV4cCI6MjA3MjY2NDkwNH0.OPI0bFrntcXTGk6ywdu94T4fA5npEDCVg1w47pN4lAY"

    static let appName = "DruidLoop"
    static let hardFloorLine = "Never meat, fish, seafood, or eggs — across every diet."
}
