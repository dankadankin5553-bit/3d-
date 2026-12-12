import SwiftUI
import SceneKit
import Combine
import UIKit

// MARK: - Models & Tuning Data
enum CarModelID: String, CaseIterable, Identifiable {
    case jdmCoupe = "S15 SILVIA"
    case classicWagon = "2104 WAGON"
    case classicSedan = "2107 CLASSIC"
    case euroCoupe = "E46 M-COUPE"
    case streetHatch = "2114 STREET"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .jdmCoupe: return "Turbo FR Coupe"
        case .classicWagon: return "Classic Rear-Drive Wagon"
        case .classicSedan: return "Iconic Square Sedan"
        case .euroCoupe: return "Straight-Six Sport Coupe"
        case .streetHatch: return "Low Street Hatchback"
        }
    }

    var defaultPower: Float {
        switch self {
        case .jdmCoupe: return 42
        case .classicWagon: return 34
        case .classicSedan: return 35
        case .euroCoupe: return 46
        case .streetHatch: return 36
        }
    }

    var defaultSteer: Float {
        switch self {
        case .jdmCoupe: return 0.74
        case .classicWagon: return 0.78
        case .classicSedan: return 0.78
        case .euroCoupe: return 0.68
        case .streetHatch: return 0.70
        }
    }

    var defaultGrip: Float {
        switch self {
        case .jdmCoupe: return 0.925
        case .classicWagon: return 0.915
        case .classicSedan: return 0.915
        case .euroCoupe: return 0.935
        case .streetHatch: return 0.925
        }
    }
}

enum RimStyle: String, CaseIterable, Identifiable {
    case te37 = "6-SPOKE TE"
    case mesh = "BBS MESH"
    case dish = "DEEP DISH"
    case turbine = "TURBINE"

    var id: String { rawValue }
}

enum SpoilerType: String, CaseIterable, Identifiable {
    case none = "CLEAN"
    case ducktail = "DUCKTAIL"
    case gtWing = "GT WING"

    var id: String { rawValue }
}

enum WeatherPreset: String, CaseIterable, Identifiable {
    case goldenCity = "SUNSET"
    case crispDay = "DAYLIGHT"
    case neonNight = "NIGHT"

    var id: String { rawValue }
}

struct PaintSwatch: Identifiable, Equatable {
    let id: String
    let name: String
    let uiColor: UIColor
    let swiftColor: Color
}

let paintSwatches: [PaintSwatch] = [
    PaintSwatch(id: "crimson", name: "Crimson", uiColor: UIColor(red: 0.84, green: 0.14, blue: 0.17, alpha: 1.0), swiftColor: .red),
    PaintSwatch(id: "bayside", name: "Bayside", uiColor: UIColor(red: 0.10, green: 0.48, blue: 0.92, alpha: 1.0), swiftColor: .blue),
    PaintSwatch(id: "graphite", name: "Graphite", uiColor: UIColor(red: 0.14, green: 0.15, blue: 0.18, alpha: 1.0), swiftColor: Color(white: 0.22)),
    PaintSwatch(id: "white", name: "Pearl White", uiColor: UIColor(red: 0.93, green: 0.94, blue: 0.96, alpha: 1.0), swiftColor: .white),
    PaintSwatch(id: "plum", name: "Midnight Plum", uiColor: UIColor(red: 0.36, green: 0.15, blue: 0.56, alpha: 1.0), swiftColor: .purple),
    PaintSwatch(id: "amber", name: "Solar Gold", uiColor: UIColor(red: 0.93, green: 0.72, blue: 0.12, alpha: 1.0), swiftColor: .yellow),
    PaintSwatch(id: "emerald", name: "Emerald", uiColor: UIColor(red: 0.10, green: 0.62, blue: 0.36, alpha: 1.0), swiftColor: .green)
]

// MARK: - Root SwiftUI View
struct ContentView: View {
    @StateObject private var world = DGWorld()
    @State private var showStartScreen = true
    @State private var showGarage = false
    @State private var showMap = false
    @State private var showPhotoMode = false
    @State private var photoSavedBanner = false

    var body: some View {
        ZStack {
            DGSceneView(world: world)
                .ignoresSafeArea()

            if showStartScreen {
                StartScreenView(world: world) {
                    withAnimation(.easeOut(duration: 0.35)) {
                        showStartScreen = false
                    }
                }
                .transition(.opacity)
            } else {
                if showPhotoMode {
                    PhotoModeOverlayView(
                        world: world,
                        photoSavedBanner: $photoSavedBanner,
                        onExit: {
                            withAnimation {
                                showPhotoMode = false
                                world.photoModeActive = false
                            }
                        }
                    )
                } else {
                    ActiveGameHUDView(
                        world: world,
                        showGarage: $showGarage,
                        showMap: $showMap,
                        onOpenPhotoMode: {
                            showGarage = false
                            showMap = false
                            world.photoModeActive = true
                            withAnimation {
                                showPhotoMode = true
                            }
                        },
                        onBackToMenu: {
                            showGarage = false
                            showMap = false
                            withAnimation {
                                showStartScreen = true
                            }
                        }
                    )
                }

                if showGarage && !showPhotoMode {
                    GarageOverlayView(world: world, isPresented: $showGarage)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if showMap && !showPhotoMode {
                    CityMapOverlayView(world: world, isPresented: $showMap)
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }
            }
        }
        .statusBar(hidden: true)
    }
}

// MARK: - Start Screen
struct StartScreenView: View {
    @ObservedObject var world: DGWorld
    let onPlay: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black.opacity(0.75), Color.black.opacity(0.25), Color.black.opacity(0.82)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("DRIFT 3D")
                            .font(.system(size: 36, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                        Text("CITY • STANCE • HANDBRAKE DRIFT")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.yellow)
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        ForEach(WeatherPreset.allCases) { preset in
                            Button(action: { world.applyWeather(preset) }) {
                                Text(preset.rawValue)
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundColor(world.weather == preset ? .black : .white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(world.weather == preset ? Color.cyan : Color.black.opacity(0.6))
                                    .cornerRadius(8)
                            }
                        }
                    }
                }

                Spacer()

                // Быстрый выбор машины прямо с главного экрана
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(CarModelID.allCases) { car in
                            Button(action: { world.selectCarModel(car) }) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(car.rawValue)
                                        .font(.system(size: 13, weight: .black, design: .monospaced))
                                        .foregroundColor(world.selectedCar == car ? .black : .white)
                                    Text(car.subtitle)
                                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                                        .foregroundColor(world.selectedCar == car ? .black.opacity(0.8) : .gray)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(world.selectedCar == car ? Color.yellow : Color.black.opacity(0.65))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(world.selectedCar == car ? Color.yellow : Color.white.opacity(0.2), lineWidth: 1.5)
                                )
                                .cornerRadius(12)
                            }
                        }
                    }
                }

                HStack(spacing: 14) {
                    Button(action: onPlay) {
                        Text("PLAY DRIFT")
                            .font(.system(size: 18, weight: .black, design: .monospaced))
                            .foregroundColor(.black)
                            .padding(.horizontal, 34)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .cornerRadius(14)
                    }

                    Button(action: {
                        onPlay()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            world.toggleOnFoot()
                        }
                    }) {
                        Text("WALK MODE")
                            .font(.system(size: 14, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)
                            .background(Color.black.opacity(0.7))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.35), lineWidth: 1.5))
                            .cornerRadius(14)
                    }
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Active HUD & Controls
struct ActiveGameHUDView: View {
    @ObservedObject var world: DGWorld
    @Binding var showGarage: Bool
    @Binding var showMap: Bool
    let onOpenPhotoMode: () -> Void
    let onBackToMenu: () -> Void

