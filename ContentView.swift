import SwiftUI
import SceneKit
import Combine

// MARK: - SwiftUI Entry View
struct ContentView: View {
    @StateObject private var world = DGWorld()

    var body: some View {
        ZStack {
            DGSceneView(world: world)
                .ignoresSafeArea()

            // Верхний HUD
            VStack {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SCORE: \(world.totalScore)")
                            .font(.system(size: 20, weight: .black, design: .monospaced))
                            .foregroundColor(.white)

                        if world.currentDriftScore > 0 {
                            Text("DRIFT +\(world.currentDriftScore)  x\(String(format: "%.1f", world.comboMultiplier))")
                                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                .foregroundColor(.orange)
                                .transition(.opacity)
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.55))
                    .cornerRadius(12)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 6) {
                        Text("\(Int(abs(world.speedKmh))) KM/H")
                            .font(.system(size: 20, weight: .black, design: .monospaced))
                            .foregroundColor(.cyan)

                        Button(action: { world.resetCar() }) {
                            Text("RESET")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(8)
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.55))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                Spacer()

                // Нижнее управление
                HStack(alignment: .bottom) {
                    // Руль (Влево / Вправо)
                    HStack(spacing: 16) {
                        ControlPadButton(label: "◀", isPressed: world.steerLeft) { pressed in
                            world.steerLeft = pressed
                        }
                        ControlPadButton(label: "▶", isPressed: world.steerRight) { pressed in
                            world.steerRight = pressed
                        }
                    }

                    Spacer()

                    // Педали и ручник
                    HStack(spacing: 12) {
                        ControlPadButton(label: "DRIFT", width: 74, color: .orange, isPressed: world.handbrake) { pressed in
                            world.handbrake = pressed
                        }
                        ControlPadButton(label: "BRAKE", width: 74, color: .red, isPressed: world.brake) { pressed in
                            world.brake = pressed
                        }
                        ControlPadButton(label: "GAS", width: 82, color: .green, isPressed: world.throttle) { pressed in
                            world.throttle = pressed
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
        }
        .statusBar(hidden: true)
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
            .font(.system(size: 16, weight: .black, design: .monospaced))
            .foregroundColor(.white)
            .frame(width: width, height: 64)
            .background(isPressed ? color.opacity(0.75) : Color.black.opacity(0.55))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(color.opacity(0.8), lineWidth: 2)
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
        view.backgroundColor = UIColor(red: 0.08, green: 0.09, blue: 0.13, alpha: 1.0)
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

    // Узлы сцены
    private let carNode = SCNNode()
    private let cameraNode = SCNNode()
    private var frontLeftWheel = SCNNode()
    private var frontRightWheel = SCNNode()
    private var driftSmokeLeft: SCNParticleSystem?
    private var driftSmokeRight: SCNParticleSystem?

    // Физика машины
    private var carPosition = SIMD3<Float>(0, 0.35, 0)
    private var velocity = SIMD3<Float>(0, 0, 0)
    private var heading: Float = 0 // Угол курса в радианах
    private var steerAngle: Float = 0
    private var lastUpdateTime: TimeInterval = 0
    private var driftBuffer: Float = 0
    private var driftCooldown: Float = 0

    // Границы арены
    private let arenaHalfSize: Float = 135.0

    override init() {
        super.init()
        setupEnvironment()
        setupTrack()
        setupCar()
        setupCamera()
    }

    private func setupEnvironment() {
        scene.fogStartDistance = 90
        scene.fogEndDistance = 240
        scene.fogColor = UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1.0)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 450
        ambient.light?.color = UIColor(white: 0.85, alpha: 1.0)
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1100
        sun.light?.color = UIColor(red: 1.0, green: 0.94, blue: 0.86, alpha: 1.0)
        sun.light?.castsShadow = true
        sun.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 4, 0)
        scene.rootNode.addChildNode(sun)
    }

    private func setupTrack() {
        // Асфальтовая площадка
        let groundGeo = SCNBox(width: CGFloat(arenaHalfSize * 2), height: 0.2, length: CGFloat(arenaHalfSize * 2), chamferRadius: 0)
        let groundMat = SCNMaterial()
        groundMat.diffuse.contents = UIColor(red: 0.14, green: 0.15, blue: 0.17, alpha: 1.0)
        groundMat.roughness.contents = 0.85
        groundGeo.materials = [groundMat]

        let groundNode = SCNNode(geometry: groundGeo)
        groundNode.position = SCNVector3(0, -0.1, 0)
        scene.rootNode.addChildNode(groundNode)

        // Внешние красно-белые отбойники
        let wallThickness: Float = 2.0
        let wallHeight: Float = 1.6
        let wallLength = arenaHalfSize * 2

        let wallConfigs: [(SIMD3<Float>, Float, Float)] = [
            (SIMD3(0, wallHeight / 2, -arenaHalfSize), wallLength, wallThickness),
            (SIMD3(0, wallHeight / 2, arenaHalfSize), wallLength, wallThickness),
            (SIMD3(-arenaHalfSize, wallHeight / 2, 0), wallThickness, wallLength),
            (SIMD3(arenaHalfSize, wallHeight / 2, 0), wallThickness, wallLength)
        ]

        for (pos, w, l) in wallConfigs {
            let wall = SCNBox(width: CGFloat(w), height: CGFloat(wallHeight), length: CGFloat(l), chamferRadius: 0.1)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(red: 0.82, green: 0.18, blue: 0.22, alpha: 1.0)
            wall.materials = [mat]
            let node = SCNNode(geometry: wall)
            node.position = SCNVector3(pos.x, pos.y, pos.z)
            scene.rootNode.addChildNode(node)
        }

        // Дрифт-зоны (кольца и клиппинг-поинты)
        let ringRadii: [CGFloat] = [28, 56, 88]
        for radius in ringRadii {
            let ring = SCNTorus(ringRadius: radius, pipeRadius: 0.18)
            let ringMat = SCNMaterial()
            ringMat.diffuse.contents = UIColor(white: 0.85, alpha: 0.45)
            ring.materials = [ringMat]
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(0, 0.02, 0)
            scene.rootNode.addChildNode(ringNode)
        }

        // Конусы-ориентиры по кругу
        let coneCount = 16
        for i in 0..<coneCount {
            let angle = Float(i) * (2 * .pi / Float(coneCount))
            let dist: Float = 42.0
            let cone = SCNCone(topRadius: 0.12, bottomRadius: 0.45, height: 1.1)
            let coneMat = SCNMaterial()
            coneMat.diffuse.contents = UIColor.orange
            cone.materials = [coneMat]
            let coneNode = SCNNode(geometry: cone)
            coneNode.position = SCNVector3(cos(angle) * dist, 0.55, sin(angle) * dist)
            scene.rootNode.addChildNode(coneNode)
        }
    }

    private func setupCar() {
        // Кузов (заниженное купе)
        let bodyGeo = SCNBox(width: 2.0, height: 0.65, length: 4.3, chamferRadius: 0.18)
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = UIColor(red: 0.12, green: 0.55, blue: 0.95, alpha: 1.0)
        bodyMat.metalness.contents = 0.65
        bodyMat.roughness.contents = 0.25
        bodyGeo.materials = [bodyMat]
        let bodyNode = SCNNode(geometry: bodyGeo)
        bodyNode.position = SCNVector3(0, 0.35, 0)
        carNode.addChildNode(bodyNode)

        // Кабина / стёкла
        let cabinGeo = SCNBox(width: 1.65, height: 0.52, length: 2.1, chamferRadius: 0.22)
        let cabinMat = SCNMaterial()
        cabinMat.diffuse.contents = UIColor(red: 0.07, green: 0.08, blue: 0.1, alpha: 1.0)
        cabinMat.roughness.contents = 0.1
        cabinGeo.materials = [cabinMat]
        let cabinNode = SCNNode(geometry: cabinGeo)
        cabinNode.position = SCNVector3(0, 0.85, -0.15)
        carNode.addChildNode(cabinNode)

        // Спойлер
        let wingGeo = SCNBox(width: 1.95, height: 0.08, length: 0.35, chamferRadius: 0.02)
        let wingMat = SCNMaterial()
        wingMat.diffuse.contents = UIColor.black
        wingGeo.materials = [wingMat]
        let wingNode = SCNNode(geometry: wingGeo)
        wingNode.position = SCNVector3(0, 0.92, -1.95)
        carNode.addChildNode(wingNode)

        // Фары
        let lightGeo = SCNBox(width: 0.42, height: 0.16, length: 0.1, chamferRadius: 0.03)
        let lightMat = SCNMaterial()
        lightMat.emission.contents = UIColor.white
        lightGeo.materials = [lightMat]

        for xOffset: Float in [-0.65, 0.65] {
            let headlight = SCNNode(geometry: lightGeo)
            headlight.position = SCNVector3(xOffset, 0.42, 2.13)
            carNode.addChildNode(headlight)
        }

        // Колёса
        frontLeftWheel = makeWheelNode()
        frontLeftWheel.position = SCNVector3(-0.98, 0.05, 1.32)
        carNode.addChildNode(frontLeftWheel)

        frontRightWheel = makeWheelNode()
        frontRightWheel.position = SCNVector3(0.98, 0.05, 1.32)
        carNode.addChildNode(frontRightWheel)

        let rearLeftWheel = makeWheelNode()
        rearLeftWheel.position = SCNVector3(-0.98, 0.05, -1.32)
        carNode.addChildNode(rearLeftWheel)

        let rearRightWheel = makeWheelNode()
        rearRightWheel.position = SCNVector3(0.98, 0.05, -1.32)
        carNode.addChildNode(rearRightWheel)

        // Дым из-под задних колёс
        let smokeLeft = makeDriftSmoke()
        driftSmokeLeft = smokeLeft
        rearLeftWheel.addParticleSystem(smokeLeft)

        let smokeRight = makeDriftSmoke()
        driftSmokeRight = smokeRight
        rearRightWheel.addParticleSystem(smokeRight)

        carNode.position = SCNVector3(carPosition.x, carPosition.y, carPosition.z)
        scene.rootNode.addChildNode(carNode)
    }

    private func makeWheelNode() -> SCNNode {
        let holder = SCNNode()
        let tire = SCNCylinder(radius: 0.38, height: 0.30)
        let tireMat = SCNMaterial()
        tireMat.diffuse.contents = UIColor(white: 0.12, alpha: 1.0)
        tire.materials = [tireMat]

        let wheelMesh = SCNNode(geometry: tire)
        wheelMesh.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        holder.addChildNode(wheelMesh)
        return holder
    }

    private func makeDriftSmoke() -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.birthRate = 0
        ps.particleLifeSpan = 0.65
        ps.particleSize = 0.35
        ps.particleSizeVariation = 0.25
        ps.particleColor = UIColor(white: 0.9, alpha: 0.45)
        ps.particleColorVariation = SCNVector4(0, 0, 0, 0.15)
        ps.emitterShape = SCNSphere(radius: 0.15)
        ps.spreadingAngle = 35
        ps.particleVelocity = 1.4
        ps.isAffectedByGravity = false
        return ps
    }

