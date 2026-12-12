import SwiftUI
import SceneKit
import Combine

// MARK: - Car Models & Tuning Data
enum CarArchetype: String, CaseIterable, Identifiable {
    case coupe = "JDM COUPE"
    case classicSedan = "CLASSIC SEDAN"
    case germanCoupe = "EURO M-COUPE"

    var id: String { rawValue }
}

enum SpoilerStyle: String, CaseIterable, Identifiable {
    case none = "NO WING"
    case ducktail = "DUCKTAIL"
    case gtWing = "GT WING"

    var id: String { rawValue }
}

struct CarColorOption: Identifiable, Equatable {
    let id: String
    let name: String
    let uiColor: UIColor
    let swiftColor: Color
}

let availableColors: [CarColorOption] = [
    CarColorOption(id: "blue", name: "Bayside Blue", uiColor: UIColor(red: 0.10, green: 0.48, blue: 0.92, alpha: 1.0), swiftColor: .blue),
    CarColorOption(id: "red", name: "Crimson Red", uiColor: UIColor(red: 0.85, green: 0.14, blue: 0.18, alpha: 1.0), swiftColor: .red),
    CarColorOption(id: "black", name: "Obsidian Black", uiColor: UIColor(red: 0.11, green: 0.11, blue: 0.13, alpha: 1.0), swiftColor: Color(white: 0.18)),
    CarColorOption(id: "white", name: "Championship White", uiColor: UIColor(red: 0.92, green: 0.93, blue: 0.95, alpha: 1.0), swiftColor: .white),
    CarColorOption(id: "purple", name: "Midnight Purple", uiColor: UIColor(red: 0.36, green: 0.14, blue: 0.58, alpha: 1.0), swiftColor: .purple),
    CarColorOption(id: "yellow", name: "Sunburst Yellow", uiColor: UIColor(red: 0.94, green: 0.74, blue: 0.12, alpha: 1.0), swiftColor: .yellow)
]

// MARK: - SwiftUI Entry View
struct ContentView: View {
    @StateObject private var world = DGWorld()
    @State private var showGarage = false

    var body: some View {
        ZStack {
            DGSceneView(world: world)
                .ignoresSafeArea()

            // Верхний HUD
            VStack {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SCORE: \(world.totalScore)")
                            .font(.system(size: 18, weight: .black, design: .monospaced))
                            .foregroundColor(.white)

                        if world.currentDriftScore > 0 {
                            Text("DRIFT +\(world.currentDriftScore)  x\(String(format: "%.1f", world.comboMultiplier))")
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(10)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(12)

                    Spacer()

                    HStack(spacing: 8) {
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showGarage.toggle()
                            }
                        }) {
                            Text(showGarage ? "CLOSE" : "GARAGE")
                                .font(.system(size: 13, weight: .black, design: .monospaced))
                                .foregroundColor(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.yellow)
                                .cornerRadius(10)
                        }

                        Button(action: { world.toggleCameraMode() }) {
                            Text(world.cameraModeLabel)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.75))
                                .cornerRadius(10)
                        }