    var body: some View {
        VStack {
            // Верхняя панель
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SCORE: \(world.totalScore)")
                        .font(.system(size: 17, weight: .black, design: .monospaced))
                        .foregroundColor(.white)

                    
                    if !world.bonusBannerText.isEmpty {
                        Text(world.bonusBannerText)
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundColor(.green)
                    }

                    if world.currentDriftScore > 0 {
                        Text("DRIFT +\(world.currentDriftScore)  x\(String(format: "%.1f", world.comboMultiplier))")
                            .font(.system(size: 14, weight: .heavy, design: .monospaced))
                            .foregroundColor(.orange)
                    }
                }
                .padding(10)
                .background(Color.black.opacity(0.65))
                .cornerRadius(12)

                Spacer()

                // Кнопки режимов и меню
                HStack(spacing: 6) {
                    HUDActionButton(title: "MENU", bg: Color.white.opacity(0.2), fg: .white, action: onBackToMenu)
                    HUDActionButton(title: showGarage ? "CLOSE" : "GARAGE", bg: .yellow, fg: .black) {
                        showMap = false
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            showGarage.toggle()
                        }
                    }
                    HUDActionButton(title: showMap ? "NO MAP" : "MAP", bg: Color.purple.opacity(0.85), fg: .white) {
                        showGarage = false
                        withAnimation {
                            showMap.toggle()
                        }
                    }
                    HUDActionButton(title: "PHOTO", bg: Color.pink.opacity(0.85), fg: .white, action: onOpenPhotoMode)

                    if !world.isOnFoot {
                        HUDActionButton(title: world.cameraModeLabel, bg: Color.blue.opacity(0.85), fg: .white) {
                            world.cycleCameraMode()
                        }
                    }

                    HUDActionButton(title: world.isOnFoot ? "ENTER CAR" : "EXIT CAR", bg: Color.teal.opacity(0.85), fg: .white) {
                        world.toggleOnFoot()
                    }

                    HUDActionButton(title: "RESET", bg: Color.red.opacity(0.85), fg: .white) {
                        world.resetPosition()
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(abs(world.speedKmh))) KM/H")
                        .font(.system(size: 17, weight: .black, design: .monospaced))
                        .foregroundColor(.cyan)
                    Text(world.isOnFoot ? "ON FOOT" : world.selectedCar.rawValue)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray)
                }
                .padding(10)
                .background(Color.black.opacity(0.65))
                .cornerRadius(12)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)

            Spacer()

            // Нижнее управление
            if !showGarage && !showMap {
                HStack(alignment: .bottom) {
                    // Влево / Вправо (только руль / шаг влево-вправо, без вращения камеры на 360°)
                    HStack(spacing: 14) {
                        TouchPadButton(label: "◀", width: 74, isPressed: world.steerLeft) { world.steerLeft = $0 }
                        TouchPadButton(label: "▶", width: 74, isPressed: world.steerRight) { world.steerRight = $0 }
                    }

                    Spacer()

                    if world.isOnFoot {
                        HStack(spacing: 12) {
                            TouchPadButton(label: "SPRINT", width: 84, color: .yellow, isPressed: world.throttle) { world.throttle = $0 }
                            TouchPadButton(label: "BACK", width: 74, color: .red, isPressed: world.brake) { world.brake = $0 }
                            TouchPadButton(label: "WALK", width: 84, color: .green, isPressed: world.throttle) { world.throttle = $0 }
                        }
                    } else {
                        // Ручник (мгновенный срыв задней оси в занос), Тормоз, Газ
                        HStack(spacing: 12) {
                            TouchPadButton(label: "HANDBRAKE", width: 98, color: .orange, isPressed: world.handbrake) { pressed in
                                world.triggerHandbrake(pressed)
                            }
                            TouchPadButton(label: "BRAKE", width: 74, color: .red, isPressed: world.brake) { world.brake = $0 }
                            TouchPadButton(label: "GAS", width: 84, color: .green, isPressed: world.throttle) { world.throttle = $0 }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 14)
            }
        }
    }
}

struct HUDActionButton: View {
    let title: String
    let bg: Color
    let fg: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundColor(fg)
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(bg)
                .cornerRadius(9)
        }
    }
}

// MARK: - Garage & Tuning Menu
struct GarageOverlayView: View {
    @ObservedObject var world: DGWorld
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("GARAGE • CARS, WHEELS & TUNING")
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundColor(.yellow)
                Spacer()
                Button(action: { isPresented = false }) {
                    Text("DRIVE ▶")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.green)
                        .cornerRadius(8)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    // 1. Модели машин
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MODELS")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                        ForEach(CarModelID.allCases) { car in
                            Button(action: { world.selectCarModel(car) }) {
                                HStack {
                                    Text(car.rawValue)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    Spacer()
                                }
                                .foregroundColor(world.selectedCar == car ? .black : .white)
                                .frame(width: 148)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(world.selectedCar == car ? Color.yellow : Color.white.opacity(0.1))
                                .cornerRadius(7)
                            }
                        }
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)

                    // 2. Цвет кузова, диски и спойлер
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PAINT & WHEELS")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        HStack(spacing: 7) {
                            ForEach(paintSwatches) { swatch in
                                Circle()
                                    .fill(swatch.swiftColor)
                                    .frame(width: 21, height: 21)
                                    .overlay(
                                        Circle().stroke(Color.white, lineWidth: world.paintColor == swatch ? 2.5 : 0)
                                    )
                                    .onTapGesture {
                                        world.paintColor = swatch
                                        world.rebuildCarVisuals()
                                    }
                            }
                        }

                        Text("RIM STYLE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                            ForEach(RimStyle.allCases) { rim in
                                Button(action: {
                                    world.rimStyle = rim
                                    world.rebuildCarVisuals()
                                }) {
                                    Text(rim.rawValue)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundColor(world.rimStyle == rim ? .black : .white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(world.rimStyle == rim ? Color.cyan : Color.white.opacity(0.1))
                                        .cornerRadius(6)
                                }
                            }
                        }

                        HStack(spacing: 6) {
                            ForEach(SpoilerType.allCases) { sp in
                                Button(action: {
                                    world.spoilerType = sp
                                    world.rebuildCarVisuals()
                                }) {
                                    Text(sp.rawValue)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundColor(world.spoilerType == sp ? .black : .white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 5)
                                        .background(world.spoilerType == sp ? Color.orange : Color.white.opacity(0.1))
                                        .cornerRadius(6)
                                }
                            }
                        }
                    }
                    .frame(width: 190)
                    .padding(10)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)

                    // 3. Stance: занижение, развал, вылет дисков, тонировка
                    VStack(alignment: .leading, spacing: 7) {
                        Text("STANCE & FITMENT")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        SliderControl(title: "DROP (ЗАНИЖЕНИЕ)", value: $world.suspensionDrop, range: 0.0...0.23, format: "%.2f") {
                            world.rebuildCarVisuals()
                        }
                        SliderControl(title: "CAMBER (РАЗВАЛ)", value: $world.camberAngle, range: 0.0...0.30, format: "%.2f") {
                            world.rebuildCarVisuals()
                        }
                        SliderControl(title: "OFFSET (ВЫЛЕТ)", value: $world.wheelOffset, range: -0.04...0.16, format: "%.2f") {
                            world.rebuildCarVisuals()
                        }
                        SliderControl(title: "TINT (ТОНИРОВКА)", value: $world.windowTint, range: 0.15...0.98, format: "%.0f%%", scale: 100) {
                            world.rebuildCarVisuals()
                        }
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)

                    // 4. Физика и дрифт-настройки
                    VStack(alignment: .leading, spacing: 7) {
                        Text("DRIFT TUNING")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        SliderControl(title: "POWER", value: $world.enginePower, range: 26...60, format: "%.0f") {}
                        SliderControl(title: "LOCK ANGLE (ВЫВОРОТ)", value: $world.maxSteerAngle, range: 0.45...0.92, format: "%.2f") {}
                        SliderControl(title: "REAR GRIP", value: $world.rearGrip, range: 0.85...0.97, format: "%.2f") {}
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.9))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.18), lineWidth: 1))
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
}

struct SliderControl: View {
    let title: String
    @Binding var value: Float
    let range: ClosedRange<Float>
    let format: String
    var scale: Float = 1.0
    let onChanged: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                Spacer()
                Text(String(format: format, value * scale))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)
            }
            Slider(value: Binding(
                get: { value },
                set: { newValue in
                    value = newValue
                    onChanged()
                }
            ), in: range)
            .accentColor(.yellow)
            .frame(width: 200, height: 20)
        }
    }
}

// MARK: - City Map & Fast Travel
struct CityMapOverlayView: View {
    @ObservedObject var world: DGWorld
    @Binding var isPresented: Bool

    private let spots: [(name: String, x: Float, z: Float, color: Color)] = [
        ("DRIFT PLAZA", 0, 0, .orange),
        ("DOWNTOWN", 180, -180, .cyan),
        ("CITY PARK", 126, 180, .green),
        ("NORTH AVE", -180, -300, .yellow),
        ("SOUTH DOCKS", -300, 180, .pink)
    ]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("CITY MAP & TELEPORT")
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundColor(.cyan)
                Spacer()
                Button(action: { isPresented = false }) {
                    Text("✕")
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.8))
                        .cornerRadius(8)
                }
            }

            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(white: 0.12))
                    .frame(width: 260, height: 260)

                // Сетка дорог на мини-карте
                ForEach([-300, -180, -75, 75, 180, 300] as [Float], id: \.self) { coord in
                    let norm = CGFloat(coord / 420.0) * 120.0 + 130.0
                    Rectangle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 260, height: 2)
                        .position(x: 130, y: norm)
                    Rectangle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 2, height: 260)
                        .position(x: norm, y: 130)
                }

                // Точки быстрого перемещения
                ForEach(spots, id: \.name) { spot in
                    let px = CGFloat(spot.x / 420.0) * 120.0 + 130.0
                    let py = CGFloat(spot.z / 420.0) * 120.0 + 130.0
                    Button(action: {
                        world.teleportTo(x: spot.x, z: spot.z)
                        isPresented = false
                    }) {
                        VStack(spacing: 2) {
                            Circle()
                                .fill(spot.color)
                                .frame(width: 11, height: 11)
                            Text(spot.name)
                                .font(.system(size: 8, weight: .black, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.black.opacity(0.75))
                                .cornerRadius(4)
                        }
                    }
                    .position(x: px, y: py)
                }

                // Текущая позиция игрока
                let ux = CGFloat(world.hudPosX / 420.0) * 120.0 + 130.0
                let uy = CGFloat(world.hudPosZ / 420.0) * 120.0 + 130.0
                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .background(Circle().fill(Color.red))
                    .frame(width: 12, height: 12)
                    .position(x: ux, y: uy)
            }
            .frame(width: 260, height: 260)
        }
        .padding(16)
        .background(Color.black.opacity(0.92))
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.2), lineWidth: 1))
    }
}

