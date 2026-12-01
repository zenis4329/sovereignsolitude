import SwiftUI
import UIKit
import AudioToolbox
import Darwin
import MachO

// ==========================================================
// MARK: - BẢNG MÀU ĐỎ NEON (CRIMSON NEON PALETTE)
// ==========================================================
private enum NeonRedPalette {
    static let primary = Color(red: 1.0, green: 0.11, blue: 0.24)      // Đỏ Neon rực (#FF1C3D)
    static let bright = Color(red: 1.0, green: 0.32, blue: 0.42)       // Đỏ sáng phát quang
    static let deep = Color(red: 0.45, green: 0.02, blue: 0.08)        // Đỏ thẫm nền card
    static let glow = Color(red: 1.0, green: 0.08, blue: 0.20)         // Ánh sáng tỏa (Shadow)
}

// ==========================================================
// MARK: - BỘ KIỂM TRA ANTI-CRACK & ANTI-DYLIB CHÍNH XÁC (KHÔNG BẮT NHẦM KÝ IPA)
// ==========================================================
struct ContentViewSecurityGuard {
    /// Kiểm tra môi trường + dylib lạ tiêm từ ngoài bundle của ứng dụng
    static func evaluate() -> SecurityStatus {
        // 1. Lấy kết quả kiểm tra chuẩn từ AntiDebug (Debugger, Frida, Hook Libs, Proxy)
        let baseStatus = AntiDebug.checkEnvironment()
        if baseStatus != .safe {
            return baseStatus
        }

        // 2. Kiểm tra biến môi trường DYLD_INSERT_LIBRARIES (chỉ bắt dylib ngoài thư mục app hoặc dylib hook)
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

        // Kiểm tra biến môi trường DYLD_INSERT_LIBRARIES
        if let envPtr = getenv("DYLD_INSERT_LIBRARIES") {
            let envValue = String(cString: envPtr).trimmingCharacters(in: .whitespacesAndNewlines)
            if !envValue.isEmpty {
                let paths = envValue.split(separator: ":").map { String($0).lowercased() }
                for path in paths {
                    // Nếu dylib không nằm trong chính gói .app hiện tại -> chắc chắn bị tiêm từ ngoài
                    if !path.hasPrefix(appBundlePath) {
                        return true
                    }
                }
            }
        }

        // Quét các image đang nạp: chỉ chặn dylib nằm trong thư mục tweak/jailbreak bên ngoài hệ thống iOS chuẩn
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
                    .font(.system(size: 42, weight: .bold))
                    .foregroundColor(NeonRedPalette.primary)
                    .shadow(color: NeonRedPalette.glow.opacity(0.9), radius: 12)

                Text(status == .proxyDetected ? "𝐒𝐨𝐯𝐞𝐫𝐞𝐢𝐠𝐧 𝐒𝐨𝐥𝐢𝐭𝐮𝐝𝐞 ........." : "𝐒𝐨𝐯𝐞𝐫𝐞𝐢𝐠𝐧 𝐒𝐨𝐥𝐢𝐭𝐮𝐝𝐞 NO CRACK")
                    .font(.system(size: 24, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .shadow(color: NeonRedPalette.glow.opacity(0.9), radius: 12)

                Text(status == .proxyDetected
                     ? "Phát hiện Proxy / VPN bắt gói tin. Toàn bộ chức năng đã bị vô hiệu hóa."
                     : "Phát hiện can thiệp Dylib / Công cụ Crack. Toàn bộ nút bấm đã bị khóa.")
                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
            }
            .padding(32)
            .background(Color(red: 0.1, green: 0.0, blue: 0.02).opacity(0.96))
            .cornerRadius(22)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(NeonRedPalette.primary.opacity(0.9), lineWidth: 1.8)
            )
            .shadow(color: NeonRedPalette.glow.opacity(0.45), radius: 16)
            .padding(26)
        }
        .contentShape(Rectangle())
        .onTapGesture { } // Chặn tuyệt đối mọi thao tác chạm xuyên qua
    }
}

// ==========================================================
// MARK: - BACKGROUND (HIỂN THỊ RÕ ẢNH NỀN TRONG NAVIGATIONSTACK)
// ==========================================================
struct AppBackground: View {
    let urlString: String

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                if !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    SecureCatalogImage(
                        urlString: urlString,
                        placeholder: Image(systemName: "sparkles")
                    )
                    .id(urlString)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.65)
                }

                // Vignette đen pha ánh đỏ nhẹ ở đáy để nổi bật viền đỏ neon
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.35),
                        Color.black.opacity(0.62),
                        Color(red: 0.08, green: 0.0, blue: 0.02).opacity(0.92)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// ==========================================================