                        Button(action: { world.resetCar() }) {
                            Text("RESET")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(10)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(Int(abs(world.speedKmh))) KM/H")
                            .font(.system(size: 18, weight: .black, design: .monospaced))
                            .foregroundColor(.cyan)
                        Text(world.selectedCar.rawValue)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                    .padding(10)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                Spacer()

                // Нижнее управление (без кнопки DRIFT — занос идёт с ручника)
                if !showGarage {
                    HStack(alignment: .bottom) {
                        // Руль (Влево / Вправо)
                        HStack(spacing: 14) {
                            ControlPadButton(label: "◀", width: 74, isPressed: world.steerLeft) { pressed in
                                world.steerLeft = pressed
                            }
                            ControlPadButton(label: "▶", width: 74, isPressed: world.steerRight) { pressed in
                                world.steerRight = pressed
                            }
                        }

                        Spacer()

                        // Ручник (занос), Тормоз, Газ
                        HStack(spacing: 12) {
                            ControlPadButton(label: "HANDBRAKE", width: 96, color: .orange, isPressed: world.handbrake) { pressed in
                                world.handbrake = pressed
                            }
                            ControlPadButton(label: "BRAKE", width: 74, color: .red, isPressed: world.brake) { pressed in
                                world.brake = pressed
                            }
                            ControlPadButton(label: "GAS", width: 84, color: .green, isPressed: world.throttle) { pressed in
                                world.throttle = pressed
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            }

            // Панель гаража и тюнинга
            if showGarage {
                GarageOverlayView(world: world, isPresented: $showGarage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .statusBar(hidden: true)
    }
}

// MARK: - Garage & Tuning Overlay
struct GarageOverlayView: View {
    @ObservedObject var world: DGWorld
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("GARAGE & STANCE TUNING")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundColor(.yellow)
                Spacer()
                Button(action: { isPresented = false }) {
                    Text("DRIVE ▶")
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.green)
                        .cornerRadius(8)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    // 1. Выбор кузова и цвета
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CAR MODEL")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(CarArchetype.allCases) { car in
                            Button(action: { world.selectCar(car) }) {
                                Text(car.rawValue)
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(world.selectedCar == car ? .black : .white)
                                    .frame(width: 145, alignment: .leading)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(world.selectedCar == car ? Color.yellow : Color.white.opacity(0.12))
                                    .cornerRadius(8)
                            }
                        }

                        Text("PAINT")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .padding(.top, 2)

                        HStack(spacing: 8) {
                            ForEach(availableColors) { option in
                                Circle()
                                    .fill(option.swiftColor)
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Circle().stroke(Color.white, lineWidth: world.selectedColor == option ? 2.5 : 0)
                                    )
                                    .onTapGesture {
                                        world.setPaintColor(option)
                                    }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(12)

                    // 2. Стайлинг и подвеска (Stance)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("STANCE & VISUALS")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        TuningSliderRow(title: "DROP (ЗАНИЖЕНИЕ)", value: $world.rideHeightDrop, range: 0.0...0.22, format: "%.2f") {
                            world.rebuildCarVisuals()
                        }

                        TuningSliderRow(title: "CAMBER (РАЗВАЛ)", value: $world.wheelCamber, range: 0.0...0.28, format: "%.2f") {
                            world.rebuildCarVisuals()
                        }

                        TuningSliderRow(title: "TINT (ТОНИРОВКА)", value: $world.windowTint, range: 0.2...0.98, format: "%.0f%%", multiplier: 100) {
                            world.rebuildCarVisuals()
                        }

                        HStack(spacing: 6) {
                            ForEach(SpoilerStyle.allCases) { style in
                                Button(action: {
                                    world.spoilerStyle = style
                                    world.rebuildCarVisuals()
                                }) {
                                    Text(style.rawValue)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundColor(world.spoilerStyle == style ? .black : .white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(world.spoilerStyle == style ? Color.cyan : Color.white.opacity(0.12))
                                        .cornerRadius(6)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(12)

                    // 3. Настройка физики и выворота
                    VStack(alignment: .leading, spacing: 8) {
                        Text("HANDLING & DRIFT SETUP")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)

                        TuningSliderRow(title: "POWER (МОЩНОСТЬ)", value: $world.enginePowerSetting, range: 24.0...56.0, format: "%.0f") {}

                        TuningSliderRow(title: "STEER ANGLE (ВЫВОРОТ)", value: $world.maxSteerSetting, range: 0.40...0.85, format: "%.2f") {}

                        TuningSliderRow(title: "REAR GRIP (ЗАЦЕП)", value: $world.rearGripSetting, range: 0.86...0.97, format: "%.2f") {}
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(12)
                }
            }
        }
        .padding(14)
        .background(Color.black.opacity(0.88))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
}

struct TuningSliderRow: View {
    let title: String
    @Binding var value: Float
    let range: ClosedRange<Float>
    let format: String
    var multiplier: Float = 1.0
    let onChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                Spacer()
                Text(String(format: format, value * multiplier))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)
            }
            Slider(value: Binding(
                get: { value },
                set: { newVal in
                    value = newVal
                    onChange()
                }
            ), in: range)
            .accentColor(.yellow)
            .frame(width: 210, height: 22)
        }
    }
}

// MARK: - Кнопка управления с поддержкой удержания
struct ControlPadButton: View {
    let label: String
    var width: CGFloat = 68
    var color: Color = .white
    let isPressed: Bool
    let onPressChange: (Bool) -> Void

    var body: some View {
        Text(label)
            .font(.system(size: 14, weight: .black, design: .monospaced))
            .foregroundColor(.white)
            .frame(width: width, height: 62)
            .background(isPressed ? color.opacity(0.75) : Color.black.opacity(0.6))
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

// MARK: - SceneKit Bridge
struct DGSceneView: UIViewRepresentable {
    @ObservedObject var world: DGWorld

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = world.scene
        view.delegate = world
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling2X
        view.allowsCameraControl = false // Отключаем ручное вращение камеры, чтобы не сбивалась
        view.backgroundColor = UIColor(red: 0.06, green: 0.08, blue: 0.13, alpha: 1.0)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}

// MARK: - 3D World & Drift Physics (DGWorld)
final class DGWorld: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene()

    // Управление
    @Published var throttle = false
    @Published var brake = false
    @Published var steerLeft = false
    @Published var steerRight = false
    @Published var handbrake = false

    // Телеметрия и очки
    @Published var speedKmh: Float = 0
    @Published var totalScore: Int = 0
    @Published var currentDriftScore: Int = 0
    @Published var comboMultiplier: Float = 1.0
    @Published var cameraModeLabel: String = "CAM: CHASE"

    // Тюнинг и выбор авто
    @Published var selectedCar: CarArchetype = .coupe
    @Published var selectedColor: CarColorOption = availableColors[0]
    @Published var rideHeightDrop: Float = 0.08
    @Published var wheelCamber: Float = 0.06
    @Published var windowTint: Float = 0.75
    @Published var spoilerStyle: SpoilerStyle = .gtWing
    @Published var enginePowerSetting: Float = 38.0
    @Published var maxSteerSetting: Float = 0.65
    @Published var rearGripSetting: Float = 0.92

    // Узлы сцены
    private let carRootNode = SCNNode()
    private let carBodyContainer = SCNNode()
    private let cameraNode = SCNNode()
    private var frontLeftSteerNode = SCNNode()
    private var frontRightSteerNode = SCNNode()
    private var wheelSpinNodes: [SCNNode] = []
    private var driftSmokeLeft: SCNParticleSystem?
    private var driftSmokeRight: SCNParticleSystem?

    // Физика и камера
    private var carPosition = SIMD3<Float>(0, 0.36, 0)
    private var velocity = SIMD3<Float>(0, 0, 0)
    private var heading: Float = 0
    private var cameraYaw: Float = 0
    private var cameraMode: Int = 0 // 0 = Chase, 1 = Far Drift, 2 = Hood
    private var steerAngle: Float = 0
    private var lastUpdateTime: TimeInterval = 0
    private var driftBuffer: Float = 0
    private var driftCooldown: Float = 0

    // Размеры города и препятствия (AABB)
    private let mapHalfSize: Float = 420.0
    private var buildingColliders: [(minX: Float, maxX: Float, minZ: Float, maxZ: Float)] = []

    override init() {
        super.init()
        setupEnvironment()
        setupCityMap()
        setupCarNode()
        rebuildCarVisuals()
        setupCamera()
    }

    private func setupEnvironment() {
        scene.fogStartDistance = 160
        scene.fogEndDistance = 420
        scene.fogColor = UIColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 1.0)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 520
        ambient.light?.color = UIColor(white: 0.88, alpha: 1.0)
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1150
        sun.light?.color = UIColor(red: 1.0, green: 0.94, blue: 0.85, alpha: 1.0)
        sun.light?.castsShadow = false
        sun.eulerAngles = SCNVector3(-Float.pi / 3.2, Float.pi / 4.5, 0)
        scene.rootNode.addChildNode(sun)
    }