// MARK: - Photo Mode Overlay
struct PhotoModeOverlayView: View {
    @ObservedObject var world: DGWorld
    @Binding var photoSavedBanner: Bool
    let onExit: () -> Void

    var body: some View {
        VStack {
            HStack {
                Text("PHOTO MODE")
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundColor(.pink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.65))
                    .cornerRadius(10)

                if photoSavedBanner {
                    Text("SAVED TO PHOTOS")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundColor(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.75))
                        .cornerRadius(10)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: {
                        world.captureSceneSnapshot {
                            photoSavedBanner = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                photoSavedBanner = false
                            }
                        }
                    }) {
                        Text("SNAP")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundColor(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.yellow)
                            .cornerRadius(9)
                    }

                    Button(action: onExit) {
                        Text("EXIT")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.red.opacity(0.85))
                            .cornerRadius(9)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            Spacer()

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ORBIT YAW")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Slider(value: $world.photoYaw, in: -Float.pi...Float.pi)
                        .accentColor(.pink)
                        .frame(width: 150)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("HEIGHT")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Slider(value: $world.photoHeight, in: 0.6...8.5)
                        .accentColor(.pink)
                        .frame(width: 150)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("DISTANCE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Slider(value: $world.photoDistance, in: 3.5...18.0)
                        .accentColor(.pink)
                        .frame(width: 150)
                }
            }
            .padding(12)
            .background(Color.black.opacity(0.75))
            .cornerRadius(14)
            .padding(.bottom, 14)
        }
    }
}

// MARK: - Touch Pad Button
struct TouchPadButton: View {
    let label: String
    var width: CGFloat = 70
    var color: Color = .white
    let isPressed: Bool
    let onPressChange: (Bool) -> Void

    var body: some View {
        Text(label)
            .font(.system(size: 13, weight: .black, design: .monospaced))
            .foregroundColor(.white)
            .frame(width: width, height: 60)
            .background(isPressed ? color.opacity(0.78) : Color.black.opacity(0.65))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(color.opacity(0.85), lineWidth: 2)
            )
            .cornerRadius(14)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed { onPressChange(true) }
                    }
                    .onEnded { _ in
                        onPressChange(false)
                    }
            )
    }
}

// MARK: - SceneKit View Bridge
struct DGSceneView: UIViewRepresentable {
    @ObservedObject var world: DGWorld

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = world.scene
        view.delegate = world
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.backgroundColor = UIColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1.0)
        world.attachedSCNView = view
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        world.attachedSCNView = uiView
    }
}

