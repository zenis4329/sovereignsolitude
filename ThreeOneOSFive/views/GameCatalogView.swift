import SwiftUI
import UIKit
import AudioToolbox
import Darwin
import MachO

// ==========================================================
// MARK: - BẢNG MÀU CRIMSON VELVET & ROSE GOLD (SANG TRỌNG, DỊU MẮT)
// ==========================================================
private enum LuxuryRubyPalette {
    static let primary = Color(red: 0.78, green: 0.11, blue: 0.26)      // Đỏ nhung rượu vang (#C71C42)
    static let deepPrimary = Color(red: 0.48, green: 0.06, blue: 0.16)  // Đỏ đô trầm ấm (#7A0F29)
    static let soft = Color(red: 0.98, green: 0.56, blue: 0.62)         // Hồng san hô pha ánh vàng (#FA8F9E)
    static let champagne = Color(red: 0.99, green: 0.82, blue: 0.76)    // Ánh Rose-Gold bắt sáng (#FCD1C2)
    static let surface = Color(red: 0.05, green: 0.025, blue: 0.04)     // Nền đen ánh mận trầm (#0D060A)
    static let surfaceTop = Color(red: 0.10, green: 0.04, blue: 0.065)  // Lớp kính trên hơi sáng nhẹ
    static let pillFill = Color(red: 0.85, green: 0.16, blue: 0.30).opacity(0.13)

    static let borderGradient = LinearGradient(
        colors: [
            Color(red: 0.99, green: 0.76, blue: 0.72).opacity(0.48),    // Bắt sáng Rose-Gold góc trên trái
            Color.white.opacity(0.06),
            Color(red: 0.82, green: 0.14, blue: 0.28).opacity(0.38)     // Đỏ nhung góc dưới phải
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let buttonGradient = LinearGradient(
        colors: [
            Color(red: 0.82, green: 0.13, blue: 0.28),
            Color(red: 0.52, green: 0.06, blue: 0.17)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// ==========================================================
// MARK: - BỘ KIỂM TRA ANTI-CRACK & ANTI-DYLIB CHÍNH XÁC
// ==========================================================
struct ContentViewSecurityGuard {
    static func evaluate() -> SecurityStatus {
        let baseStatus = AntiDebug.checkEnvironment()
        if baseStatus != .safe {
            return baseStatus
        }

        if hasUnauthorizedInsertedDylib() {
            return .crackDetected("DYLIB_INJECT")
        }

        return .safe
    }

    private static func hasUnauthorizedInsertedDylib() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let appBundlePath = Bundle.main.bundlePath.lowercased()

        if let envPtr = getenv("DYLD_INSERT_LIBRARIES") {
            let envValue = String(cString: envPtr).trimmingCharacters(in: .whitespacesAndNewlines)
            if !envValue.isEmpty {
                let paths = envValue.split(separator: ":").map { String($0).lowercased() }
                for path in paths {
                    if !path.hasPrefix(appBundlePath) {
                        return true
                    }
                }
            }
        }

        let forbiddenPrefixes = [
            "/library/mobilesubstrate",
            "/usr/lib/tweak",
            "/var/jb/usr/lib/tweak",
            "/var/jb/library/mobilesubstrate",
            "/usr/lib/frida",
            "/var/jb/usr/lib/frida"
        ]

        let imageCount = _dyld_image_count()
        for i in 0..<imageCount {
            guard let namePtr = _dyld_get_image_name(i) else { continue }
            let imagePath = String(cString: namePtr).lowercased()
            for prefix in forbiddenPrefixes {
                if imagePath.hasPrefix(prefix) {
                    return true
                }
            }
        }

        return false
        #endif
    }
}

// ==========================================================
// MARK: - LỚP PHỦ KHÓA CỨNG TOÀN BỘ NÚT KHI PHÁT HIỆN CRACK
// ==========================================================
private struct HardCrackLockOverlay: View {
    let status: SecurityStatus

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: status == .proxyDetected ? "wifi.exclamationmark" : "lock.slash.fill")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundColor(LuxuryRubyPalette.champagne)

                Text(status == .proxyDetected ? "𝐒𝐨𝐯𝐞𝐫𝐞𝐢𝐠𝐧 𝐒𝐨𝐥𝐢𝐭𝐮𝐝𝐞 ........." : "𝐒𝐨𝐯𝐞𝐫𝐞𝐢𝐠𝐧 𝐒𝐨𝐥𝐢𝐭𝐮𝐝𝐞 NO CRACK")
                    .font(.system(size: 23, weight: .bold, design: .serif))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                Text(status == .proxyDetected
                     ? "Phát hiện Proxy / VPN bắt gói tin. Toàn bộ chức năng đã bị vô hiệu hóa."
                     : "Phát hiện can thiệp Dylib / Công cụ Crack. Toàn bộ nút bấm đã bị khóa.")
                    .font(.system(size: 12.5, weight: .regular, design: .monospaced))
                    .foregroundColor(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
            }
            .padding(32)
            .background(LuxuryRubyPalette.surface.opacity(0.96))
            .cornerRadius(22)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(LuxuryRubyPalette.borderGradient, lineWidth: 1.1)
            )
            .padding(26)
        }
        .contentShape(Rectangle())
        .onTapGesture { }
    }
}

