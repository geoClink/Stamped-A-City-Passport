#if os(iOS)
import SwiftUI
import RealityKit
import PhotosUI
import Combine

// MARK: - View

struct ScanBuildingView: View {
    let building: Building
    let cityName: String
    @StateObject private var vm: ScanViewModel
    @Environment(\.dismiss) private var dismiss

    init(building: Building, cityName: String) {
        self.building = building
        self.cityName = cityName
        _vm = StateObject(wrappedValue: ScanViewModel(building: building, cityName: cityName))
    }

    var body: some View {
        NavigationStack {
            Group {
                switch vm.phase {
                case .intro:         introView
                case .selected:      selectedView
                case .processing:    processingView
                case .uploading:     uploadingView
                case .done:          doneView
                case .failed(let msg): failedView(msg)
                case .unsupported:   unsupportedView
                }
            }
            .animation(DS.Motion.ease, value: vm.phase == .intro)
            .navigationTitle("Scan \(building.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                AppToolbarItem(placement: .navigationBarLeading) {
                    if vm.phase == .intro || vm.phase == .selected {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
    }

    // MARK: - Intro

    private var introView: some View {
        ScrollView {
            VStack(spacing: DS.Space.xlPlus) {
                Spacer(minLength: 20)

                Image(systemName: "camera.aperture")
                    .dsSymbolFont(DS.SymbolSize.jumbo)
                    .foregroundStyle(Color.adventureOrange)
                    .accessibilityHidden(true)

                VStack(spacing: DS.Space.sPlus) {
                    Text("Create a 3D Model")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Take 20–40 photos of \(building.displayName) from all angles, then select them here. Your model will be shared with all Stamped users.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DS.Space.xl)
                }

                // Tips card
                VStack(alignment: .leading, spacing: DS.Space.xsPlus) {
                    Text("HOW TO GET A GOOD SCAN")
                        // A text style, so it grows with Dynamic Type
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Color.adventureOrange)
                        .tracking(2)
                        .padding(.bottom, DS.Space.xs)
                        .accessibilityAddTraits(.isHeader)

                    tipRow(icon: "1.circle.fill",         text: "Walk slowly around the building — one full circle per level")
                    tipRow(icon: "2.circle.fill",         text: "Do 2–3 passes: shoot low, then chest height, then tilted up")
                    tipRow(icon: "3.circle.fill",         text: "Each photo should overlap the last by about half")
                    tipRow(icon: "sun.max.fill",          text: "Overcast days are ideal — harsh sun creates bad shadows")
                    tipRow(icon: "exclamationmark.triangle.fill", text: "Avoid glass walls — reflections confuse the model")
                    tipRow(icon: "photo.stack.fill",      text: "30+ photos gives the best result")
                }
                .dsCard(padding: DS.Space.xl)
                .padding(.horizontal, DS.Space.xl)

                PhotosPicker(
                    selection: $vm.selectedItems,
                    maxSelectionCount: 40,
                    matching: .images
                ) {
                    Label("Select Photos", systemImage: "photo.stack.fill")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: DS.Size.s300)
                        .padding(.vertical, DS.Space.l)
                        .background(Color.adventureOrange)
                        .clipShape(Capsule())
                }
                .onChange(of: vm.selectedItems) { _, items in
                    vm.onPhotosSelected(items)
                }

                Spacer(minLength: 40)
            }
        }
    }