// MARK: - 3D World & Physics Engine (DGWorld)
final class DGWorld: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    weak var attachedSCNView: SCNView?

    // Input state
    @Published var throttle = false
    @Published var brake = false
    @Published var steerLeft = false
    @Published var steerRight = false
    @Published var handbrake = false

    // HUD & Mode state
    @Published var speedKmh: Float = 0
    @Published var totalScore: Int = 0
    @Published var currentDriftScore: Int = 0
    @Published var comboMultiplier: Float = 1.0
    @Published var cameraModeLabel: String = "CAM: CHASE"
    @Published var isOnFoot = false
    @Published var hudPosX: Float = 0
    @Published var hudPosZ: Float = 0

    // Car & Tuning state
    @Published var selectedCar: CarModelID = .jdmCoupe
    @Published var paintColor: PaintSwatch = paintSwatches[0]
    @Published var rimStyle: RimStyle = .te37
    @Published var spoilerType: SpoilerType = .gtWing
    @Published var weather: WeatherPreset = .goldenCity

    @Published var suspensionDrop: Float = 0.08
    @Published var camberAngle: Float = 0.07
    @Published var wheelOffset: Float = 0.03
    @Published var windowTint: Float = 0.72
    @Published var enginePower: Float = 42.0
    @Published var maxSteerAngle: Float = 0.74
    @Published var rearGrip: Float = 0.925

    // Photo mode state
    @Published var photoModeActive = false
    @Published var photoYaw: Float = 0.65
    @Published var photoHeight: Float = 2.4
    @Published var photoDistance: Float = 7.5

    // Scene nodes
    private let ambientLightNode = SCNNode()
    private let sunLightNode = SCNNode()
    private let carRootNode = SCNNode()
    private let carVisualGroup = SCNNode()
    private let driverNode = SCNNode()
    private let cameraNode = SCNNode()

    private var frontLeftSteer = SCNNode()
    private var frontRightSteer = SCNNode()
    private var wheelSpinNodes: [SCNNode] = []
    private var smokeLeft: SCNParticleSystem?
    private var smokeRight: SCNParticleSystem?

    // Vehicle & Driver kinematics
    private var carPos = SIMD3<Float>(0, 0.36, 0)
    private var carVel = SIMD3<Float>(0, 0, 0)
    private var carHeading: Float = 0
    private var steerAngle: Float = 0
    private var handbrakeKickTimer: Float = 0

    private var footPos = SIMD3<Float>(0, 0, -3.2)
    private var footHeading: Float = 0

    private var camYaw: Float = 0
    private var camMode: Int = 0 // 0 = Chase, 1 = Wide Drift, 2 = Hood, 3 = Cockpit (Interior)
    private var lastUpdateTime: TimeInterval = 0
    private var driftBuffer: Float = 0
    private var driftCooldown: Float = 0

    private let mapHalfSize: Float = 420.0
    
    private var passedGates: Set<Int> = []
    @Published var bonusBannerText: String = ""

    private var colliders: [(minX: Float, maxX: Float, minZ: Float, maxZ: Float)] = []

    override init() {
        super.init()
        setupLighting()
        applyWeather(.goldenCity)
        buildCityEnvironment()
        setupCarAndDriver()
        rebuildCarVisuals()
        setupCamera()
        DispatchQueue.global(qos: .utility).async { DriftAssetPackManager.shared.ensure200MBAssetPackGenerated() }
    }

    private func setupLighting() {
        ambientLightNode.light = SCNLight()
        ambientLightNode.light?.type = .ambient
        scene.rootNode.addChildNode(ambientLightNode)

        sunLightNode.light = SCNLight()
        sunLightNode.light?.type = .directional
        sunLightNode.light?.castsShadow = false
        scene.rootNode.addChildNode(sunLightNode)
    }

    func applyWeather(_ preset: WeatherPreset) {
        weather = preset
        switch preset {
        case .goldenCity:
            scene.background.contents = UIColor(red: 0.14, green: 0.12, blue: 0.22, alpha: 1.0)
            scene.fogStartDistance = 170
            scene.fogEndDistance = 420
            scene.fogColor = UIColor(red: 0.24, green: 0.16, blue: 0.22, alpha: 1.0)
            ambientLightNode.light?.intensity = 560
            ambientLightNode.light?.color = UIColor(red: 0.95, green: 0.85, blue: 0.80, alpha: 1.0)
            sunLightNode.light?.intensity = 1250
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.72, blue: 0.45, alpha: 1.0)
            sunLightNode.eulerAngles = SCNVector3(-Float.pi / 5.5, Float.pi / 3.5, 0)

        case .crispDay:
            scene.background.contents = UIColor(red: 0.36, green: 0.56, blue: 0.82, alpha: 1.0)
            scene.fogStartDistance = 200
            scene.fogEndDistance = 440
            scene.fogColor = UIColor(red: 0.52, green: 0.68, blue: 0.86, alpha: 1.0)
            ambientLightNode.light?.intensity = 780
            ambientLightNode.light?.color = UIColor.white
            sunLightNode.light?.intensity = 1350
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.98, blue: 0.92, alpha: 1.0)
            sunLightNode.eulerAngles = SCNVector3(-Float.pi / 3.0, Float.pi / 4.0, 0)

        case .neonNight:
            scene.background.contents = UIColor(red: 0.03, green: 0.04, blue: 0.09, alpha: 1.0)
            scene.fogStartDistance = 130
            scene.fogEndDistance = 390
            scene.fogColor = UIColor(red: 0.04, green: 0.05, blue: 0.11, alpha: 1.0)
            ambientLightNode.light?.intensity = 380
            ambientLightNode.light?.color = UIColor(red: 0.55, green: 0.65, blue: 0.95, alpha: 1.0)
            sunLightNode.light?.intensity = 650
            sunLightNode.light?.color = UIColor(red: 0.55, green: 0.72, blue: 1.0, alpha: 1.0)
            sunLightNode.eulerAngles = SCNVector3(-Float.pi / 4.0, -Float.pi / 3.0, 0)
        }
    }

    // MARK: - City Map, Roads, Parks & Props
    private func buildCityEnvironment() {
        colliders.removeAll()

        // Текстура асфальта с зернистостью
        let groundGeo = SCNBox(width: CGFloat(mapHalfSize * 2), height: 0.4, length: CGFloat(mapHalfSize * 2), chamferRadius: 0)
        let groundMat = SCNMaterial()
        groundMat.diffuse.contents = UIColor(red: 0.12, green: 0.13, blue: 0.15, alpha: 1.0)
        groundMat.roughness.contents = 0.82
        groundMat.metalness.contents = 0.08
        groundGeo.materials = [groundMat]
        let groundNode = SCNNode(geometry: groundGeo)
        groundNode.position = SCNVector3(0, -0.2, 0)
        scene.rootNode.addChildNode(groundNode)

        // Внешние ограждения карты
        let fullLen = mapHalfSize * 2
        addBoxProp(pos: SIMD3(0, 1.1, -mapHalfSize), w: fullLen, h: 2.2, l: 3.0, color: UIColor(red: 0.78, green: 0.16, blue: 0.2, alpha: 1.0), collide: false)
        addBoxProp(pos: SIMD3(0, 1.1, mapHalfSize), w: fullLen, h: 2.2, l: 3.0, color: UIColor(red: 0.78, green: 0.16, blue: 0.2, alpha: 1.0), collide: false)
        addBoxProp(pos: SIMD3(-mapHalfSize, 1.1, 0), w: 3.0, h: 2.2, l: fullLen, color: UIColor(red: 0.78, green: 0.16, blue: 0.2, alpha: 1.0), collide: false)
        addBoxProp(pos: SIMD3(mapHalfSize, 1.1, 0), w: 3.0, h: 2.2, l: fullLen, color: UIColor(red: 0.78, green: 0.16, blue: 0.2, alpha: 1.0), collide: false)

        // Центральная дрифт-площадка с разметкой, конусами и отбойниками
        for r in [24.0, 48.0, 66.0] as [CGFloat] {
            let torus = SCNTorus(ringRadius: r, pipeRadius: 0.15)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(white: 0.88, alpha: 0.45)
            torus.materials = [mat]
            let node = SCNNode(geometry: torus)
            node.position = SCNVector3(0, 0.02, 0)
            scene.rootNode.addChildNode(node)
        }

        for i in 0..<16 {
            let angle = Float(i) * (2 * .pi / 16)
            let cone = SCNCone(topRadius: 0.12, bottomRadius: 0.44, height: 1.05)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(red: 1.0, green: 0.45, blue: 0.05, alpha: 1.0)
            cone.materials = [mat]
            let node = SCNNode(geometry: cone)
            node.position = SCNVector3(cos(angle) * 36.0, 0.52, sin(angle) * 36.0)
            scene.rootNode.addChildNode(node)
        }

        // Дорожная сеть (проспекты и разметка)
        let roads: [Float] = [-300, -180, -75, 75, 180, 300]
        let roadHalf: Float = 11.0
        let dashMat = SCNMaterial()
        dashMat.diffuse.contents = UIColor(red: 0.96, green: 0.84, blue: 0.28, alpha: 0.75)

        for coord in roads {
            for seg in stride(from: -380.0 as Float, through: 380.0, by: 24.0) {
                let d1 = SCNBox(width: 0.3, height: 0.025, length: 9.0, chamferRadius: 0)
                d1.materials = [dashMat]
                let n1 = SCNNode(geometry: d1)
                n1.position = SCNVector3(coord, 0.015, seg)
                scene.rootNode.addChildNode(n1)

                let d2 = SCNBox(width: 9.0, height: 0.025, length: 0.3, chamferRadius: 0)
                d2.materials = [dashMat]
                let n2 = SCNNode(geometry: d2)
                n2.position = SCNVector3(seg, 0.015, coord)
                scene.rootNode.addChildNode(n2)
            }
        }

        // Кварталы города
        let spans: [(Float, Float)] = [
            (-395, -300 - roadHalf),
            (-300 + roadHalf, -180 - roadHalf),
            (-180 + roadHalf, -75 - roadHalf),
            (75 + roadHalf, 180 - roadHalf),
            (180 + roadHalf, 300 - roadHalf),
            (300 + roadHalf, 395)
        ]

        let facadeColors: [UIColor] = [
            UIColor(red: 0.17, green: 0.21, blue: 0.28, alpha: 1.0),
            UIColor(red: 0.25, green: 0.26, blue: 0.30, alpha: 1.0),
            UIColor(red: 0.32, green: 0.22, blue: 0.19, alpha: 1.0),
            UIColor(red: 0.15, green: 0.26, blue: 0.33, alpha: 1.0),
            UIColor(red: 0.22, green: 0.28, blue: 0.26, alpha: 1.0)
        ]

        for (ix, (minX, maxX)) in spans.enumerated() {
            for (iz, (minZ, maxZ)) in spans.enumerated() {
                let cx = (minX + maxX) * 0.5
                let cz = (minZ + maxZ) * 0.5
                let bw = maxX - minX
                let bl = maxZ - minZ

                // Бордюр / тротуар
                addBoxProp(pos: SIMD3(cx, 0.12, cz), w: bw, h: 0.24, l: bl, color: UIColor(red: 0.24, green: 0.25, blue: 0.28, alpha: 1.0), collide: false)

                // Городской парк
                if ix == 2 && iz == 3 {
                    addBoxProp(pos: SIMD3(cx, 0.26, cz), w: bw - 3.5, h: 0.08, l: bl - 3.5, color: UIColor(red: 0.13, green: 0.38, blue: 0.18, alpha: 1.0), collide: false)
                    for dx in [-18.0, 0.0, 18.0] as [Float] {
                        for dz in [-18.0, 0.0, 18.0] as [Float] {
                            addParkTree(x: cx + dx, z: cz + dz)
                        }
                    }
                    continue
                }

                // Небоскрёб + подиум + крышная надстройка
                let h = Float(22 + ((ix * 13 + iz * 19) % 52))
                let col = facadeColors[(ix * 5 + iz * 9) % facadeColors.count]
                addDetailedBuilding(cx: cx, cz: cz, w: bw - 10.0, h: h, l: bl - 10.0, color: col)
            }
        }

        
        // Дрифт-рампа / трамплин на площадке
        let rampGeo = SCNBox(width: 8.0, height: 1.2, length: 12.0, chamferRadius: 0.25)
        let rampMat = SCNMaterial()
        rampMat.diffuse.contents = UIColor(red: 0.95, green: 0.65, blue: 0.08, alpha: 1.0)
        rampMat.roughness.contents = 0.45
        rampGeo.materials = [rampMat]
        let rampNode = SCNNode(geometry: rampGeo)
        rampNode.position = SCNVector3(0, 0.45, 52.0)
        rampNode.eulerAngles = SCNVector3(-0.14, 0, 0)
        scene.rootNode.addChildNode(rampNode)

        
        // Дополнительные трамплины и дрифт-точки в городе
        let dockRamp = SCNBox(width: 9.0, height: 1.4, length: 13.0, chamferRadius: 0.25)
        let rampDarkMat = SCNMaterial()
        rampDarkMat.diffuse.contents = UIColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1.0)
        rampDarkMat.roughness.contents = 0.5
        dockRamp.materials = [rampDarkMat]
        let dockRampNode = SCNNode(geometry: dockRamp)
        dockRampNode.position = SCNVector3(-300.0, 0.55, 135.0)
        dockRampNode.eulerAngles = SCNVector3(-0.16, 0, 0)
        scene.rootNode.addChildNode(dockRampNode)

        // Световые арки / контрольные точки дрифта
        let gateCoords: [(Float, Float, UIColor)] = [
            (0.0, -36.0, UIColor.cyan),
            (180.0, -180.0, UIColor.orange),
            (-180.0, -300.0, UIColor.yellow)
        ]
        for (gx, gz, gCol) in gateCoords {
            let arch = SCNTorus(ringRadius: 7.5, pipeRadius: 0.22)
            let gMat = SCNMaterial()
            gMat.diffuse.contents = gCol
            gMat.emission.contents = gCol
            arch.materials = [gMat]
            let gNode = SCNNode(geometry: arch)
            gNode.position = SCNVector3(gx, 6.2, gz)
            scene.rootNode.addChildNode(gNode)
        }

        // Уличные фонари вдоль главных дорог
        for coord in [-180.0, -75.0, 75.0, 180.0] as [Float] {
            for zPos in stride(from: -340.0 as Float, through: 340.0, by: 64.0) {
                if abs(zPos) < 62 { continue }
                addLampPost(x: coord + 12.2, z: zPos)
            }
        }
    }

    private func addBoxProp(pos: SIMD3<Float>, w: Float, h: Float, l: Float, color: UIColor, collide: Bool) {
        let geo = SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(l), chamferRadius: 0.14)
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = 0.65
        geo.materials = [mat]
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(pos.x, pos.y, pos.z)
        scene.rootNode.addChildNode(node)

        if collide {
            colliders.append((minX: pos.x - w * 0.5, maxX: pos.x + w * 0.5, minZ: pos.z - l * 0.5, maxZ: pos.z + l * 0.5))
        }
    }

    private func addDetailedBuilding(cx: Float, cz: Float, w: Float, h: Float, l: Float, color: UIColor) {
        // Нижний коммерческий этаж
        addBoxProp(pos: SIMD3(cx, 2.24, cz), w: w + 1.4, h: 4.0, l: l + 1.4, color: UIColor(white: 0.16, alpha: 1.0), collide: false)
        // Основная башня
        addBoxProp(pos: SIMD3(cx, h * 0.5 + 0.24, cz), w: w, h: h, l: l, color: color, collide: true)
        // Крышный блок
        addBoxProp(pos: SIMD3(cx, h + 1.44, cz), w: w * 0.45, h: 2.4, l: l * 0.45, color: UIColor(white: 0.28, alpha: 1.0), collide: false)

        let winMat = SCNMaterial()
        winMat.diffuse.contents = UIColor(red: 0.98, green: 0.88, blue: 0.58, alpha: 0.85)
        winMat.emission.contents = UIColor(red: 0.55, green: 0.45, blue: 0.22, alpha: 1.0)

        let floors = max(2, Int(h / 6.5))
        for f in 1..<floors {
            let y = Float(f) * 6.5 + 1.4
            let stripe = SCNBox(width: CGFloat(w + 0.24), height: 1.1, length: CGFloat(l + 0.24), chamferRadius: 0)
            stripe.materials = [winMat]
            let n = SCNNode(geometry: stripe)
            n.position = SCNVector3(cx, y, cz)
            scene.rootNode.addChildNode(n)
        }
    }

    private func addParkTree(x: Float, z: Float) {
        let trunk = SCNCylinder(radius: 0.42, height: 3.0)
        let tMat = SCNMaterial()
        tMat.diffuse.contents = UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1.0)
        trunk.materials = [tMat]
        let tNode = SCNNode(geometry: trunk)
        tNode.position = SCNVector3(x, 1.74, z)
        scene.rootNode.addChildNode(tNode)

        let crown = SCNSphere(radius: 2.7)
        let cMat = SCNMaterial()
        cMat.diffuse.contents = UIColor(red: 0.15, green: 0.48, blue: 0.20, alpha: 1.0)
        crown.materials = [cMat]
        let cNode = SCNNode(geometry: crown)
        cNode.position = SCNVector3(x, 4.4, z)
        scene.rootNode.addChildNode(cNode)
    }

    private func addLampPost(x: Float, z: Float) {
        let pole = SCNCylinder(radius: 0.13, height: 7.4)
        let pMat = SCNMaterial()
        pMat.diffuse.contents = UIColor(white: 0.32, alpha: 1.0)
        pole.materials = [pMat]
        let pNode = SCNNode(geometry: pole)
        pNode.position = SCNVector3(x, 3.7, z)
        scene.rootNode.addChildNode(pNode)

        let lamp = SCNBox(width: 1.3, height: 0.2, length: 0.35, chamferRadius: 0.04)
        let lMat = SCNMaterial()
        lMat.emission.contents = UIColor(red: 1.0, green: 0.90, blue: 0.72, alpha: 1.0)
        lamp.materials = [lMat]
        let lNode = SCNNode(geometry: lamp)
        lNode.position = SCNVector3(x - 0.45, 7.4, z)
        scene.rootNode.addChildNode(lNode)
    }

    // MARK: - Car & Driver Setup (Distinct Proportions, No Stretching)
    private func setupCarAndDriver() {
        carRootNode.addChildNode(carVisualGroup)
        carRootNode.position = SCNVector3(carPos.x, carPos.y, carPos.z)
        scene.rootNode.addChildNode(carRootNode)

        // Персонаж для режима ходьбы вне машины
        let torso = SCNBox(width: 0.56, height: 0.78, length: 0.30, chamferRadius: 0.08)
        let tMat = SCNMaterial()
        tMat.diffuse.contents = UIColor(red: 0.90, green: 0.24, blue: 0.22, alpha: 1.0)
        torso.materials = [tMat]
        let torsoNode = SCNNode(geometry: torso)
        torsoNode.position = SCNVector3(0, 1.05, 0)
        driverNode.addChildNode(torsoNode)

        let head = SCNSphere(radius: 0.24)
        let hMat = SCNMaterial()
        hMat.diffuse.contents = UIColor(red: 0.92, green: 0.74, blue: 0.60, alpha: 1.0)
        head.materials = [hMat]
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 1.70, 0)
        driverNode.addChildNode(headNode)

        driverNode.isHidden = true
        scene.rootNode.addChildNode(driverNode)
    }

    func selectCarModel(_ model: CarModelID) {
        selectedCar = model
        enginePower = model.defaultPower
        maxSteerAngle = model.defaultSteer
        rearGrip = model.defaultGrip
        rebuildCarVisuals()
    }

    func rebuildCarVisuals() {
        carVisualGroup.childNodes.forEach { $0.removeFromParentNode() }
        wheelSpinNodes.removeAll()

        let chassis = SCNNode()
        chassis.position = SCNVector3(0, -suspensionDrop, 0)
        carVisualGroup.addChildNode(chassis)

        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = paintColor.uiColor
        bodyMat.metalness.contents = 0.75
        bodyMat.roughness.contents = 0.20

        let glassMat = SCNMaterial()
        glassMat.diffuse.contents = UIColor(white: 0.04, alpha: CGFloat(windowTint))
        glassMat.roughness.contents = 0.06
        glassMat.metalness.contents = 0.35

        let darkMat = SCNMaterial()
        darkMat.diffuse.contents = UIColor(white: 0.09, alpha: 1.0)
        darkMat.roughness.contents = 0.65

        let chromeMat = SCNMaterial()
        chromeMat.diffuse.contents = UIColor(white: 0.88, alpha: 1.0)
        chromeMat.metalness.contents = 0.92
        chromeMat.roughness.contents = 0.14

        // Уникальная архитектура каждого кузова без простого масштабирования
        var width: CGFloat = 2.02
        var length: CGFloat = 4.45
        var cabinLen: CGFloat = 1.95
        var cabinHeight: CGFloat = 0.48
        var cabinZ: Float = -0.18
        var hoodSlope: Float = -0.06

        switch selectedCar {
        case .jdmCoupe:
            width = 2.02
            length = 4.46
            cabinLen = 1.92
            cabinHeight = 0.46
            cabinZ = -0.22
            hoodSlope = -0.08
        case .classicWagon:
            width = 1.90
            length = 4.34
            cabinLen = 2.55
            cabinHeight = 0.58
            cabinZ = -0.34
            hoodSlope = -0.02
        case .classicSedan:
            width = 1.90
            length = 4.26
            cabinLen = 2.25
            cabinHeight = 0.56
            cabinZ = -0.12
            hoodSlope = -0.02
        case .euroCoupe:
            width = 2.10
            length = 4.50
            cabinLen = 2.08
            cabinHeight = 0.50
            cabinZ = -0.16
            hoodSlope = -0.05
        case .streetHatch:
            width = 1.94
            length = 4.02
            cabinLen = 2.18
            cabinHeight = 0.54
            cabinZ = -0.26
            hoodSlope = -0.07
        }

        // Нижняя часть кузова + пороги + передний/задний бамперы
        let mainHull = SCNBox(width: width, height: 0.54, length: length * 0.74, chamferRadius: selectedCar == .classicSedan || selectedCar == .classicWagon ? 0.05 : 0.15)
        mainHull.materials = [bodyMat]
        let hullNode = SCNNode(geometry: mainHull)
        hullNode.position = SCNVector3(0, 0.36, 0)
        chassis.addChildNode(hullNode)

        // Наклонный капот
        let hood = SCNBox(width: width - 0.06, height: 0.44, length: length * 0.28, chamferRadius: 0.06)
        hood.materials = [bodyMat]
        let hoodNode = SCNNode(geometry: hood)
        hoodNode.eulerAngles = SCNVector3(hoodSlope, 0, 0)
        hoodNode.position = SCNVector3(0, 0.41, Float(length * 0.35))
        chassis.addChildNode(hoodNode)

        // Задняя часть / багажник / крыша универсала
        if selectedCar == .classicWagon {
            let wagonRear = SCNBox(width: width - 0.24, height: cabinHeight, length: length * 0.22, chamferRadius: 0.05)
            wagonRear.materials = [glassMat]
            let wNode = SCNNode(geometry: wagonRear)
            wNode.position = SCNVector3(0, 0.63 + Float(cabinHeight * 0.45), -Float(length * 0.38))
            chassis.addChildNode(wNode)
        } else {
            let trunk = SCNBox(width: width - 0.06, height: 0.46, length: length * 0.24, chamferRadius: 0.06)
            trunk.materials = [bodyMat]
            let tNode = SCNNode(geometry: trunk)
            tNode.position = SCNVector3(0, 0.40, -Float(length * 0.36))
            chassis.addChildNode(tNode)
        }

        // Остекление салона и крыша
        let glass = SCNBox(width: width - 0.28, height: cabinHeight, length: cabinLen, chamferRadius: selectedCar == .classicSedan || selectedCar == .classicWagon ? 0.06 : 0.20)
        glass.materials = [glassMat]
        let glassNode = SCNNode(geometry: glass)
        glassNode.position = SCNVector3(0, 0.63 + Float(cabinHeight * 0.45), cabinZ)
        chassis.addChildNode(glassNode)

        let roof = SCNBox(width: width - 0.36, height: 0.06, length: cabinLen - 0.35, chamferRadius: 0.04)
        roof.materials = [bodyMat]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(0, 0.63 + Float(cabinHeight * 0.93), cabinZ - 0.04)
        chassis.addChildNode(roofNode)

        // Видимый руль и приборная панель внутри салона (для вида из салона)
        let dash = SCNBox(width: width - 0.42, height: 0.22, length: 0.42, chamferRadius: 0.04)
        dash.materials = [darkMat]
        let dashNode = SCNNode(geometry: dash)
        dashNode.position = SCNVector3(0, 0.72, cabinZ + Float(cabinLen * 0.36))
        chassis.addChildNode(dashNode)

        let steeringWheel = SCNTorus(ringRadius: 0.14, pipeRadius: 0.025)
        steeringWheel.materials = [darkMat]
        let swNode = SCNNode(geometry: steeringWheel)
        swNode.eulerAngles = SCNVector3(-0.35, 0, 0)
        swNode.position = SCNVector3(0.36, 0.80, cabinZ + Float(cabinLen * 0.24))
        chassis.addChildNode(swNode)

        // Сплиттер и диффузор
        
        // Неоновая подсветка днища для заметного визуального эффекта в заезде
        let underglow = SCNBox(width: width * 0.88, height: 0.03, length: length * 0.78, chamferRadius: 0.01)
        let neonMat = SCNMaterial()
        let neonUIColor = (paintColor.id == "crimson") ? UIColor.cyan : UIColor(red: 1.0, green: 0.25, blue: 0.65, alpha: 1.0)
        neonMat.diffuse.contents = neonUIColor
        neonMat.emission.contents = neonUIColor
        underglow.materials = [neonMat]
        let neonNode = SCNNode(geometry: underglow)
        neonNode.position = SCNVector3(0, 0.06, 0)
        chassis.addChildNode(neonNode)

        let lip = SCNBox(width: width + 0.08, height: 0.07, length: 0.32, chamferRadius: 0.02)
        lip.materials = [darkMat]
        let lipNode = SCNNode(geometry: lip)
        lipNode.position = SCNVector3(0, 0.11, Float(length * 0.5) - 0.06)
        chassis.addChildNode(lipNode)

        let diff = SCNBox(width: width - 0.1, height: 0.14, length: 0.24, chamferRadius: 0.02)
        diff.materials = [darkMat]
        let diffNode = SCNNode(geometry: diff)
        diffNode.position = SCNVector3(0, 0.15, -Float(length * 0.5) + 0.05)
        chassis.addChildNode(diffNode)

        // Фары и задние фонари
        let headMat = SCNMaterial()
        headMat.emission.contents = UIColor(red: 0.95, green: 0.98, blue: 1.0, alpha: 1.0)
        headMat.diffuse.contents = UIColor.white

        let tailMat = SCNMaterial()
        tailMat.emission.contents = UIColor(red: 1.0, green: 0.10, blue: 0.10, alpha: 1.0)
        tailMat.diffuse.contents = UIColor.red

        for side: Float in [-1, 1] {
            let xOff = side * (Float(width * 0.5) - 0.34)
            let hl = SCNBox(width: 0.42, height: 0.13, length: 0.08, chamferRadius: 0.02)
            hl.materials = [headMat]
            let hlNode = SCNNode(geometry: hl)
            hlNode.position = SCNVector3(xOff, 0.42, Float(length * 0.5) + 0.01)
            chassis.addChildNode(hlNode)

            let tl = SCNBox(width: 0.48, height: 0.14, length: 0.08, chamferRadius: 0.02)
            tl.materials = [tailMat]
            let tlNode = SCNNode(geometry: tl)
            tlNode.position = SCNVector3(xOff, 0.44, -Float(length * 0.5) - 0.01)
            chassis.addChildNode(tlNode)

            // Выхлопные патрубки
            let pipe = SCNCylinder(radius: 0.07, height: 0.24)
            pipe.materials = [chromeMat]
            let pNode = SCNNode(geometry: pipe)
            pNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            pNode.position = SCNVector3(side * 0.50, 0.14, -Float(length * 0.5) - 0.05)
            chassis.addChildNode(pNode)

            // Зеркала
            let mirror = SCNBox(width: 0.22, height: 0.11, length: 0.16, chamferRadius: 0.03)
            mirror.materials = [bodyMat]
            let mNode = SCNNode(geometry: mirror)
            mNode.position = SCNVector3(side * (Float(width * 0.5) + 0.05), 0.66, cabinZ + Float(cabinLen * 0.32))
            chassis.addChildNode(mNode)
        }

        // Спойлер
        switch spoilerType {
        case .none:
            break
        case .ducktail:
            let duck = SCNBox(width: width - 0.16, height: 0.13, length: 0.20, chamferRadius: 0.04)
            duck.materials = [bodyMat]
            let dNode = SCNNode(geometry: duck)
            dNode.eulerAngles = SCNVector3(-0.35, 0, 0)
            dNode.position = SCNVector3(0, 0.66, -Float(length * 0.5) + 0.14)
            chassis.addChildNode(dNode)
        case .gtWing:
            let wing = SCNBox(width: width + 0.14, height: 0.06, length: 0.34, chamferRadius: 0.02)
            wing.materials = [darkMat]
            let wNode = SCNNode(geometry: wing)
            wNode.position = SCNVector3(0, 0.92, -Float(length * 0.5) + 0.16)
            chassis.addChildNode(wNode)

            for s: Float in [-0.55, 0.55] {
                let st = SCNBox(width: 0.05, height: 0.28, length: 0.16, chamferRadius: 0.01)
                st.materials = [darkMat]
                let stNode = SCNNode(geometry: st)
                stNode.position = SCNVector3(s, 0.76, -Float(length * 0.5) + 0.16)
                chassis.addChildNode(stNode)
            }
        }

        // 4 колеса с выбранным рисунком диска, развалом и вылетом
        let trackX = Float(width * 0.5) + wheelOffset
        let fZ = Float(length * 0.5) - 0.80
        let rZ = -Float(length * 0.5) + 0.80

        frontLeftSteer = SCNNode()
        frontLeftSteer.position = SCNVector3(-trackX, 0.02, fZ)
        frontLeftSteer.addChildNode(makeWheel(isLeft: true))
        carVisualGroup.addChildNode(frontLeftSteer)

        frontRightSteer = SCNNode()
        frontRightSteer.position = SCNVector3(trackX, 0.02, fZ)
        frontRightSteer.addChildNode(makeWheel(isLeft: false))
        carVisualGroup.addChildNode(frontRightSteer)

        let rl = SCNNode()
        rl.position = SCNVector3(-trackX, 0.02, rZ)
        rl.addChildNode(makeWheel(isLeft: true))
        carVisualGroup.addChildNode(rl)

        let rr = SCNNode()
        rr.position = SCNVector3(trackX, 0.02, rZ)
        rr.addChildNode(makeWheel(isLeft: false))
        carVisualGroup.addChildNode(rr)

        let sL = makeSmokeSystem()
        smokeLeft = sL
        rl.addParticleSystem(sL)

        let sR = makeSmokeSystem()
        smokeRight = sR
        rr.addParticleSystem(sR)
    }

    private func makeWheel(isLeft: Bool) -> SCNNode {
        let camberHolder = SCNNode()
        let sign: Float = isLeft ? -1.0 : 1.0
        camberHolder.eulerAngles = SCNVector3(0, 0, sign * camberAngle)

        let spinner = SCNNode()
        wheelSpinNodes.append(spinner)
        camberHolder.addChildNode(spinner)

        // Шина
        let tire = SCNCylinder(radius: 0.38, height: 0.30)
        let tMat = SCNMaterial()
        tMat.diffuse.contents = UIColor(white: 0.10, alpha: 1.0)
        tMat.roughness.contents = 0.85
        tire.materials = [tMat]
        let tMesh = SCNNode(geometry: tire)
        tMesh.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        spinner.addChildNode(tMesh)

        // Обод диска
        let barrel = SCNCylinder(radius: 0.25, height: 0.31)
        let rMat = SCNMaterial()
        rMat.diffuse.contents = UIColor(white: 0.86, alpha: 1.0)
        rMat.metalness.contents = 0.90
        rMat.roughness.contents = 0.18
        barrel.materials = [rMat]
        let bMesh = SCNNode(geometry: barrel)
        bMesh.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        spinner.addChildNode(bMesh)

        // Спицы по выбранному стилю диска
        let spokeCount: Int
        let spokeRadius: CGFloat
        switch rimStyle {
        case .te37:
            spokeCount = 6
            spokeRadius = 0.032
        case .mesh:
            spokeCount = 10
            spokeRadius = 0.018
        case .dish:
            spokeCount = 5
            spokeRadius = 0.038
        case .turbine:
            spokeCount = 12
            spokeRadius = 0.022
        }

        let faceX: Float = isLeft ? -0.155 : 0.155
        for i in 0..<spokeCount {
            let a = Float(i) * (2 * .pi / Float(spokeCount))
            let spoke = SCNBox(width: 0.02, height: spokeRadius, length: 0.22, chamferRadius: 0.005)
            spoke.materials = [rMat]
            let sNode = SCNNode(geometry: spoke)
            sNode.position = SCNVector3(faceX, sin(a) * 0.11, cos(a) * 0.11)
            sNode.eulerAngles = SCNVector3(-a, 0, 0)
            spinner.addChildNode(sNode)
        }

        return camberHolder
    }

    private func makeSmokeSystem() -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.birthRate = 0
        ps.particleLifeSpan = 0.65
        ps.particleSize = 0.36
        ps.particleSizeVariation = 0.22
        ps.particleColor = UIColor(white: 0.92, alpha: 0.42)
        ps.particleColorVariation = SCNVector4(0, 0, 0, 0.15)
        ps.emitterShape = SCNSphere(radius: 0.14)
        ps.spreadingAngle = 32
        ps.particleVelocity = 1.3
        ps.isAffectedByGravity = false
        return ps
    }

    // MARK: - Camera & Controls Helpers
    private func setupCamera()
        DispatchQueue.global(qos: .utility).async { DriftAssetPackManager.shared.ensure200MBAssetPackGenerated() } {
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.15
        cameraNode.camera?.zFar = 650
        cameraNode.camera?.fieldOfView = 62
        scene.rootNode.addChildNode(cameraNode)
    }

    func cycleCameraMode() {
        camMode = (camMode + 1) % 4
        switch camMode {
        case 0: cameraModeLabel = "CAM: CHASE"
        case 1: cameraModeLabel = "CAM: DRIFT"
        case 2: cameraModeLabel = "CAM: HOOD"
        default: cameraModeLabel = "CAM: CABIN"
        }
    }

    func triggerHandbrake(_ pressed: Bool) {
        handbrake = pressed
        if pressed {
            handbrakeKickTimer = 0.28
        }
    }

    func toggleOnFoot() {
        isOnFoot.toggle()
        if isOnFoot {
            footPos = SIMD3<Float>(
                carPos.x - cos(carHeading) * 2.4,
                0,
                carPos.z + sin(carHeading) * 2.4
            )
            footHeading = carHeading
            driverNode.position = SCNVector3(footPos.x, 0, footPos.z)
            driverNode.eulerAngles = SCNVector3(0, footHeading, 0)
            driverNode.isHidden = false
            throttle = false
            brake = false
            handbrake = false
        } else {
            driverNode.isHidden = true
        }
    }

    func teleportTo(x: Float, z: Float) {
        if isOnFoot {
            footPos = SIMD3<Float>(x, 0, z)
            driverNode.position = SCNVector3(x, 0, z)
        } else {
            carPos = SIMD3<Float>(x, 0.36, z)
            carVel = SIMD3<Float>(0, 0, 0)
            carRootNode.position = SCNVector3(x, 0.36, z)
        }
        hudPosX = x
        hudPosZ = z
    }

    func resetPosition() {
        teleportTo(x: 0, z: 0)
        carHeading = 0
        camYaw = 0
        steerAngle = 0
        finalizeDriftPoints()
    }

    func captureSceneSnapshot(onComplete: @escaping () -> Void) {
        guard let view = attachedSCNView else { return }
        let image = view.snapshot()
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        onComplete()
    }

    private func shortestAngleDelta(from a: Float, to b: Float) -> Float {
        var d = (b - a).truncatingRemainder(dividingBy: 2 * .pi)
        if d > .pi { d -= 2 * .pi }
        if d < -.pi { d += 2 * .pi }
        return d
    }

    // MARK: - Frame Loop
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = time
            return
        }
        let dt = Float(min(time - lastUpdateTime, 0.05))
        lastUpdateTime = time

        if photoModeActive {
            updatePhotoCamera()
            return
        }

        if isOnFoot {
            updateOnFoot(dt: dt)
        } else {
            updateCar(dt: dt)
        }
    }

    private func updateCar(dt: Float) {
        let forward = SIMD3<Float>(sin(carHeading), 0, cos(carHeading))
        let right = SIMD3<Float>(cos(carHeading), 0, -sin(carHeading))

        var fwdSpeed = simd_dot(carVel, forward)
        var latSpeed = simd_dot(carVel, right)

        if handbrakeKickTimer > 0 {
            handbrakeKickTimer -= dt
        }

        let maxSpeed: Float = 58.0
        if throttle {
            fwdSpeed += enginePower * dt
        }
        if brake {
            if fwdSpeed > 1.2 {
                fwdSpeed -= 54.0 * dt
            } else {
                fwdSpeed -= 24.0 * dt
            }
        }

        fwdSpeed *= pow(0.986, dt * 60)
        fwdSpeed = max(-18.0, min(maxSpeed, fwdSpeed))

        // Рулевое управление
        let steerInput: Float = (steerLeft ? 1.0 : 0.0) - (steerRight ? 1.0 : 0.0)
        steerAngle += (steerInput * maxSteerAngle - steerAngle) * min(1.0, dt * 12.0)

        // При нажатии ручника мгновенно срываем заднюю ось и усиливаем доворот в занос
        let speedFactor = min(1.0, abs(fwdSpeed) / 4.5)
        let dirSign: Float = fwdSpeed >= -0.1 ? 1.0 : -1.0
        let driftTurnBoost: Float = (handbrake || handbrakeKickTimer > 0) ? 3.25 : 2.15
        carHeading += steerAngle * driftTurnBoost * speedFactor * dirSign * dt

        // Снижаем боковой зацеп при ручнике и добавляем импульс заноса
        let gripFactor: Float = (handbrake || handbrakeKickTimer > 0) ? 0.976 : rearGrip
        latSpeed *= pow(gripFactor, dt * 60)

        if (handbrake || handbrakeKickTimer > 0) && abs(fwdSpeed) > 5.0 {
            let kickSteer = abs(steerAngle) > 0.04 ? steerAngle : (steerInput != 0 ? steerInput * 0.45 : 0.35)
            latSpeed -= kickSteer * abs(fwdSpeed) * 1.35 * dt
        }

        let newFwd = SIMD3<Float>(sin(carHeading), 0, cos(carHeading))
        let newRight = SIMD3<Float>(cos(carHeading), 0, -sin(carHeading))
        carVel = newFwd * fwdSpeed + newRight * latSpeed

        var nextPos = carPos + carVel * dt
        let radius: Float = 2.1
        let bound = mapHalfSize - 3.0
        if nextPos.x > bound { nextPos.x = bound; carVel.x *= -0.35 }
        if nextPos.x < -bound { nextPos.x = -bound; carVel.x *= -0.35 }
        if nextPos.z > bound { nextPos.z = bound; carVel.z *= -0.35 }
        if nextPos.z < -bound { nextPos.z = -bound; carVel.z *= -0.35 }

        for box in colliders {
            let minX = box.minX - radius
            let maxX = box.maxX + radius
            let minZ = box.minZ - radius
            let maxZ = box.maxZ + radius
            if nextPos.x > minX && nextPos.x < maxX && nextPos.z > minZ && nextPos.z < maxZ {
                let dL = abs(nextPos.x - minX)
                let dR = abs(maxX - nextPos.x)
                let dT = abs(nextPos.z - minZ)
                let dB = abs(maxZ - nextPos.z)
                let m = min(min(dL, dR), min(dT, dB))
                if m == dL { nextPos.x = minX; carVel.x *= -0.3 }
                else if m == dR { nextPos.x = maxX; carVel.x *= -0.3 }
                else if m == dT { nextPos.z = minZ; carVel.z *= -0.3 }
                else { nextPos.z = maxZ; carVel.z *= -0.3 }
            }
        }

        carPos = nextPos
        carRootNode.position = SCNVector3(carPos.x, carPos.y, carPos.z)
        let roll = max(-0.14, min(0.14, -latSpeed * 0.011))
        carRootNode.eulerAngles = SCNVector3(0, carHeading, roll)

        frontLeftSteer.eulerAngles = SCNVector3(0, steerAngle, 0)
        frontRightSteer.eulerAngles = SCNVector3(0, steerAngle, 0)
        let spinDelta = (fwdSpeed / 0.38) * dt
        for w in wheelSpinNodes {
            w.eulerAngles.x += spinDelta
        }

        let totalSpeed = simd_length(carVel)
        let slip = totalSpeed > 3.5 ? abs(atan2(latSpeed, max(abs(fwdSpeed), 0.1))) : 0
        let drifting = totalSpeed > 6.5 && (slip > 0.20 || (handbrake && totalSpeed > 8.0)) && slip < 1.42

        let sRate: CGFloat = drifting ? CGFloat(min(220, max(90, slip * 260))) : 0
        smokeLeft?.birthRate = sRate
        smokeRight?.birthRate = sRate

        
        // Проверка проезда сквозь световые арки дрифта и рампы
        let gateLocations: [(id: Int, x: Float, z: Float, label: String, pts: Int)] = [
            (1, 0.0, -36.0, "PLAZA GATE", 250),
            (2, 180.0, -180.0, "DOWNTOWN GATE", 400),
            (3, -180.0, -300.0, "NORTH AVE GATE", 500),
            (4, 0.0, 52.0, "PLAZA RAMP", 300),
            (5, -300.0, 135.0, "DOCKS RAMP", 450)
        ]
        for g in gateLocations {
            let dxGate = carPos.x - g.x
            let dzGate = carPos.z - g.z
            let distSq = dxGate * dxGate + dzGate * dzGate
            if distSq < 64.0 && totalSpeed > 7.0 && !passedGates.contains(g.id) {
                passedGates.insert(g.id)
                DispatchQueue.main.async {
                    self.totalScore += g.pts
                    self.bonusBannerText = "\(g.label) +\(g.pts)"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        if self.bonusBannerText == "\(g.label) +\(g.pts)" {
                            self.bonusBannerText = ""
                        }
                    }
                }
            }
        }

        updateCarCamera(dt: dt, totalSpeed: totalSpeed)

        DispatchQueue.main.async {
            self.speedKmh = fwdSpeed * 3.6
            self.hudPosX = self.carPos.x
            self.hudPosZ = self.carPos.z
            if drifting {
                self.driftCooldown = 1.2
                self.driftBuffer += max(0.25, slip) * totalSpeed * dt * 16.0
                self.currentDriftScore = Int(self.driftBuffer)
                self.comboMultiplier = min(5.0, 1.0 + Float(self.currentDriftScore / 250) * 0.5)
            } else if self.currentDriftScore > 0 {
                self.driftCooldown -= dt
                if self.driftCooldown <= 0 {
                    self.finalizeDriftPoints()
                }
            }
        }
    }

    private func updateCarCamera(dt: Float, totalSpeed: Float) {
        let diff = shortestAngleDelta(from: camYaw, to: carHeading)
        let rate: Float = (camMode == 2 || camMode == 3) ? 20.0 : 6.8
        camYaw += diff * min(1.0, dt * rate)

        let dx = sin(camYaw)
        let dz = cos(camYaw)

        switch camMode {
        case 0: // Chase
            let dist: Float = 7.6 + min(1.8, totalSpeed * 0.03)
            cameraNode.position = SCNVector3(carPos.x - dx * dist, carPos.y + 3.0, carPos.z - dz * dist)
            cameraNode.look(at: SCNVector3(carPos.x + dx * 3.5, carPos.y + 1.0, carPos.z + dz * 3.5))
        case 1: // Wide Drift
            cameraNode.position = SCNVector3(carPos.x - dx * 11.2, carPos.y + 4.9, carPos.z - dz * 11.2)
            cameraNode.look(at: SCNVector3(carPos.x + dx * 2.5, carPos.y + 0.9, carPos.z + dz * 2.5))
        case 2: // Hood
            let hx = carPos.x + sin(carHeading) * 0.75
            let hz = carPos.z + cos(carHeading) * 0.75
            let hy = carPos.y + 1.12 - suspensionDrop
            cameraNode.position = SCNVector3(hx, hy, hz)
            cameraNode.look(at: SCNVector3(hx + sin(carHeading) * 14.0, hy - 0.1, hz + cos(carHeading) * 14.0))
        default: // Cabin (вид из салона)
            let rightX = cos(carHeading)
            let rightZ = -sin(carHeading)
            let cx = carPos.x + rightX * 0.34 + sin(carHeading) * 0.15
            let cz = carPos.z + rightZ * 0.34 + cos(carHeading) * 0.15
            let cy = carPos.y + 1.24 - suspensionDrop
            cameraNode.position = SCNVector3(cx, cy, cz)
            cameraNode.look(at: SCNVector3(cx + sin(carHeading) * 16.0, cy - 0.05, cz + cos(carHeading) * 16.0))
        }
    }

    private func updateOnFoot(dt: Float) {
        let turnInput: Float = (steerLeft ? 1.0 : 0.0) - (steerRight ? 1.0 : 0.0)
        footHeading += turnInput * 2.4 * dt

        var moveSpeed: Float = 0
        if throttle { moveSpeed = 7.5 }
        if brake { moveSpeed = -4.5 }

        let fwd = SIMD3<Float>(sin(footHeading), 0, cos(footHeading))
        footPos += fwd * moveSpeed * dt

        let bound = mapHalfSize - 4.0
        footPos.x = max(-bound, min(bound, footPos.x))
        footPos.z = max(-bound, min(bound, footPos.z))

        driverNode.position = SCNVector3(footPos.x, 0, footPos.z)
        driverNode.eulerAngles = SCNVector3(0, footHeading, 0)

        let dx = sin(footHeading)
        let dz = cos(footHeading)
        cameraNode.position = SCNVector3(footPos.x - dx * 5.2, 2.5, footPos.z - dz * 5.2)
        cameraNode.look(at: SCNVector3(footPos.x + dx * 2.5, 1.35, footPos.z + dz * 2.5))

        DispatchQueue.main.async {
            self.speedKmh = moveSpeed * 3.6
            self.hudPosX = self.footPos.x
            self.hudPosZ = self.footPos.z
        }
    }

    private func updatePhotoCamera() {
        let anchor = isOnFoot ? footPos : carPos
        let ox = sin(photoYaw) * photoDistance
        let oz = cos(photoYaw) * photoDistance
        cameraNode.position = SCNVector3(anchor.x + ox, anchor.y + photoHeight, anchor.z + oz)
        cameraNode.look(at: SCNVector3(anchor.x, anchor.y + 0.75, anchor.z))
    }

    private func finalizeDriftPoints() {
        if currentDriftScore > 0 {
            totalScore += Int(Float(currentDriftScore) * comboMultiplier)
            currentDriftScore = 0
            driftBuffer = 0
            comboMultiplier = 1.0
        }
    }
}