// ==========================================================
// MARK: - BACKGROUND
// ==========================================================
struct AppBackground: View {
    let urlString: String

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(red: 0.03, green: 0.015, blue: 0.025)

                if !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    SecureCatalogImage(
                        urlString: urlString,
                        placeholder: Image(systemName: "sparkles")
                    )
                    .id(urlString)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.62)
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.35),
                        Color(red: 0.04, green: 0.015, blue: 0.03).opacity(0.72),
                        Color(red: 0.03, green: 0.015, blue: 0.025).opacity(0.96)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Quầng sáng Rose-Ruby cực dịu phía trên
                RadialGradient(
                    colors: [LuxuryRubyPalette.primary.opacity(0.12), Color.clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: 340
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// ==========================================================
// MARK: - STYLES (CRIMSON VELVET GLASS)
// ==========================================================
extension View {
    func neonCard(cornerRadius: CGFloat = 20, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                LuxuryRubyPalette.surfaceTop.opacity(0.84),
                                LuxuryRubyPalette.surface.opacity(0.90)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LuxuryRubyPalette.borderGradient, lineWidth: 0.9)
            )
            .shadow(color: Color.black.opacity(0.5), radius: 14, y: 6)
    }
}

// ==========================================================
// MARK: - CONTENT VIEW
// ==========================================================
struct ContentView: View {
    @Environment(\.appLanguage) private var language
    @State private var tabNavigation: AppTabNavigationState
    @StateObject private var gameCatalog = GameCatalogStore.shared
    @StateObject private var authManager = CustomAuthManager.shared
    @State private var isTabBarHidden = false
    @State private var guardStatus: SecurityStatus = .safe

    @AppStorage(FeatureVisibility.cleanerStorageKey) private var cleanerEnabled = true
    @AppStorage(AppThemePreferences.accentStorageKey) private var accentRaw = AppThemePreferences.defaultAccent.rawValue

    @Namespace private var tabAnimation
    private let guardTimer = Timer.publish(every: 0.8, on: .main, in: .common).autoconnect()

    init() {
        let initialTab = AppSection.home.rawValue
        _tabNavigation = State(initialValue: AppTabNavigationState(selectedTab: initialTab))
    }