    // MARK: - Большая городская карта + Дрифт-площадка
    private func setupCityMap() {
        buildingColliders.removeAll()

        // Основная земля (асфальт)
        let groundGeo = SCNBox(width: CGFloat(mapHalfSize * 2), height: 0.4, length: CGFloat(mapHalfSize * 2), chamferRadius: 0)
        let groundMat = SCNMaterial()
        groundMat.diffuse.contents = UIColor(red: 0.13, green: 0.14, blue: 0.16, alpha: 1.0)
        groundMat.roughness.contents = 0.88
        groundGeo.materials = [groundMat]
        let groundNode = SCNNode(geometry: groundGeo)
        groundNode.position = SCNVector3(0, -0.2, 0)
        scene.rootNode.addChildNode(groundNode)

        // Внешний периметр карты
        let wallH: Float = 2.2
        let fullLen = mapHalfSize * 2
        let borderWalls: [(SIMD3<Float>, Float, Float)] = [
            (SIMD3(0, wallH / 2, -mapHalfSize), fullLen, 3.0),
            (SIMD3(0, wallH / 2, mapHalfSize), fullLen, 3.0),
            (SIMD3(-mapHalfSize, wallH / 2, 0), 3.0, fullLen),
            (SIMD3(mapHalfSize, wallH / 2, 0), 3.0, fullLen)
        ]
        for (pos, w, l) in borderWalls {
            addStaticBox(pos: pos, width: w, height: wallH, length: l, color: UIColor(red: 0.75, green: 0.16, blue: 0.2, alpha: 1.0), addCollider: false)
        }

        // 1. Центральная дрифт-площадка (вокруг 0,0) с кольцами и конусами
        for radius in [26.0, 52.0] as [CGFloat] {
            let ring = SCNTorus(ringRadius: radius, pipeRadius: 0.16)
            let ringMat = SCNMaterial()
            ringMat.diffuse.contents = UIColor(white: 0.85, alpha: 0.45)
            ring.materials = [ringMat]
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(0, 0.02, 0)
            scene.rootNode.addChildNode(ringNode)
        }

        for i in 0..<12 {
            let a = Float(i) * (2 * .pi / 12)
            let cone = SCNCone(topRadius: 0.12, bottomRadius: 0.42, height: 1.0)
            let coneMat = SCNMaterial()
            coneMat.diffuse.contents = UIColor.orange
            cone.materials = [coneMat]
            let node = SCNNode(geometry: cone)
            node.position = SCNVector3(cos(a) * 39.0, 0.5, sin(a) * 39.0)
            scene.rootNode.addChildNode(node)
        }

        // 2. Сетка городских дорог и кварталов
        let roadCoords: [Float] = [-300, -180, -75, 75, 180, 300]
        let roadWidth: Float = 22.0

        // Дорожная разметка (осевые линии)
        let stripeMat = SCNMaterial()
        stripeMat.diffuse.contents = UIColor(red: 0.95, green: 0.82, blue: 0.25, alpha: 0.7)

        for coord in roadCoords {
            // Продольные полосы
            let lineZ = SCNBox(width: 0.35, height: 0.03, length: CGFloat(mapHalfSize * 1.9), chamferRadius: 0)
            lineZ.materials = [stripeMat]
            let nodeZ = SCNNode(geometry: lineZ)
            nodeZ.position = SCNVector3(coord, 0.015, 0)
            scene.rootNode.addChildNode(nodeZ)

            // Поперечные полосы
            let lineX = SCNBox(width: CGFloat(mapHalfSize * 1.9), height: 0.03, length: 0.35, chamferRadius: 0)
            lineX.materials = [stripeMat]
            let nodeX = SCNNode(geometry: lineX)
            nodeX.position = SCNVector3(0, 0.015, coord)
            scene.rootNode.addChildNode(nodeX)
        }

        // 3. Городские кварталы (тротуары, небоскрёбы, жилые дома, парковая зона, промзона)
        let blockIntervals: [(Float, Float)] = [
            (-390, -300 - roadWidth / 2),
            (-300 + roadWidth / 2, -180 - roadWidth / 2),
            (-180 + roadWidth / 2, -75 - roadWidth / 2),
            (75 + roadWidth / 2, 180 - roadWidth / 2),
            (180 + roadWidth / 2, 300 - roadWidth / 2),
            (300 + roadWidth / 2, 390)
        ]

        let buildingPalettes: [UIColor] = [
            UIColor(red: 0.18, green: 0.22, blue: 0.29, alpha: 1.0),
            UIColor(red: 0.24, green: 0.25, blue: 0.28, alpha: 1.0),
            UIColor(red: 0.30, green: 0.22, blue: 0.20, alpha: 1.0),
            UIColor(red: 0.15, green: 0.25, blue: 0.32, alpha: 1.0)
        ]

        for (ix, (minX, maxX)) in blockIntervals.enumerated() {
            for (iz, (minZ, maxZ)) in blockIntervals.enumerated() {
                let cx = (minX + maxX) * 0.5
                let cz = (minZ + maxZ) * 0.5
                let bw = maxX - minX
                let bl = maxZ - minZ

                // Тротуар-основание квартала
                addStaticBox(
                    pos: SIMD3(cx, 0.12, cz),
                    width: bw,
                    height: 0.24,
                    length: bl,
                    color: UIColor(red: 0.23, green: 0.24, blue: 0.26, alpha: 1.0),
                    addCollider: false
                )

                // Один из кварталов сделаем зелёным городским парком
                if ix == 2 && iz == 3 {
                    addStaticBox(
                        pos: SIMD3(cx, 0.26, cz),
                        width: bw - 4,
                        height: 0.08,
                        length: bl - 4,
                        color: UIColor(red: 0.14, green: 0.36, blue: 0.18, alpha: 1.0),
                        addCollider: false
                    )
                    // Деревья в парке
                    for dx in [-18.0, 0.0, 18.0] as [Float] {
                        for dz in [-18.0, 0.0, 18.0] as [Float] {
                            addTree(x: cx + dx, z: cz + dz)
                        }
                    }
                    continue
                }

                // Небоскрёб или комплекс зданий в квартале
                let seed = (ix * 7 + iz * 13) % 4
                let height = Float(24 + ((ix * 11 + iz * 17) % 48))
                let bWidth = bw - 10.0
                let bLength = bl - 10.0
                let color = buildingPalettes[seed]

                addBuildingWithWindows(
                    cx: cx,
                    cz: cz,
                    width: bWidth,
                    height: height,
                    length: bLength,
                    baseColor: color
                )
            }
        }

        // Уличные фонари вдоль главных проспектов
        for coord in [-180.0, -75.0, 75.0, 180.0] as [Float] {
            for step in stride(from: -340.0 as Float, through: 340.0, by: 68.0) {
                if abs(step) < 65 { continue }
                addStreetLamp(x: coord + 12.2, z: step)
            }
        }
    }