// MARK: - STYLES (NEON RED - TỐI GIẢN, NHẸ GPU)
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
                                Color(red: 0.08, green: 0.01, blue: 0.02).opacity(0.84),
                                Color.black.opacity(0.82)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                NeonRedPalette.primary,
                                NeonRedPalette.primary.opacity(0.32),
                                NeonRedPalette.bright.opacity(0.9)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.25
                    )
            )
            .shadow(color: NeonRedPalette.glow.opacity(0.28), radius: 9)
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
            Color.black.ignoresSafeArea()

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
        .tint(NeonRedPalette.primary)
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

    // MARK: TAB BAR (ĐEN TUYỀN + VIỀN ĐỎ NEON)
    private var floatingTabBar: some View {
        HStack(spacing: 6) {
            tabButton(icon: "house.fill", title: "Trang chủ", tag: AppSection.home.rawValue)
            tabButton(icon: "lock.shield.fill", title: "Chức năng", tag: AppSection.games.rawValue)
        }
        .padding(7)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.92))
                .overlay(
                    Capsule()
                        .strokeBorder(
                            LinearGradient(
                                colors: [NeonRedPalette.primary, NeonRedPalette.primary.opacity(0.4), NeonRedPalette.bright],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1.3
                        )
                )
                .shadow(color: NeonRedPalette.glow.opacity(0.45), radius: 12)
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
                    .font(.system(size: 16, weight: isSelected ? .bold : .medium))

                if isSelected {
                    Text(title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .lineLimit(1)
                }
            }
            .foregroundColor(isSelected ? .white : .white.opacity(0.55))
            .padding(.horizontal, isSelected ? 20 : 16)
            .padding(.vertical, 11)
            .background(
                ZStack {
                    if isSelected {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [NeonRedPalette.primary, Color(red: 0.78, green: 0.04, blue: 0.16)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: NeonRedPalette.glow.opacity(0.75), radius: 8)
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
// MARK: - DASHBOARD (BỐ CỤC MỚI: SPOTLIGHT CENTER + GRID 2 CỘT)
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
                    .fill(NeonRedPalette.primary)
                    .frame(width: 7, height: 7)
                    .shadow(color: NeonRedPalette.glow, radius: 5)
                Text("CRIMSON CORE • ONLINE")
                    .font(.system(size: 10.5, weight: .black, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .tracking(1.5)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.black.opacity(0.78)))
            .overlay(Capsule().strokeBorder(NeonRedPalette.primary.opacity(0.65), lineWidth: 1))

            Spacer()

            Button {
                guard !isLocked else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(NeonRedPalette.bright)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.black.opacity(0.82)))
                    .overlay(Circle().strokeBorder(NeonRedPalette.primary.opacity(0.9), lineWidth: 1.2))
                    .shadow(color: NeonRedPalette.glow.opacity(0.45), radius: 7)
            }
            .disabled(isLocked)
            .buttonStyle(ClassicScaleButtonStyle())
        }
    }

    // MARK: 2. HERO SPOTLIGHT CARD (BỐ CỤC TRUNG TÂM CÂN ĐỐI)
    private var heroSpotlightCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [NeonRedPalette.glow.opacity(0.42), Color.clear],
                            center: .center,
                            startRadius: 24,
                            endRadius: 54
                        )
                    )
                    .frame(width: 104, height: 104)

                Circle()
                    .stroke(
                        AngularGradient(
                            colors: [NeonRedPalette.primary, .white.opacity(0.8), NeonRedPalette.primary],
                            center: .center
                        ),
                        lineWidth: 2
                    )
                    .frame(width: 86, height: 86)
                    .shadow(color: NeonRedPalette.glow.opacity(0.8), radius: 8)

                CachedRemoteImage(url: catalogStore.catalog.brandAvatarURL.flatMap(URL.init(string:))) {
                    AppLogo(size: 74)
                }
                .scaledToFill()
                .frame(width: 74, height: 74)
                .clipShape(Circle())
                .overlay(Circle().stroke(NeonRedPalette.primary.opacity(0.6), lineWidth: 1))
            }

            VStack(spacing: 5) {
                Text(catalogStore.catalog.brandTitle ?? "Sovereign Solitude")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .shadow(color: NeonRedPalette.glow.opacity(0.75), radius: 8)

                Text(catalogStore.catalog.brandSubtitle ?? language.text("dashboard.tagline"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.72))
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
                .font(.system(size: 8.5, weight: .bold))
                .foregroundColor(isError ? .red : NeonRedPalette.bright)
            Text(text)
                .font(.system(size: 9, weight: .black, design: .monospaced))
                .tracking(0.8)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(NeonRedPalette.primary.opacity(0.14))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(NeonRedPalette.primary.opacity(0.75), lineWidth: 0.9))
    }

    // MARK: 3. DEVICE TELEMETRY (LƯỚI 2 CỘT RỘNG RÃI)
    private var deviceGridSection: some View {
        HStack(spacing: 12) {
            telemetryCard(
                icon: "iphone",
                label: "THIẾT BỊ HIỆN TẠI",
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
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(NeonRedPalette.primary.opacity(0.22))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(NeonRedPalette.primary.opacity(0.85), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.55))
                    .tracking(0.7)

                Text(value)
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(.white)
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
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(NeonRedPalette.bright)
                        Text("THỜI HẠN LICENSE")
                            .font(.system(size: 10.5, weight: .black, design: .monospaced))
                            .foregroundColor(.white.opacity(0.8))
                            .tracking(1.4)
                    }

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(isExpired ? Color.gray : NeonRedPalette.primary)
                            .frame(width: 6, height: 6)
                            .shadow(color: isExpired ? .clear : NeonRedPalette.glow, radius: 5)
                        Text(isExpired ? "EXPIRED" : "ACTIVE")
                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                            .foregroundColor(isExpired ? .gray : NeonRedPalette.bright)
                            .tracking(1)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(NeonRedPalette.primary.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().strokeBorder(
                            isExpired ? Color.gray.opacity(0.5) : NeonRedPalette.primary.opacity(0.8),
                            lineWidth: 0.9
                        )
                    )
                }

                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(remainingTime)
                            .font(.system(size: 28, weight: .black, design: .monospaced))
                            .foregroundColor(isExpired ? .gray : .white)
                            .shadow(color: isExpired ? .clear : NeonRedPalette.glow.opacity(0.75), radius: 8)

                        if !authManager.expireDate.isEmpty {
                            Text("Hết hạn: \(authManager.expireDate)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white.opacity(0.55))
                        }
                    }
                    Spacer()
                }

                Divider().background(NeonRedPalette.primary.opacity(0.35))

                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11))
                            .foregroundColor(NeonRedPalette.bright)
                        Text(maskedKeyPreview)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.92))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(NeonRedPalette.primary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(NeonRedPalette.primary.opacity(0.45), lineWidth: 0.9)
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
                                .font(.system(size: 12, weight: .bold))
                            Text(licenseKeyCopied ? "Đã chép" : "Copy Key")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(
                                    licenseKeyCopied
                                    ? NeonRedPalette.primary
                                    : Color(red: 0.14, green: 0.01, blue: 0.03)
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(NeonRedPalette.primary, lineWidth: 1.2)
                        )
                        .shadow(color: NeonRedPalette.glow.opacity(0.45), radius: 6)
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
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(NeonRedPalette.bright)
                Text("CỘNG ĐỒNG & HỖ TRỢ")
                    .font(.system(size: 10.5, weight: .black, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
                    .tracking(1.4)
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
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(
                                    LinearGradient(
                                        colors: [NeonRedPalette.primary, Color(red: 0.72, green: 0.03, blue: 0.14)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .shadow(color: NeonRedPalette.glow.opacity(0.55), radius: 5)

                            Text(link.name)
                                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)

                            Spacer()

                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .black))
                                .foregroundColor(NeonRedPalette.bright)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(NeonRedPalette.primary.opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(NeonRedPalette.primary.opacity(0.65), lineWidth: 1)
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
            Color.black.opacity(0.88).ignoresSafeArea()

            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(NeonRedPalette.primary, lineWidth: 2.2)
                            .frame(width: 84, height: 84)
                            .shadow(color: NeonRedPalette.glow.opacity(0.9), radius: 10)

                        SecureRemoteImage(
                            urlString: authManager.publicAvatarURL,
                            placeholder: Image(systemName: "person.crop.circle.fill")
                        )
                        .frame(width: 74, height: 74)
                        .clipShape(Circle())
                    }

                    Text(store.catalog.brandTitle ?? "Sovereign Solitude")
                        .font(.system(size: 21, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: NeonRedPalette.glow.opacity(0.75), radius: 7)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(NeonRedPalette.primary)
                            .frame(width: 5, height: 5)
                            .shadow(color: NeonRedPalette.glow, radius: 4)
                        Text("THÔNG BÁO HỆ THỐNG")
                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                            .foregroundColor(NeonRedPalette.bright)
                            .tracking(1.8)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(NeonRedPalette.primary.opacity(0.12)))
                    .overlay(Capsule().strokeBorder(NeonRedPalette.primary.opacity(0.65), lineWidth: 0.9))
                }
                .padding(.top, 4)

                ScrollView(.vertical, showsIndicators: false) {
                    Text(noticeMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.94))
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: 150)
                .padding(15)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(NeonRedPalette.primary.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(NeonRedPalette.primary.opacity(0.45), lineWidth: 1)
                        )
                )

                VStack(spacing: 10) {
                    Button {
                        guard !isLocked else { return }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onDismiss()
                    } label: {
                        Text("ĐÃ HIỂU")
                            .font(.system(size: 14.5, weight: .black, design: .rounded))
                            .tracking(1)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(
                                LinearGradient(
                                    colors: [NeonRedPalette.primary, Color(red: 0.76, green: 0.03, blue: 0.14)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: NeonRedPalette.glow.opacity(0.65), radius: 10)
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
                                .font(.system(size: 12, weight: .semibold))
                            Text("ẨN TRONG 1 GIỜ")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .tracking(0.8)
                        }
                        .foregroundColor(.white.opacity(0.88))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Color.black.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(NeonRedPalette.primary.opacity(0.75), lineWidth: 1.1)
                        )
                    }
                    .disabled(isLocked)
                    .buttonStyle(ClassicScaleButtonStyle())
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color(red: 0.06, green: 0.0, blue: 0.01).opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [NeonRedPalette.primary, NeonRedPalette.primary.opacity(0.35), NeonRedPalette.bright],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.4
                            )
                    )
                    .shadow(color: NeonRedPalette.glow.opacity(0.45), radius: 16)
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