    private var isAllControlsLocked: Bool {
        guardStatus != .safe
        || !authManager.isAuthorized
        || authManager.isInteractionLocked
        || gameCatalog.catalog.resolvedMaintenanceEnabled
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(red: 0.03, green: 0.015, blue: 0.025).ignoresSafeArea()

            Group {
                if tabNavigation.selectedTab == AppSection.home.rawValue {
                    DashboardView(cleanerEnabled: $cleanerEnabled, isLocked: isAllControlsLocked)
                } else {
                    GameCatalogView(isTabBarHidden: $isTabBarHidden)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .disabled(isAllControlsLocked)
            .allowsHitTesting(!isAllControlsLocked)

            if !isTabBarHidden && guardStatus == .safe {
                floatingTabBar
                    .padding(.bottom, 22)
                    .disabled(isAllControlsLocked)
                    .allowsHitTesting(!isAllControlsLocked)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }

            if guardStatus != .safe {
                HardCrackLockOverlay(status: guardStatus)
                    .zIndex(9999)
            }
        }
        .tint(LuxuryRubyPalette.soft)
        .imageScale(.small)
        .onAppear {
            enforceGuardCheck()
        }
        .onReceive(guardTimer) { _ in
            enforceGuardCheck()
        }
    }

    private func enforceGuardCheck() {
        let current = ContentViewSecurityGuard.evaluate()
        if current != guardStatus {
            guardStatus = current
        }
        if current != .safe {
            isTabBarHidden = true
            authManager.lockInteractionsImmediately()
            gameCatalog.disableAllEnabledMods()
            if case .crackDetected = current {
                authManager.purgeTamperedKeyAndKick(reason: "Phát hiện can thiệp Dylib / Crack! Toàn bộ chức năng đã bị khóa.")
            }
        }
    }

    // MARK: TAB BAR
    private var floatingTabBar: some View {
        HStack(spacing: 6) {
            tabButton(icon: "house.fill", title: "Trang chủ", tag: AppSection.home.rawValue)
            tabButton(icon: "lock.shield.fill", title: "Chức năng", tag: AppSection.games.rawValue)
        }
        .padding(6)
        .background(
            Capsule()
                .fill(LuxuryRubyPalette.surface.opacity(0.95))
                .overlay(
                    Capsule()
                        .strokeBorder(LuxuryRubyPalette.borderGradient, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.65), radius: 16, y: 8)
        )
    }

    private func tabButton(icon: String, title: String, tag: Int) -> some View {
        let isSelected = tabNavigation.selectedTab == tag

        return Button {
            guard !isAllControlsLocked else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                tabNavigation.select(tag)
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: isSelected ? .semibold : .medium))

                if isSelected {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                }
            }
            .foregroundColor(isSelected ? .white : .white.opacity(0.48))
            .padding(.horizontal, isSelected ? 20 : 16)
            .padding(.vertical, 11)
            .background(
                ZStack {
                    if isSelected {
                        Capsule()
                            .fill(LuxuryRubyPalette.buttonGradient)
                            .overlay(
                                Capsule()
                                    .strokeBorder(LuxuryRubyPalette.champagne.opacity(0.35), lineWidth: 0.7)
                            )
                            .matchedGeometryEffect(id: "TAB_BG", in: tabAnimation)
                    }
                }
            )
        }
        .disabled(isAllControlsLocked)
        .buttonStyle(.plain)
    }
}