    private func addStaticBox(pos: SIMD3<Float>, width: Float, height: Float, length: Float, color: UIColor, addCollider: Bool) {
        let geo = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(length), chamferRadius: 0.15)
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        geo.materials = [mat]
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(pos.x, pos.y, pos.z)
        scene.rootNode.addChildNode(node)

        if addCollider {
            buildingColliders.append((
                minX: pos.x - width * 0.5,
                maxX: pos.x + width * 0.5,
                minZ: pos.z - length * 0.5,
                maxZ: pos.z + length * 0.5
            ))
        }
    }

    private func addBuildingWithWindows(cx: Float, cz: Float, width: Float, height: Float, length: Float, baseColor: UIColor) {
        addStaticBox(pos: SIMD3(cx, height * 0.5 + 0.24, cz), width: width, height: height, length: length, color: baseColor, addCollider: true)

        // Светящиеся горизонтальные полосы окон для объёма города
        let windowMat = SCNMaterial()
        windowMat.diffuse.contents = UIColor(red: 0.95, green: 0.88, blue: 0.62, alpha: 0.85)
        windowMat.emission.contents = UIColor(red: 0.45, green: 0.40, blue: 0.22, alpha: 1.0)

        let floors = Int(height / 7.0)
        for f in 1..<floors {
            let y = Float(f) * 7.0 + 1.5
            let band = SCNBox(width: CGFloat(width + 0.25), height: 1.3, length: CGFloat(length + 0.25), chamferRadius: 0)
            band.materials = [windowMat]
            let bandNode = SCNNode(geometry: band)
            bandNode.position = SCNVector3(cx, y, cz)
            scene.rootNode.addChildNode(bandNode)
        }
    }

    private func addTree(x: Float, z: Float) {
        let trunk = SCNCylinder(radius: 0.45, height: 3.2)
        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.35, green: 0.22, blue: 0.12, alpha: 1.0)
        trunk.materials = [trunkMat]
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position = SCNVector3(x, 1.8, z)
        scene.rootNode.addChildNode(trunkNode)

