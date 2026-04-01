import SwiftUI

struct LocalPhotoView: View {
    let relativePath: String
    let photoStorage: PhotoStorage
    var height: CGFloat = 160

    var body: some View {
        Group {
            if let image = photoStorage.image(for: relativePath) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle()
                    .fill(AppTheme.tertiaryBackground)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                }
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