// ==========================================================
// MARK: - DASHBOARD
// ==========================================================
private struct DashboardView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState
    @StateObject private var authManager = CustomAuthManager.shared
    @State private var showSettings = false
    @State private var licenseKeyCopied = false
    @StateObject private var catalogStore = GameCatalogStore.shared
    @Binding var cleanerEnabled: Bool
    let isLocked: Bool
    @AppStorage(AppThemePreferences.accentStorageKey) private var accentRaw = AppThemePreferences.defaultAccent.rawValue

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")
        return formatter
    }()

    private var maskedKeyPreview: String {
        let raw = authManager.savedKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.count > 6 else { return raw.isEmpty ? "CHƯA KÍCH HOẠT" : raw }
        return "\(raw.prefix(4)) •••• \(raw.suffix(4))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground(urlString: authManager.publicBackgroundURL)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        topHeaderBar
                        heroSpotlightCard
                        deviceGridSection
                        licenseCard
                        socialLinksSection

                        Spacer().frame(height: 105)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
                .disabled(isLocked)
                .allowsHitTesting(!isLocked)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: isLocked) { locked in
                if locked {
                    showSettings = false
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(appState)
                    .disabled(isLocked)
                    .allowsHitTesting(!isLocked)
            }
        }
    }

    // MARK: 1. TOP HEADER BAR
    private var topHeaderBar: some View {
        HStack {
            HStack(spacing: 7) {
                Circle()
                    .fill(LuxuryRubyPalette.champagne)
                    .frame(width: 6, height: 6)
                Text("VELVET RUBY • ONLINE")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(LuxuryRubyPalette.champagne.opacity(0.9))
                    .tracking(1.4)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(LuxuryRubyPalette.surface.opacity(0.88)))
            .overlay(Capsule().strokeBorder(LuxuryRubyPalette.borderGradient, lineWidth: 0.9))

            Spacer()

            Button {
                guard !isLocked else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundColor(LuxuryRubyPalette.champagne)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(LuxuryRubyPalette.surface.opacity(0.9)))
                    .overlay(Circle().strokeBorder(LuxuryRubyPalette.borderGradient, lineWidth: 0.9))
            }
            .disabled(isLocked)
            .buttonStyle(ClassicScaleButtonStyle())
        }
    }

    // MARK: 2. HERO SPOTLIGHT CARD
    private var heroSpotlightCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [LuxuryRubyPalette.primary.opacity(0.26), Color.clear],
                            center: .center,
                            startRadius: 24,
                            endRadius: 54
                        )
                    )
                    .frame(width: 102, height: 102)

                Circle()
                    .stroke(LuxuryRubyPalette.borderGradient, lineWidth: 1.5)
                    .frame(width: 84, height: 84)

                CachedRemoteImage(url: catalogStore.catalog.brandAvatarURL.flatMap(URL.init(string:))) {
                    AppLogo(size: 74)
                }
                .scaledToFill()
                .frame(width: 74, height: 74)
                .clipShape(Circle())
            }

            VStack(spacing: 5) {
                Text(catalogStore.catalog.brandTitle ?? "Sovereign Solitude")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, LuxuryRubyPalette.champagne],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .lineLimit(1)

                Text(catalogStore.catalog.brandSubtitle ?? language.text("dashboard.tagline"))
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.65))
                    .lineLimit(1)
            }

            HStack(spacing: 8) {
                badgePill(icon: "checkmark.seal.fill", text: "VIP EDITION")
                badgePill(icon: "bolt.fill", text: "120FPS")
                badgePill(
                    icon: appState.isSupported ? "checkmark.shield.fill" : "xmark.shield.fill",
                    text: appState.isSupported ? "VERIFIED" : "UNSUPPORTED",
                    isError: !appState.isSupported
                )
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .neonCard(cornerRadius: 24, padding: 18)
    }

    private func badgePill(icon: String, text: String, isError: Bool = false) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundColor(isError ? .gray : LuxuryRubyPalette.champagne)
            Text(text)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.7)
        }
        .foregroundColor(.white.opacity(0.92))
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(LuxuryRubyPalette.pillFill)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(LuxuryRubyPalette.champagne.opacity(0.28), lineWidth: 0.7))
    }

    // MARK: 3. DEVICE TELEMETRY
    private var deviceGridSection: some View {
        HStack(spacing: 12) {
            telemetryCard(
                icon: "iphone",
                label: "THIẾT BỊ",
                value: AppInfo.hardwareDisplayName
            )
            telemetryCard(
                icon: "cpu",
                label: "HỆ ĐIỀU HÀNH",
                value: "iOS \(AppInfo.osVersion)"
            )
        }
    }

    private func telemetryCard(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(LuxuryRubyPalette.champagne)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(LuxuryRubyPalette.pillFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(LuxuryRubyPalette.champagne.opacity(0.25), lineWidth: 0.8)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.48))
                    .tracking(0.7)

                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .neonCard(cornerRadius: 18, padding: 12)
    }

    // MARK: 4. LICENSE & KEY CARD
    private var licenseCard: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let remainingTime = calculateRemainingTime(from: authManager.expireDate, currentDate: context.date)
            let isExpired = remainingTime == "Hết Hạn"

            VStack(spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(LuxuryRubyPalette.champagne)
                        Text("THỜI HẠN LICENSE")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.75))
                            .tracking(1.3)
                    }

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(isExpired ? Color.gray : LuxuryRubyPalette.champagne)
                            .frame(width: 5.5, height: 5.5)
                        Text(isExpired ? "EXPIRED" : "ACTIVE")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundColor(isExpired ? .gray : LuxuryRubyPalette.champagne)
                            .tracking(0.9)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(LuxuryRubyPalette.pillFill)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().strokeBorder(
                            isExpired ? Color.gray.opacity(0.35) : LuxuryRubyPalette.champagne.opacity(0.3),
                            lineWidth: 0.8
                        )
                    )
                }

                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(remainingTime)
                            .font(.system(size: 27, weight: .bold, design: .monospaced))
                            .foregroundStyle(
                                isExpired
                                ? AnyShapeStyle(Color.gray)
                                : AnyShapeStyle(LinearGradient(colors: [.white, LuxuryRubyPalette.champagne], startPoint: .leading, endPoint: .trailing))
                            )

                        if !authManager.expireDate.isEmpty {
                            Text("Hết hạn: \(authManager.expireDate)")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundColor(.white.opacity(0.48))
                        }
                    }
                    Spacer()
                }

                Divider().background(Color.white.opacity(0.1))

                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11))
                            .foregroundColor(LuxuryRubyPalette.champagne.opacity(0.85))
                        Text(maskedKeyPreview)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.9))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.11), lineWidth: 0.8)
                    )

                    Button {
                        guard !isLocked else { return }
                        UIPasteboard.general.string = authManager.savedKey
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) { licenseKeyCopied = true }
                        AudioServicesPlaySystemSound(1104)
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation { licenseKeyCopied = false }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: licenseKeyCopied ? "checkmark" : "doc.on.doc.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(licenseKeyCopied ? "Đã chép" : "Copy Key")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(
                                    licenseKeyCopied
                                    ? LuxuryRubyPalette.buttonGradient
                                    : LinearGradient(colors: [LuxuryRubyPalette.primary.opacity(0.28), LuxuryRubyPalette.deepPrimary.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(LuxuryRubyPalette.champagne.opacity(0.35), lineWidth: 0.85)
                        )
                    }
                    .disabled(isLocked)
                    .buttonStyle(ClassicScaleButtonStyle())
                }
            }
            .neonCard(cornerRadius: 22, padding: 16)
        }
    }

    private func calculateRemainingTime(from dateStr: String, currentDate: Date) -> String {
        guard let expDate = Self.dateFormatter.date(from: dateStr) else { return "Không xác định" }
        let diff = Int(expDate.timeIntervalSince(currentDate))
        if diff <= 0 { return "Hết Hạn" }
        let days = diff / 86400
        let hrs = (diff % 86400) / 3600
        let mins = (diff % 3600) / 60
        let secs = diff % 60
        return days > 0
            ? String(format: "%dN %02dH %02dM", days, hrs, mins)
            : String(format: "%02d:%02d:%02d", hrs, mins, secs)
    }

    // MARK: 5. SOCIAL & COMMUNITY LINKS
    private var socialLinksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(LuxuryRubyPalette.champagne)
                Text("CỘNG ĐỒNG & HỖ TRỢ")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.78))
                    .tracking(1.3)
            }

            VStack(spacing: 9) {
                ForEach(catalogStore.catalog.resolvedSocialLinks.prefix(4), id: \.url) { link in
                    Button {
                        guard !isLocked else { return }
                        if let url = URL(string: link.url) { UIApplication.shared.open(url) }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "globe")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(LuxuryRubyPalette.champagne)
                                .frame(width: 30, height: 30)
                                .background(LuxuryRubyPalette.pillFill)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(LuxuryRubyPalette.champagne.opacity(0.25), lineWidth: 0.8)
                                )

                            Text(link.name)
                                .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.94))
                                .lineLimit(1)

                            Spacer()

                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(LuxuryRubyPalette.champagne.opacity(0.65))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.035))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.8)
                        )
                    }
                    .disabled(isLocked)
                    .buttonStyle(ClassicScaleButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .neonCard(cornerRadius: 22, padding: 16)
    }
}