        let crown = SCNSphere(radius: 2.8)
        let crownMat = SCNMaterial()
        crownMat.diffuse.contents = UIColor(red: 0.16, green: 0.45, blue: 0.20, alpha: 1.0)
        crown.materials = [crownMat]
        let crownNode = SCNNode(geometry: crown)
        crownNode.position = SCNVector3(x, 4.6, z)
        scene.rootNode.addChildNode(crownNode)
    }

    private func addStreetLamp(x: Float, z: Float) {
        let pole = SCNCylinder(radius: 0.14, height: 7.5)
        let poleMat = SCNMaterial()
        poleMat.diffuse.contents = UIColor(white: 0.35, alpha: 1.0)
        pole.materials = [poleMat]
        let poleNode = SCNNode(geometry: pole)
        poleNode.position = SCNVector3(x, 3.75, z)
        scene.rootNode.addChildNode(poleNode)

        let bulb = SCNBox(width: 1.4, height: 0.2, length: 0.4, chamferRadius: 0.05)
        let bulbMat = SCNMaterial()
        bulbMat.emission.contents = UIColor(red: 1.0, green: 0.9, blue: 0.7, alpha: 1.0)
        bulb.materials = [bulbMat]
        let bulbNode = SCNNode(geometry: bulb)
        bulbNode.position = SCNVector3(x - 0.5, 7.5, z)
        scene.rootNode.addChildNode(bulbNode)
    }

    // MARK: - Детализированные 3D-модели машин с тюнингом
    private func setupCarNode() {
        carRootNode.addChildNode(carBodyContainer)
        carRootNode.position = SCNVector3(carPosition.x, carPosition.y, carPosition.z)
        scene.rootNode.addChildNode(carRootNode)
    }

    func selectCar(_ car: CarArchetype) {
        selectedCar = car
        switch car {
        case .coupe:
            enginePowerSetting = 38.0
            maxSteerSetting = 0.68
            rearGripSetting = 0.915
        case .classicSedan:
            enginePowerSetting = 34.0
            maxSteerSetting = 0.74
            rearGripSetting = 0.905
        case .germanCoupe:
            enginePowerSetting = 44.0
            maxSteerSetting = 0.62
            rearGripSetting = 0.930
        }
        rebuildCarVisuals()
    }

    func setPaintColor(_ option: CarColorOption) {
        selectedColor = option
        rebuildCarVisuals()
    }

    func rebuildCarVisuals() {
        carBodyContainer.childNodes.forEach { $0.removeFromParentNode() }
        wheelSpinNodes.removeAll()

        let sprungNode = SCNNode()
        // Занижение подвески опускает кузов относительно осей колёс
        sprungNode.position = SCNVector3(0, -rideHeightDrop, 0)
        carBodyContainer.addChildNode(sprungNode)

        let paintMat = SCNMaterial()
        paintMat.diffuse.contents = selectedColor.uiColor
        paintMat.metalness.contents = 0.7
        paintMat.roughness.contents = 0.22

        let glassMat = SCNMaterial()
        glassMat.diffuse.contents = UIColor(white: 0.05, alpha: CGFloat(windowTint))
        glassMat.roughness.contents = 0.08
        glassMat.metalness.contents = 0.3

        let trimMat = SCNMaterial()
        trimMat.diffuse.contents = UIColor(white: 0.1, alpha: 1.0)
        trimMat.roughness.contents = 0.6

        let chromeMat = SCNMaterial()
        chromeMat.diffuse.contents = UIColor(white: 0.85, alpha: 1.0)
        chromeMat.metalness.contents = 0.9
        chromeMat.roughness.contents = 0.15

        // Геометрия зависит от выбранного кузова
        let bodyWidth: CGFloat
        let bodyLength: CGFloat
        let cabinLength: CGFloat
        let cabinZOffset: Float
        let cabinHeight: CGFloat

        switch selectedCar {
        case .coupe: // Спортивное JDM-купе (Silvia / Skyline стиль)
            bodyWidth = 2.04
            bodyLength = 4.45
            cabinLength = 2.05
            cabinZOffset = -0.18
            cabinHeight = 0.50
        case .classicSedan: // Классический квадратный седан (ВАЗ / JDM классика)
            bodyWidth = 1.92
            bodyLength = 4.30
            cabinLength = 2.35
            cabinZOffset = -0.10
            cabinHeight = 0.58
        case .germanCoupe: // Широкое немецкое купе (BMW M-стиль)
            bodyWidth = 2.12
            bodyLength = 4.50
            cabinLength = 2.15
            cabinZOffset = -0.15
            cabinHeight = 0.52
        }

        // Нижняя ванна кузова + пороги + расширение арок
        let lowerBody = SCNBox(width: bodyWidth, height: 0.56, length: bodyLength, chamferRadius: selectedCar == .classicSedan ? 0.06 : 0.16)
        lowerBody.materials = [paintMat]
        let lowerNode = SCNNode(geometry: lowerBody)
        lowerNode.position = SCNVector3(0, 0.36, 0)
        sprungNode.addChildNode(lowerNode)

        // Передний сплиттер и задний диффузор
        let splitter = SCNBox(width: bodyWidth + 0.08, height: 0.08, length: 0.35, chamferRadius: 0.02)
        splitter.materials = [trimMat]
        let splitterNode = SCNNode(geometry: splitter)
        splitterNode.position = SCNVector3(0, 0.11, Float(bodyLength * 0.5) - 0.05)
        sprungNode.addChildNode(splitterNode)

        let diffuser = SCNBox(width: bodyWidth - 0.1, height: 0.16, length: 0.25, chamferRadius: 0.02)
        diffuser.materials = [trimMat]
        let diffuserNode = SCNNode(geometry: diffuser)
        diffuserNode.position = SCNVector3(0, 0.16, -Float(bodyLength * 0.5) + 0.04)
        sprungNode.addChildNode(diffuserNode)

        // Кабина / крыша / остекление
        let cabin = SCNBox(width: bodyWidth - 0.32, height: cabinHeight, length: cabinLength, chamferRadius: selectedCar == .classicSedan ? 0.08 : 0.22)
        cabin.materials = [glassMat]
        let cabinNode = SCNNode(geometry: cabin)
        cabinNode.position = SCNVector3(0, 0.64 + Float(cabinHeight * 0.45), cabinZOffset)
        sprungNode.addChildNode(cabinNode)

        // Панель крыши в цвет кузова
        let roof = SCNBox(width: bodyWidth - 0.42, height: 0.06, length: cabinLength - 0.45, chamferRadius: 0.04)
        roof.materials = [paintMat]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(0, 0.64 + Float(cabinHeight * 0.92), cabinZOffset - 0.05)
        sprungNode.addChildNode(roofNode)

        // Боковые зеркала
        for side: Float in [-1, 1] {
            let mirror = SCNBox(width: 0.22, height: 0.12, length: 0.16, chamferRadius: 0.03)
            mirror.materials = [paintMat]
            let mNode = SCNNode(geometry: mirror)
            mNode.position = SCNVector3(side * (Float(bodyWidth * 0.5) + 0.06), 0.66, 0.55)
            sprungNode.addChildNode(mNode)
        }

        // Решётка радиатора и передние фары
        let grille = SCNBox(width: selectedCar == .germanCoupe ? 0.85 : 1.05, height: 0.22, length: 0.08, chamferRadius: 0.02)
        grille.materials = [trimMat]
        let grilleNode = SCNNode(geometry: grille)
        grilleNode.position = SCNVector3(0, 0.36, Float(bodyLength * 0.5) + 0.01)
        sprungNode.addChildNode(grilleNode)

        let headMat = SCNMaterial()
        headMat.emission.contents = UIColor(red: 0.9, green: 0.96, blue: 1.0, alpha: 1.0)
        headMat.diffuse.contents = UIColor.white
        for side: Float in [-1, 1] {
            let headlight = SCNBox(width: 0.44, height: 0.14, length: 0.08, chamferRadius: 0.02)
            headlight.materials = [headMat]
            let hNode = SCNNode(geometry: headlight)
            hNode.position = SCNVector3(side * (Float(bodyWidth * 0.5) - 0.34), 0.42, Float(bodyLength * 0.5) + 0.01)
            sprungNode.addChildNode(hNode)
        }

        // Задние фонари и двойной выхлоп
        let tailMat = SCNMaterial()
        tailMat.emission.contents = UIColor(red: 0.95, green: 0.12, blue: 0.12, alpha: 1.0)
        tailMat.diffuse.contents = UIColor.red
        for side: Float in [-1, 1] {
            let taillight = SCNBox(width: 0.52, height: 0.15, length: 0.08, chamferRadius: 0.02)
            taillight.materials = [tailMat]
            let tNode = SCNNode(geometry: taillight)
            tNode.position = SCNVector3(side * (Float(bodyWidth * 0.5) - 0.36), 0.45, -Float(bodyLength * 0.5) - 0.01)
            sprungNode.addChildNode(tNode)

            let pipe = SCNCylinder(radius: 0.075, height: 0.25)
            pipe.materials = [chromeMat]
            let pNode = SCNNode(geometry: pipe)
            pNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            pNode.position = SCNVector3(side * 0.52, 0.14, -Float(bodyLength * 0.5) - 0.06)
            sprungNode.addChildNode(pNode)
        }

        // Спойлер в зависимости от тюнинга
        switch spoilerStyle {
        case .none:
            break
        case .ducktail:
            let duck = SCNBox(width: bodyWidth - 0.14, height: 0.14, length: 0.22, chamferRadius: 0.04)
            duck.materials = [paintMat]
            let dNode = SCNNode(geometry: duck)
            dNode.eulerAngles = SCNVector3(-0.35, 0, 0)
            dNode.position = SCNVector3(0, 0.68, -Float(bodyLength * 0.5) + 0.12)
            sprungNode.addChildNode(dNode)
        case .gtWing:
            let wing = SCNBox(width: bodyWidth + 0.12, height: 0.06, length: 0.34, chamferRadius: 0.02)
            wing.materials = [trimMat]
            let wNode = SCNNode(geometry: wing)
            wNode.position = SCNVector3(0, 0.94, -Float(bodyLength * 0.5) + 0.15)
            sprungNode.addChildNode(wNode)

            for side: Float in [-0.55, 0.55] {
                let strut = SCNBox(width: 0.05, height: 0.30, length: 0.18, chamferRadius: 0.01)
                strut.materials = [trimMat]
                let sNode = SCNNode(geometry: strut)
                sNode.position = SCNVector3(side, 0.78, -Float(bodyLength * 0.5) + 0.15)
                sprungNode.addChildNode(sNode)
            }
        }

        // 4 колеса с развалом (camber) и дисками
        let trackHalfX = Float(bodyWidth * 0.5) + 0.02
        let frontZ = Float(bodyLength * 0.5) - 0.82
        let rearZ = -Float(bodyLength * 0.5) + 0.82

        frontLeftSteerNode = SCNNode()
        frontLeftSteerNode.position = SCNVector3(-trackHalfX, 0.02, frontZ)
        frontLeftSteerNode.addChildNode(buildWheelAssembly(isLeft: true))
        carBodyContainer.addChildNode(frontLeftSteerNode)

        frontRightSteerNode = SCNNode()
        frontRightSteerNode.position = SCNVector3(trackHalfX, 0.02, frontZ)
        frontRightSteerNode.addChildNode(buildWheelAssembly(isLeft: false))
        carBodyContainer.addChildNode(frontRightSteerNode)

        let rearLeftNode = SCNNode()
        rearLeftNode.position = SCNVector3(-trackHalfX, 0.02, rearZ)
        rearLeftNode.addChildNode(buildWheelAssembly(isLeft: true))
        carBodyContainer.addChildNode(rearLeftNode)

        let rearRightNode = SCNNode()
        rearRightNode.position = SCNVector3(trackHalfX, 0.02, rearZ)
        rearRightNode.addChildNode(buildWheelAssembly(isLeft: false))
        carBodyContainer.addChildNode(rearRightNode)

        // Дым из-под задних колёс
        let smokeL = makeDriftSmoke()
        driftSmokeLeft = smokeL
        rearLeftNode.addParticleSystem(smokeL)

        let smokeR = makeDriftSmoke()
        driftSmokeRight = smokeR
        rearRightNode.addParticleSystem(smokeR)
    }

    private func buildWheelAssembly(isLeft: Bool) -> SCNNode {
        let camberNode = SCNNode()
        // Отрицательный развал заваливает верх колеса внутрь арки
        let camberSign: Float = isLeft ? -1.0 : 1.0
        camberNode.eulerAngles = SCNVector3(0, 0, camberSign * wheelCamber)

        let spinNode = SCNNode()
        wheelSpinNodes.append(spinNode)
        camberNode.addChildNode(spinNode)

        // Шина
        let tire = SCNCylinder(radius: 0.38, height: 0.30)
        let tireMat = SCNMaterial()
        tireMat.diffuse.contents = UIColor(white: 0.11, alpha: 1.0)
        tireMat.roughness.contents = 0.85
        tire.materials = [tireMat]
        let tireMesh = SCNNode(geometry: tire)
        tireMesh.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        spinNode.addChildNode(tireMesh)

        // Литой диск
        let rim = SCNCylinder(radius: 0.25, height: 0.31)
        let rimMat = SCNMaterial()
        rimMat.diffuse.contents = UIColor(white: 0.82, alpha: 1.0)
        rimMat.metalness.contents = 0.9
        rimMat.roughness.contents = 0.2
        rim.materials = [rimMat]
        let rimMesh = SCNNode(geometry: rim)
        rimMesh.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        spinNode.addChildNode(rimMesh)

        return camberNode
    }

    private func makeDriftSmoke() -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.birthRate = 0
        ps.particleLifeSpan = 0.7
        ps.particleSize = 0.38
        ps.particleSizeVariation = 0.25
        ps.particleColor = UIColor(white: 0.92, alpha: 0.45)
        ps.particleColorVariation = SCNVector4(0, 0, 0, 0.15)
        ps.emitterShape = SCNSphere(radius: 0.15)
        ps.spreadingAngle = 35
        ps.particleVelocity = 1.4
        ps.isAffectedByGravity = false
        return ps
    }

    // MARK: - Стабильная камера без вращения на 360°
    private func setupCamera() {
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.2
        cameraNode.camera?.zFar = 650
        cameraNode.camera?.fieldOfView = 62
        cameraNode.position = SCNVector3(0, 3.8, -8.5)
        scene.rootNode.addChildNode(cameraNode)
    }

    func toggleCameraMode() {
        cameraMode = (cameraMode + 1) % 3
        switch cameraMode {
        case 0: cameraModeLabel = "CAM: CHASE"
        case 1: cameraModeLabel = "CAM: DRIFT"
        default: cameraModeLabel = "CAM: HOOD"
        }
    }

    func resetCar() {
        carPosition = SIMD3<Float>(0, 0.36, 0)
        velocity = SIMD3<Float>(0, 0, 0)
        heading = 0
        cameraYaw = 0
        steerAngle = 0
        finalizeDriftPoints()
    }

    // Кратчайшая разница между двумя углами в радианах (-pi ... pi)
    private func shortestAngleDelta(from: Float, to: Float) -> Float {
        var diff = (to - from).truncatingRemainder(dividingBy: 2 * .pi)
        if diff > .pi { diff -= 2 * .pi }
        if diff < -.pi { diff += 2 * .pi }
        return diff
    }

    // MARK: - Game Loop
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = time
            return
        }
        let dt = Float(min(time - lastUpdateTime, 0.05))
        lastUpdateTime = time

        updatePhysics(dt: dt)
    }

    private func updatePhysics(dt: Float) {
        let forward = SIMD3<Float>(sin(heading), 0, cos(heading))
        let right = SIMD3<Float>(cos(heading), 0, -sin(heading))

        var forwardSpeed = simd_dot(velocity, forward)
        var lateralSpeed = simd_dot(velocity, right)

        // Газ и тормоз/задний ход
        let maxSpeed: Float = 56.0
        if throttle {
            forwardSpeed += enginePowerSetting * dt
        }
        if brake {
            if forwardSpeed > 1.0 {
                forwardSpeed -= 52.0 * dt // Активное торможение
            } else {
                forwardSpeed -= 24.0 * dt // Задний ход
            }
        }

        // Сопротивление качения
        forwardSpeed *= pow(0.986, dt * 60)
        forwardSpeed = max(-18.0, min(maxSpeed, forwardSpeed))

        // Поворот руля
        let targetSteer: Float = (steerLeft ? 1.0 : 0.0) - (steerRight ? 1.0 : 0.0)
        steerAngle += (targetSteer * maxSteerSetting - steerAngle) * min(1.0, dt * 11.0)

        // Поворот корпуса машины (ручник усиливает заброс задней оси)
        let speedFactor = min(1.0, abs(forwardSpeed) / 5.5)
        let reverseSign: Float = forwardSpeed >= -0.1 ? 1.0 : -1.0
        let turnRate: Float = handbrake ? 2.85 : 2.10
        heading += steerAngle * turnRate * speedFactor * reverseSign * dt

        // Боковое сцепление: при зажатом HANDBRAKE задняя ось срывается в управляемый занос
        let activeGrip: Float = handbrake ? 0.972 : rearGripSetting
        lateralSpeed *= pow(activeGrip, dt * 60)

        // При зажатом ручнике на скорости добавляем лёгкий заброс кормы при повороте руля
        if handbrake && abs(forwardSpeed) > 7.0 && abs(steerAngle) > 0.05 {
            lateralSpeed -= steerAngle * abs(forwardSpeed) * 0.85 * dt
        }

        let newForward = SIMD3<Float>(sin(heading), 0, cos(heading))
        let newRight = SIMD3<Float>(cos(heading), 0, -sin(heading))
        velocity = newForward * forwardSpeed + newRight * lateralSpeed

        // Движение и коллизии со стенами и зданиями
        let nextPos = carPosition + velocity * dt
        var resolvedPos = nextPos
        let carRadius: Float = 2.1

        // Внешние границы карты
        let limit = mapHalfSize - 3.0
        if resolvedPos.x > limit { resolvedPos.x = limit; velocity.x *= -0.35 }
        if resolvedPos.x < -limit { resolvedPos.x = -limit; velocity.x *= -0.35 }
        if resolvedPos.z > limit { resolvedPos.z = limit; velocity.z *= -0.35 }
        if resolvedPos.z < -limit { resolvedPos.z = -limit; velocity.z *= -0.35 }

        // Коллизии со зданиями
        for box in buildingColliders {
            let expandedMinX = box.minX - carRadius
            let expandedMaxX = box.maxX + carRadius
            let expandedMinZ = box.minZ - carRadius
            let expandedMaxZ = box.maxZ + carRadius

            if resolvedPos.x > expandedMinX && resolvedPos.x < expandedMaxX &&
               resolvedPos.z > expandedMinZ && resolvedPos.z < expandedMaxZ {
                let penLeft = abs(resolvedPos.x - expandedMinX)
                let penRight = abs(expandedMaxX - resolvedPos.x)
                let penTop = abs(resolvedPos.z - expandedMinZ)
                let penBottom = abs(expandedMaxZ - resolvedPos.z)
                let minPen = min(min(penLeft, penRight), min(penTop, penBottom))

                if minPen == penLeft {
                    resolvedPos.x = expandedMinX
                    velocity.x *= -0.3
                } else if minPen == penRight {
                    resolvedPos.x = expandedMaxX
                    velocity.x *= -0.3
                } else if minPen == penTop {
                    resolvedPos.z = expandedMinZ
                    velocity.z *= -0.3
                } else {
                    resolvedPos.z = expandedMaxZ
                    velocity.z *= -0.3
                }
            }
        }

        carPosition = resolvedPos

        // Обновление позиции и крена кузова
        carRootNode.position = SCNVector3(carPosition.x, carPosition.y, carPosition.z)
        let bodyRoll = max(-0.14, min(0.14, -lateralSpeed * 0.011))
        carRootNode.eulerAngles = SCNVector3(0, heading, bodyRoll)

        // Поворот передних колёс и вращение всех 4 колёс
        frontLeftSteerNode.eulerAngles = SCNVector3(0, steerAngle, 0)
        frontRightSteerNode.eulerAngles = SCNVector3(0, steerAngle, 0)
        let wheelAngularStep = (forwardSpeed / 0.38) * dt
        for wheel in wheelSpinNodes {
            wheel.eulerAngles.x += wheelAngularStep
        }

        // Расчёт угла заноса и дыма
        let totalSpeed = simd_length(velocity)
        let slipAngle = totalSpeed > 4.0 ? abs(atan2(lateralSpeed, max(abs(forwardSpeed), 0.1))) : 0
        let isDrifting = totalSpeed > 7.5 && slipAngle > 0.22 && slipAngle < 1.38

        let smokeRate: CGFloat = isDrifting ? CGFloat(min(220, slipAngle * 250)) : 0
        driftSmokeLeft?.birthRate = smokeRate
        driftSmokeRight?.birthRate = smokeRate

        // Обновление камеры (строго плавное слежение за углом без оборотов на 360°)
        updateCamera(dt: dt, totalSpeed: totalSpeed)

        // Телеметрия и очки в UI
        DispatchQueue.main.async {
            self.speedKmh = forwardSpeed * 3.6
            if isDrifting {
                self.driftCooldown = 1.2
                self.driftBuffer += slipAngle * totalSpeed * dt * 15.0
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

    private func updateCamera(dt: Float, totalSpeed: Float) {
        // Камера плавно доворачивает за курсом машины по кратчайшей дуге
        let angleDiff = shortestAngleDelta(from: cameraYaw, to: heading)
        let followResponsiveness: Float = cameraMode == 2 ? 18.0 : 6.5
        cameraYaw += angleDiff * min(1.0, dt * followResponsiveness)

        let dirX = sin(cameraYaw)
        let dirZ = cos(cameraYaw)

        switch cameraMode {
        case 0: // Ближняя погоня (Chase)
            let dist: Float = 7.8 + min(1.8, totalSpeed * 0.03)
            let height: Float = 3.1
            cameraNode.position = SCNVector3(
                carPosition.x - dirX * dist,
                carPosition.y + height,
                carPosition.z - dirZ * dist
            )
            cameraNode.look(at: SCNVector3(
                carPosition.x + dirX * 3.5,
                carPosition.y + 1.0,
                carPosition.z + dirZ * 3.5
            ))

        case 1: // Дальняя дрифт-камера (широкий обзор угла)
            let dist: Float = 11.2
            let height: Float = 5.0
            cameraNode.position = SCNVector3(
                carPosition.x - dirX * dist,
                carPosition.y + height,
                carPosition.z - dirZ * dist
            )
            cameraNode.look(at: SCNVector3(
                carPosition.x + dirX * 2.5,
                carPosition.y + 0.9,
                carPosition.z + dirZ * 2.5
            ))

        default: // Вид с капота
            let hoodX = carPosition.x + sin(heading) * 0.65
            let hoodZ = carPosition.z + cos(heading) * 0.65
            cameraNode.position = SCNVector3(hoodX, carPosition.y + 1.15 - rideHeightDrop, hoodZ)
            cameraNode.look(at: SCNVector3(
                carPosition.x + sin(heading) * 14.0,
                carPosition.y + 1.05 - rideHeightDrop,
                carPosition.z + cos(heading) * 14.0
            ))
        }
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
