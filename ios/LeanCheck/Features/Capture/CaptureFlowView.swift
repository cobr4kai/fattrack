import PhotosUI
import SwiftUI
import UIKit

struct CaptureFlowView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft = CaptureDraft()
    @State private var stage: CaptureStage = .capture
    @State private var analysisResponse: AnalysisResponse?
    @State private var latestSubmission: AnalysisSubmission?
    @State private var errorMessage: String?
    @State private var isShowingError = false
    @State private var analysisTask: Task<Void, Never>?

    let dependencies: AppDependencies

    private var readinessMessage: String {
        if let inputValidationMessage = draft.inputValidationMessage {
            return inputValidationMessage
        }

        return ""
    }

    var body: some View {
        Group {
            switch stage {
            case .capture:
                captureContent
            case .loading:
                AnalysisLoadingView()
            case .results:
                if let latestSubmission, let analysisResponse {
                    ResultsView(
                        submission: latestSubmission,
                        response: analysisResponse,
                        dependencies: dependencies
                    ) {
                        dismiss()
                    } onRetake: {
                        stage = .capture
                    }
                }
            }
        }
        .navigationTitle("New Estimate")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(stage == .loading ? "Cancel" : "Close") {
                    if stage == .loading {
                        analysisTask?.cancel()
                    }
                    dismiss()
                }
            }
        }
        .interactiveDismissDisabled(stage == .loading)
        .onDisappear {
            analysisTask?.cancel()
            analysisTask = nil
        }
        .background(AppTheme.background.ignoresSafeArea())
        .alert("Couldn't Continue", isPresented: $isShowingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
    }

    private var captureContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                CaptureHeader()

                CaptureStepHeader(title: "Step 1 of 2", detail: "Your details", completedSegments: 1)

                VStack(alignment: .leading, spacing: 16) {
                    Text("Basic info helps the estimate")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)

                    MeasurementSystemSelector(selection: $draft.measurementSystem)

                    if draft.measurementSystem == .metric {
                        HStack(spacing: 8) {
                            BioInputField(label: "Height") {
                                TextField("cm", text: $draft.heightCmText)
                                    .keyboardType(.decimalPad)
                            }

                            BioInputField(label: "Weight") {
                                TextField("kg", text: $draft.weightKgText)
                                    .keyboardType(.decimalPad)
                            }
                        }
                    } else {
                        HStack(spacing: 12) {
                            BioInputField(label: "Height") {
                                HStack(spacing: 8) {
                                    TextField("ft", text: $draft.heightFeetText)
                                        .keyboardType(.numberPad)
                                    TextField("in", text: $draft.heightInchesText)
                                        .keyboardType(.numberPad)
                                }
                            }

                            BioInputField(label: "Weight") {
                                TextField("lb", text: $draft.weightPoundsText)
                                    .keyboardType(.decimalPad)
                            }
                        }
                    }

                    SexOptionSelector(selection: $draft.sex)

                    BioInputField(label: "Age") {
                        TextField("Optional", text: $draft.ageYearsText)
                            .keyboardType(.numberPad)
                    }

                    if draft.measurementSystem == .metric {
                        BioInputField(label: "Waist") {
                            TextField("cm optional", text: $draft.waistCmText)
                                .keyboardType(.decimalPad)
                        }
                    } else {
                        BioInputField(label: "Waist") {
                            TextField("in optional", text: $draft.waistInchesText)
                                .keyboardType(.decimalPad)
                        }
                    }
                }
                .formPanel()

                CaptureStepHeader(title: "Step 2 of 2", detail: "Photos", completedSegments: 2)

                VStack(alignment: .leading, spacing: 14) {
                    Text("Three angles")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text("Neutral posture, form-fitting clothing, and consistent lighting.")
                        .font(AppTypography.sans(13))
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(alignment: .top, spacing: 10) {
                        PoseCaptureTile(
                            title: "Front",
                            detail: PhotoPose.front.guidance,
                            image: binding(for: .front),
                            onPickerFailure: presentPickerError
                        )
                        PoseCaptureTile(
                            title: "Side",
                            detail: PhotoPose.side.guidance,
                            image: binding(for: .side),
                            onPickerFailure: presentPickerError
                        )
                        PoseCaptureTile(
                            title: "Back",
                            detail: PhotoPose.back.guidance,
                            image: binding(for: .back),
                            onPickerFailure: presentPickerError
                        )
                    }
                }
                .surfaceCard()

                Button("Analyze Estimate") {
                    startAnalysis()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!draft.isReadyForAnalysis)
                .opacity(draft.isReadyForAnalysis ? 1 : 0.68)

                if !readinessMessage.isEmpty {
                    Text(readinessMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Text("For wellness tracking only. Not for diagnosis, treatment, or medical decisions.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(20)
        }
    }

    private func binding(for pose: PhotoPose) -> Binding<UIImage?> {
        Binding(
            get: { draft.image(for: pose) },
            set: { draft.setImage($0, for: pose) }
        )
    }

    private func startAnalysis() {
        guard draft.isReadyForAnalysis else {
            errorMessage = readinessMessage.isEmpty
                ? "Finish the required photos and inputs before analyzing."
                : readinessMessage
            isShowingError = true
            return
        }

        do {
            let submission = try draft.makeSubmission()
            latestSubmission = submission
            stage = .loading

            analysisTask = Task {
                do {
                    let response = try await dependencies.analysisClient.analyze(submission)
                    await MainActor.run {
                        analysisResponse = response
                        stage = .results
                        analysisTask = nil
                    }
                } catch is CancellationError {
                    await MainActor.run {
                        analysisTask = nil
                    }
                } catch {
                    await MainActor.run {
                        errorMessage = error.localizedDescription
                        isShowingError = true
                        stage = .capture
                        analysisTask = nil
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }

    private func presentPickerError(_ message: String) {
        errorMessage = message
        isShowingError = true
    }
}

private enum CaptureStage {
    case capture
    case loading
    case results
}

private struct PoseCaptureTile: View {
    let title: String
    let detail: String

    @Binding var image: UIImage?

    let onPickerFailure: (String) -> Void

    @State private var isShowingCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var pickerTask: Task<Void, Never>?
    @State private var pickerLoadID = UUID()
    private let cameraAvailable = UIImagePickerController.isSourceTypeAvailable(.camera)

    var body: some View {
        VStack(spacing: 10) {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(AppTheme.raisedBackground)
                        .overlay {
                            VStack(spacing: 6) {
                                Image(systemName: "figure.stand")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text(title)
                                    .font(AppTypography.sans(12, weight: .medium))
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(0.72, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(image == nil ? AppTheme.heroEdge.opacity(0.8) : AppTheme.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: image == nil ? [5, 6] : []))
            }

            Text(title)
                .font(AppTypography.sans(12, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 8) {
                if cameraAvailable {
                    Button {
                        isShowingCamera = true
                    } label: {
                        Image(systemName: image == nil ? "camera" : "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }

                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Image(systemName: "photo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(detail)
        .sheet(isPresented: $isShowingCamera) {
            CameraCaptureView(image: $image)
        }
        .onChange(of: pickerItem) { _, newValue in
            guard let newValue else { return }

            let loadID = UUID()
            pickerLoadID = loadID
            pickerTask?.cancel()
            pickerTask = Task {
                do {
                    guard let data = try await newValue.loadTransferable(type: Data.self) else {
                        guard !Task.isCancelled else { return }
                        await MainActor.run {
                            pickerTask = nil
                            onPickerFailure("LeanCheck couldn't load that photo. Try another image or retake it.")
                        }
                        return
                    }

                    guard !Task.isCancelled, loadID == pickerLoadID else {
                        return
                    }

                    guard let selectedImage = UIImage(data: data) else {
                        await MainActor.run {
                            pickerTask = nil
                            onPickerFailure("LeanCheck couldn't read that image. Try another photo.")
                        }
                        return
                    }

                    await MainActor.run {
                        image = selectedImage
                        pickerItem = nil
                        pickerTask = nil
                    }
                } catch is CancellationError {
                    await MainActor.run {
                        pickerTask = nil
                    }
                    return
                }
            }
        }
        .onDisappear {
            pickerTask?.cancel()
            pickerTask = nil
        }
    }
}

private struct CaptureHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Check-In")
                .font(AppTypography.display(32, weight: .medium))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Two simple steps: basic details first, then three clear photos.")
                .font(AppTypography.sans(14))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

private struct BioInputField<Content: View>: View {
    let label: String
    let content: Content

    init(label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(AppTypography.sans(10, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            content
                .font(AppTypography.display(22, weight: .medium))
                .foregroundStyle(AppTheme.textPrimary)
                .tint(AppTheme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppTheme.raisedBackground)
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.heroEdge, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct MeasurementSystemSelector: View {
    @Binding var selection: MeasurementSystem

    var body: some View {
        HStack(spacing: 8) {
            ForEach(MeasurementSystem.allCases) { system in
                Button {
                    selection = system
                } label: {
                    Text(system.title)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(FilterChipButtonStyle(isSelected: selection == system))
            }
        }
    }
}

private struct SexOptionSelector: View {
    @Binding var selection: SexOption

    private var displayOptions: [SexOption] {
        [.female, .male, .unspecified]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sex")
                .font(AppTypography.sans(10, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 8) {
                ForEach(displayOptions) { option in
                    Button {
                        selection = option
                    } label: {
                        Text(option == .unspecified ? "Prefer not to say" : option.title)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(FilterChipButtonStyle(isSelected: selection == option))
                }
            }
        }
    }
}

private struct FilterChipButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(13, weight: .medium))
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? AppTheme.accentDim.opacity(configuration.isPressed ? 0.24 : 0.16) : AppTheme.raisedBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? AppTheme.accent.opacity(0.35) : AppTheme.heroEdge, lineWidth: 1)
            }
            .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.textSecondary)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct CaptureStepHeader: View {
    let title: String
    let detail: String
    let completedSegments: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(AppTypography.sans(13, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text(detail)
                    .font(AppTypography.sans(13, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(spacing: 8) {
                ForEach(0..<2, id: \.self) { index in
                    Capsule()
                        .fill(index < completedSegments ? AppTheme.textPrimary : AppTheme.divider)
                }
            }
            .frame(height: 3)
        }
    }
}

private struct CameraCaptureView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss

    @Binding var image: UIImage?

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        controller.cameraCaptureMode = .photo
        return controller
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(image: $image, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        @Binding private var image: UIImage?
        private let dismiss: DismissAction

        init(image: Binding<UIImage?>, dismiss: DismissAction) {
            _image = image
            self.dismiss = dismiss
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            image = info[.originalImage] as? UIImage
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}