// ==========================================================
// MARK: - NOTICE POPUP
// ==========================================================
struct NoticeBannerView: View {
    let onDismiss: () -> Void
    let onSnoozeOneHour: () -> Void

    @StateObject private var authManager = CustomAuthManager.shared
    @StateObject private var store = GameCatalogStore.shared
    @State private var showContent = false

    private var isLocked: Bool {
        ContentViewSecurityGuard.evaluate() != .safe
        || !authManager.isAuthorized
        || authManager.isInteractionLocked
    }

    private var noticeMessage: String {
        let msg = store.catalog.noticeMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        return msg.isEmpty ? "Chúc Anh Em Chơi Game Vui Vẻ 🥰" : msg
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.86).ignoresSafeArea()

            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(LuxuryRubyPalette.borderGradient, lineWidth: 1.6)
                            .frame(width: 84, height: 84)

                        SecureRemoteImage(
                            urlString: authManager.publicAvatarURL,
                            placeholder: Image(systemName: "person.crop.circle.fill")
                        )
                        .frame(width: 74, height: 74)
                        .clipShape(Circle())
                    }

                    Text(store.catalog.brandTitle ?? "Sovereign Solitude")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, LuxuryRubyPalette.champagne],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    HStack(spacing: 6) {
                        Circle()
                            .fill(LuxuryRubyPalette.champagne)
                            .frame(width: 5, height: 5)
                        Text("THÔNG BÁO HỆ THỐNG")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundColor(LuxuryRubyPalette.champagne)
                            .tracking(1.6)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(LuxuryRubyPalette.pillFill))
                    .overlay(Capsule().strokeBorder(LuxuryRubyPalette.champagne.opacity(0.28), lineWidth: 0.8))
                }
                .padding(.top, 4)

                ScrollView(.vertical, showsIndicators: false) {
                    Text(noticeMessage)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: 150)
                .padding(15)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Color.white.opacity(0.035))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.8)
                        )
                )

                VStack(spacing: 10) {
                    Button {
                        guard !isLocked else { return }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onDismiss()
                    } label: {
                        Text("ĐÃ HIỂU")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(LuxuryRubyPalette.buttonGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(LuxuryRubyPalette.champagne.opacity(0.35), lineWidth: 0.8)
                            )
                    }
                    .disabled(isLocked)
                    .buttonStyle(ClassicScaleButtonStyle())

                    Button {
                        guard !isLocked else { return }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onSnoozeOneHour()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 12, weight: .medium))
                            Text("ẨN TRONG 1 GIỜ")
                                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                .tracking(0.6)
                        }
                        .foregroundColor(.white.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .frame(height: 43)
                        .background(Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                        )
                    }
                    .disabled(isLocked)
                    .buttonStyle(ClassicScaleButtonStyle())
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LuxuryRubyPalette.surface.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(LuxuryRubyPalette.borderGradient, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.65), radius: 20, y: 10)
            )
            .padding(.horizontal, 24)
            .scaleEffect(showContent ? 1 : 0.88)
            .opacity(showContent ? 1 : 0)
            .disabled(isLocked)
            .allowsHitTesting(!isLocked)
        }
        .onAppear {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
                showContent = true
            }
        }
    }
}