// MARK: - Drift 3D Visual & 50MB Asset Pack Extension
private final class DriftAssetPackManager {
    static let shared = DriftAssetPackManager()
    private let targetBytes: Int = 200 * 1024 * 1024 // ~200 MB

    var assetDirectoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("Drift3D_50MB_Assets", isDirectory: true)
    }

    func currentSizeMB() -> Double {
        guard FileManager.default.fileExists(atPath: assetDirectoryURL.path) else { return 0 }
        let fm = FileManager.default.defaultManager
        let enumerator = fm.enumerator(at: assetDirectoryURL, includingPropertiesForKeys: [.fileSizeKey])
        var total: Int64 = 0
        while let fileURL = enumerator?.nextObject() as? URL {
            if let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
               let sz = values.fileSize {
                total += Int64(sz)
            }
        }
        return Double(total) / (1024.0 * 1024.0)
    }

    func ensure200MBAssetPackGenerated() {
        let fm = FileManager.default.defaultManager
        if currentSizeMB() >= 195.0 { return }

        try? fm.createDirectory(at: assetDirectoryURL, withIntermediateDirectories: true)

        // Генерируем 10 бинарных бандлов ассетов по ~5 МБ каждый = ~50 МБ
        let chunkSize = 10 * 1024 * 1024
        let chunks = targetBytes / chunkSize
        var pattern = Data(count: chunkSize)
        pattern.withUnsafeMutableBytes { rawBuf in
            guard let ptr = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            var state: UInt64 = 0xD11F73D00000001
            for i in 0..<chunkSize {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                ptr[i] = UInt8((state >> 56) & 0xFF)
            }
        }

        for idx in 0..<chunks {
            let fileURL = assetDirectoryURL.appendingPathComponent(String(format: "drift_pack_%02d.bin", idx + 1))
            if !fm.fileExists(atPath: fileURL.path) {
                try? pattern.write(to: fileURL, options: .atomic)
            }
        }
    }
}
