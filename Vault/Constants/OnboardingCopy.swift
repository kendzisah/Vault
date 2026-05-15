import Foundation

// §13 — centralized copy. Plain Swift today; structured so a future
// Localizable.strings migration is mechanical.
enum OnboardingCopy {

    // MARK: - Welcome carousel (§5.1)

    static let welcomeSlide1Headline = "Your budget. Your device. Nobody else's."
    static let welcomeSlide1Body     = "Envelope budgeting that lives entirely on your iPhone."

    static let welcomeSlide2Headline = "Works completely offline."
    static let welcomeSlide2Body     = "Zero network calls. Verified before every release."

    static let welcomeSlide3Headline = "Pay how you want."
    static let welcomeSlide3Body     = "Lifetime, or yearly if you'd rather try first. Your choice."

    static let unlockCTA   = "Unlock Vault"
    static let demoCTA     = "Try Demo Mode"
    static let restoreCTA  = "Restore Purchase"
    static let skipLabel   = "Skip"

    // MARK: - Attribution survey (§5.2)

    static let attributionTitle = "Quick favor — how did you hear about Vault?"
    static let attributionSubtitle = "Helps us reach more people who want privacy-first budgeting. Stays on your device unless you choose to share it."
    static let attributionFooter = "We never send this anywhere automatically. You can review and email it to us from Settings → Help us improve."

    static let attributionOptions: [String] = [
        "App Store search",
        "Friend or family",
        "Reddit",
        "YouTube",
        "Podcast",
        "Hacker News / blog",
        "Twitter/X / Mastodon",
        "Apple Search Ads",
        "Other"
    ]

    // MARK: - Paywall FAQ (§5.3)

    struct FAQ { let question: String; let answer: String }

    static let paywallFAQ: [FAQ] = [
        FAQ(
            question: "Why isn't there a free version?",
            answer: "We don't have ads or trackers — the price covers development and the audit. Pick lifetime if you're sure, or yearly if you'd rather try at a lower commitment."
        ),
        FAQ(
            question: "What happens to my data?",
            answer: "It lives in your device's local SwiftData store. You control backups."
        ),
        FAQ(
            question: "Will it sync between my devices?",
            answer: "Not in v1. Local backup/restore only. Sync would require a server, which we won't build."
        ),
        FAQ(
            question: "Can I refund?",
            answer: "Yes — Apple handles refunds via Report a Problem within 90 days."
        ),
        FAQ(
            question: "Can I cancel the yearly subscription?",
            answer: "Anytime in iOS Settings → Apple ID → Subscriptions. You keep access until the period ends."
        )
    ]

    // MARK: - Setup wizard (§5.4–5.7)

    static let currencyTitle    = "Pick your currency"
    static let currencySubtitle = "We'll format every amount with this. Change it anytime in Settings."

    static let incomeTitle    = "What's your typical monthly income?"
    static let incomeSubtitle = "We'll show this on your dashboard so you can see whether your envelopes add up to what you earn. Extras you log later get added on top."
    static let incomeSkipCTA  = "I'll set this up later"

    static let methodTitle = "Three ways to think about envelopes"
    struct MethodCard { let icon: String; let title: String; let body: String }
    static let methodCards: [MethodCard] = [
        MethodCard(
            icon: "rectangle.3.group.fill",
            title: "Per-category envelopes",
            body: "Make one envelope per spending area: Groceries, Rent, Fun Money."
        ),
        MethodCard(
            icon: "creditcard.fill",
            title: "One discretionary envelope",
            body: "Track one big 'spending' envelope and keep fixed bills outside it."
        ),
        MethodCard(
            icon: "calendar.badge.clock",
            title: "Payday-aligned envelopes",
            body: "Reset envelopes when you get paid instead of by calendar month."
        )
    ]
    static let methodCTA = "Got it — let's create one"

    static let envelopeNameSuggestions = [
        "Groceries", "Rent", "Gas", "Dining", "Fun Money"
    ]

    static let firstEnvelopeNameTitle      = "Name your first envelope"
    static let firstEnvelopeFrequencyTitle = "How often does it reset?"
    static let firstEnvelopeAmountTitle    = "How much goes in it?"
    static let firstEnvelopeRecapTitle     = "Here's your envelope"
    static let firstEnvelopeSuccessTitle   = "🎉 You made your first envelope."
    static let firstEnvelopeSuccessCTA     = "Continue setup"

    // MARK: - Face ID (§5.8)

    static let faceIDTitle    = "Lock Vault with Face ID?"
    static let faceIDSubtitle = "Adds a biometric prompt every time you open the app."
    static let faceIDToggle   = "Enable Face ID app lock"
    static let faceIDUnavailable = "Biometric authentication isn't available on this device."

    // MARK: - Notifications (§5.9)

    static let notifTitle    = "Pick the reminders you want"
    static let notifSubtitle = "All notifications stay on this device. No remote servers."
    static let notifDailyToggle      = "Daily logging reminder"
    static let notifLowBalanceToggle = "Low envelope balance"
    static let notifEndOfPeriodToggle = "End-of-period summary"
    static let notifDeniedHelp = "Notifications are off in iOS Settings. Tap to open."

    // Body bank for daily reminders (§10.1).
    static let dailyReminderBodies = [
        "Log today's spending in Vault.",
        "Quick check-in: anything to add to your envelopes?",
        "30 seconds to keep your budget honest.",
        "Did anything land on your card today?",
        "Tap to log today's spend before you forget."
    ]

    // MARK: - Demo mode (§5.11)

    static let demoBannerLabel = "Demo mode — tap to exit"
    static let demoExitTitle   = "Leave demo mode?"
    static let demoExitMessage = "Your real data is untouched."
    static let demoExitConfirm = "Exit demo"

    // MARK: - Coachmarks (§5.10)

    struct Coachmark { let id: Int; let copy: String }
    static let coachmarks: [Coachmark] = [
        Coachmark(id: 1, copy: "This is your monthly pot — total income across all envelopes."),
        Coachmark(id: 2, copy: "The donut shows how your income is allocated across envelopes."),
        Coachmark(id: 3, copy: "Tap an envelope to log a spend, see history, or adjust the limit."),
        Coachmark(id: 4, copy: "New transactions live here. Pick an envelope, enter the amount, done."),
        Coachmark(id: 5, copy: "Backup, restore, currency, and Face ID live in Settings.")
    ]

    // MARK: - Help us improve (§8 SettingsView edits)

    static let helpUsImproveTitle = "Help us improve"
    static let helpUsImproveBody  = "If you'd like, share your survey answer and Apple Search Ads token with the developer. Nothing leaves your device until you tap Send."
    static let helpUsImproveSendCTA = "Email this to the developer"

    // MARK: - Tiered paywall

    static let tierAnnualLabel    = "Yearly"
    static let tierAnnualSuffix   = "/ year"
    static let tierLifetimeLabel  = "Lifetime"
    static let tierLifetimeSuffix = "· one time"
    static let recommendedBadge   = "Best value"
    static let introOfferBadge    = "Intro offer"
    static let paywallContinueCTA = "Continue"
    static let maybeLaterCTA      = "Maybe later — try the demo"

    // MARK: - Second-chance paywall

    static let secondChanceHeadline = "Still on the fence?"
    static let secondChanceBody     = "Same Vault, same privacy. Pick the tier that works — or stay in the demo a while."
    static let stayInDemoCTA        = "Stay in the demo"

    // MARK: - Manage subscription

    static let manageSubscriptionLabel = "Manage subscription"
    static let manageSubscriptionHint  = "Opens iOS Settings to cancel or change your plan."
}