    private func tipRow(icon: String, text: String) -> some View {
        HStack(spacing: DS.Space.m) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Color.adventureOrange)
                .frame(width: DS.Size.s26)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
        }
    }

    // MARK: - Selected

    private var selectedView: some View {
        VStack(spacing: DS.Space.xlPlus) {
            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .dsSymbolFont(DS.SymbolSize.jumbo)
                .foregroundStyle(Color.adventureOrange)
                .accessibilityHidden(true)

            VStack(spacing: DS.Space.s) {
                Text("\(vm.selectedCount) Photos Selected")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(vm.selectedCount < 20
                     ? "Try to select at least 20 for best results."
                     : "Ready to build your 3D model.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Space.section)
            }

            VStack(spacing: DS.Space.m) {
                Button("Build 3D Model") { vm.buildModel() }
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: DS.Size.s300)
                    .padding(.vertical, DS.Space.l)
                    .background(Color.adventureOrange)
                    .clipShape(Capsule())

                PhotosPicker(
                    selection: $vm.selectedItems,
                    maxSelectionCount: 40,
                    matching: .images
                ) {
                    Text("Change Photos")
                        .font(.subheadline)
                        .foregroundStyle(Color.adventureOrange)
                }
                .onChange(of: vm.selectedItems) { _, items in
                    vm.onPhotosSelected(items)
                }
            }

            Spacer()
        }
    }

    // MARK: - Processing

    private var processingView: some View {
        VStack(spacing: DS.Space.xl) {
            Spacer()

            ProgressView(value: vm.processingProgress)
                .tint(Color.adventureOrange)
                .scaleEffect(x: 1, y: 2)
                .padding(.horizontal, DS.Space.xxxl)

            VStack(spacing: DS.Space.xsPlus) {
                Text("Building 3D Model")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("\(Int(vm.processingProgress * 100))% complete")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Keep the app open — this may take several minutes.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Space.section)
            }

            Spacer()
        }
    }

    // MARK: - Uploading

    private var uploadingView: some View {
        VStack(spacing: DS.Space.l) {
            Spacer()
            ProgressView()
                .tint(Color.adventureOrange)
                .scaleEffect(1.4)
            Text("Uploading to Stamped…")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Your model will be available to all users once uploaded.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DS.Space.section)
            Spacer()
        }
    }

    // MARK: - Done

    private var doneView: some View {
        VStack(spacing: DS.Space.xl) {
            Spacer()

            Image(systemName: "checkmark.seal.fill")
                .dsSymbolFont(DS.SymbolSize.jumbo)
                .foregroundStyle(Color.adventureOrange)
                .accessibilityHidden(true)

            VStack(spacing: DS.Space.s) {
                Text("Scan Uploaded!")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("\(building.displayName) is now available in 3D for every Stamped user.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Space.section)
            }

            Button("Done") { dismiss() }
                .font(.headline.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: DS.Size.s300)
                .padding(.vertical, DS.Space.l)
                .background(Color.adventureOrange)
                .clipShape(Capsule())

            Spacer()
        }
    }

    // MARK: - Unsupported Device

    private var unsupportedView: some View {
        VStack(spacing: DS.Space.xl) {
            Spacer()

            Image(systemName: "iphone.slash")
                .dsSymbolFont(DS.SymbolSize.jumbo)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            VStack(spacing: DS.Space.s) {
                Text("LiDAR Required")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("3D scanning needs a LiDAR sensor. Try an iPhone 12 Pro or later Pro model, or an iPad Pro with LiDAR.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Space.section)
            }

            Button("Close") { dismiss() }
                .font(.headline.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: DS.Size.s300)
                .padding(.vertical, DS.Space.l)
                .background(Color.adventureOrange)
                .clipShape(Capsule())

            Spacer()
        }
    }

    // MARK: - Failed

    private func failedView(_ message: String) -> some View {
        VStack(spacing: DS.Space.gutter) {
            Spacer()

            Image(systemName: "xmark.circle.fill")
                .dsSymbolFont(DS.SymbolSize.jumbo)
                .foregroundStyle(.red)
                .accessibilityHidden(true)

            Text("Processing Failed")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DS.Space.section)

            VStack(spacing: DS.Space.m) {
                Button("Try Again") { vm.phase = .intro }
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: DS.Size.s300)
                    .padding(.vertical, DS.Space.l)
                    .background(Color.adventureOrange)
                    .clipShape(Capsule())

                Button("Cancel") { dismiss() }
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

// MARK: - ViewModel

@MainActor
class ScanViewModel: ObservableObject {
    let building: Building
    let cityName: String

    @Published var selectedItems: [PhotosPickerItem] = []
    @Published var selectedCount: Int = 0
    @Published var phase: Phase = .intro
    @Published var processingProgress: Float = 0

    enum Phase: Equatable {
        case intro, selected, processing, uploading, done, failed(String), unsupported
    }

    private let imagesDir: URL
    private let outputURL: URL

    init(building: Building, cityName: String) {
        self.building = building
        self.cityName = cityName
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("stamped_scan_\(building.id)")
        self.imagesDir = base.appendingPathComponent("images")
        self.outputURL = base.appendingPathComponent("output.usdz")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        if #available(iOS 17.0, *), !PhotogrammetrySession.isSupported {
            phase = .unsupported
        }
    }

    func onPhotosSelected(_ items: [PhotosPickerItem]) {
        selectedCount = items.count
        phase = items.isEmpty ? .intro : .selected
    }

    func buildModel() {
        phase = .processing
        processingProgress = 0
        Task { await saveAndReconstruct() }
    }

    private func saveAndReconstruct() async {
        // Clear previous run
        try? FileManager.default.removeItem(at: imagesDir)
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)

        // Write each selected photo to disk
        for (index, item) in selectedItems.enumerated() {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            let dest = imagesDir.appendingPathComponent(String(format: "img_%04d.jpg", index))
            try? data.write(to: dest)
        }

        await reconstruct()
    }

    private func reconstruct() async {
        guard #available(iOS 17.0, *) else {
            phase = .failed("iOS 17 or later is required.")
            return
        }
        guard PhotogrammetrySession.isSupported else {
            phase = .unsupported
            return
        }
        do {
            let config = PhotogrammetrySession.Configuration()
            let session = try PhotogrammetrySession(input: imagesDir, configuration: config)
            let request = PhotogrammetrySession.Request.modelFile(url: outputURL, detail: .reduced)
            try session.process(requests: [request])

            for try await output in session.outputs {
                switch output {
                case .requestProgress(_, let fraction):
                    processingProgress = Float(fraction)
                case .processingComplete:
                    await upload()
                case .processingCancelled:
                    phase = .failed("Processing was cancelled.")
                case .requestError(_, let error):
                    phase = .failed(error.localizedDescription)
                default:
                    break
                }
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func upload() async {
        phase = .uploading
        do {
            try await BuildingScanService.shared.upload(
                usdzURL: outputURL,
                buildingID: building.id,
                buildingName: building.name,
                cityName: cityName
            )
            phase = .done
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
#endif