    private func setupCamera() {
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 400
        cameraNode.camera?.fieldOfView = 65
        cameraNode.position = SCNVector3(0, 5.5, -10.5)
        scene.rootNode.addChildNode(cameraNode)
    }

    func resetCar() {
        carPosition = SIMD3<Float>(0, 0.35, 0)
        velocity = SIMD3<Float>(0, 0, 0)
        heading = 0
        steerAngle = 0
        finalizeDriftPoints()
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
        // Вектор направления носа машины (в SceneKit +Z — вперёд при heading = 0)
        let forward = SIMD3<Float>(sin(heading), 0, cos(heading))
        let right = SIMD3<Float>(cos(heading), 0, -sin(heading))

        var forwardSpeed = simd_dot(velocity, forward)
        var lateralSpeed = simd_dot(velocity, right)

        // Ускорение и торможение
        let enginePower: Float = 34.0
        let brakePower: Float = 42.0
        let maxSpeed: Float = 48.0

        if throttle {
            forwardSpeed += enginePower * dt
        }
        if brake {
            forwardSpeed -= brakePower * dt
        }

        // Сопротивление качения и воздуха
        forwardSpeed *= pow(0.985, dt * 60)
        forwardSpeed = max(-16.0, min(maxSpeed, forwardSpeed))

        // Поворот руля
        let targetSteer: Float = (steerLeft ? 1.0 : 0.0) - (steerRight ? 1.0 : 0.0)
        let maxSteerAngle: Float = 0.52
        steerAngle += (targetSteer * maxSteerAngle - steerAngle) * min(1.0, dt * 10.0)

        // Поворот корпуса зависит от скорости
        let speedFactor = min(1.0, abs(forwardSpeed) / 6.0)
        let reverseSign: Float = forwardSpeed >= -0.1 ? 1.0 : -1.0
        let turnRate: Float = handbrake ? 2.75 : 2.15
        heading += steerAngle * turnRate * speedFactor * reverseSign * dt

        // Боковое сцепление (меньше при ручнике -> плавный занос)
        let lateralGrip: Float = handbrake ? 0.965 : 0.915
        lateralSpeed *= pow(lateralGrip, dt * 60)

        // Пересчитываем итоговый вектор скорости после поворота корпуса
        let newForward = SIMD3<Float>(sin(heading), 0, cos(heading))
        let newRight = SIMD3<Float>(cos(heading), 0, -sin(heading))
        velocity = newForward * forwardSpeed + newRight * lateralSpeed

        // Движение и проверка столкновений со стенами
        carPosition += velocity * dt
        let limit = arenaHalfSize - 2.6
        if carPosition.x > limit {
            carPosition.x = limit
            velocity.x *= -0.35
        } else if carPosition.x < -limit {
            carPosition.x = -limit
            velocity.x *= -0.35
        }
        if carPosition.z > limit {
            carPosition.z = limit
            velocity.z *= -0.35
        } else if carPosition.z < -limit {
            carPosition.z = -limit
            velocity.z *= -0.35
        }

        // Обновление визуала машины и поворота передних колёс
        carNode.position = SCNVector3(carPosition.x, carPosition.y, carPosition.z)
        let bodyRoll = -lateralSpeed * 0.012
        carNode.eulerAngles = SCNVector3(0, heading, bodyRoll)
        frontLeftWheel.eulerAngles = SCNVector3(0, steerAngle, 0)
        frontRightWheel.eulerAngles = SCNVector3(0, steerAngle, 0)

        // Расчёт угла заноса и очков
        let totalSpeed = simd_length(velocity)
        let slipAngle = totalSpeed > 4.0 ? abs(atan2(lateralSpeed, max(abs(forwardSpeed), 0.1))) : 0
        let isDrifting = totalSpeed > 8.0 && slipAngle > 0.24 && slipAngle < 1.35

        // Дым из-под колёс
        let smokeRate: CGFloat = isDrifting ? CGFloat(min(180, slipAngle * 220)) : 0
        driftSmokeLeft?.birthRate = smokeRate
        driftSmokeRight?.birthRate = smokeRate

        // Следящая камера с лёгким запаздыванием
        let camOffset = SIMD3<Float>(-sin(heading) * 9.5, 4.4, -cos(heading) * 9.5)
        let targetCamPos = carPosition + camOffset
        let currentCamPos = SIMD3<Float>(cameraNode.position.x, cameraNode.position.y, cameraNode.position.z)
        let smoothedCam = simd_mix(currentCamPos, targetCamPos, SIMD3<Float>(repeating: min(1.0, dt * 7.5)))
        cameraNode.position = SCNVector3(smoothedCam.x, smoothedCam.y, smoothedCam.z)
        cameraNode.look(at: SCNVector3(carPosition.x + sin(heading) * 3.0, carPosition.y + 0.8, carPosition.z + cos(heading) * 3.0))

        // Обновление HUD в главном потоке
        DispatchQueue.main.async {
            self.speedKmh = forwardSpeed * 3.6
            if isDrifting {
                self.driftCooldown = 1.2
                self.driftBuffer += slipAngle * totalSpeed * dt * 14.0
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

    private func finalizeDriftPoints() {
        if currentDriftScore > 0 {
            totalScore += Int(Float(currentDriftScore) * comboMultiplier)
            currentDriftScore = 0
            driftBuffer = 0
            comboMultiplier = 1.0
        }
    }
}
