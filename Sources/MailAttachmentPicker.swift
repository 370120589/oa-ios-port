import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import ImageIO

struct MailAttachmentPicker: View {
    @Binding var files: [MailFile]
    @Binding var importing: Bool
    @Binding var error: String?
    @State private var pickingFiles = false
    @State private var photos: [PhotosPickerItem] = []

    private var total: Int { files.reduce(0) { $0 + $1.data.count } }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 18) {
                Button { pickingFiles = true } label: {
                    Label("文件", systemImage: "paperclip")
                }
                PhotosPicker(selection: $photos, matching: .images) {
                    Label("照片", systemImage: "photo")
                }
                Spacer()
                if importing {
                    ProgressView()
                } else {
                    Text("\(files.count) 个 · \(String(format: "%.2f", Double(total) / 1048576)) / 10 MB")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if !files.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(files) { file in
                            HStack {
                                Text(file.name).lineLimit(1).truncationMode(.middle)
                                Spacer()
                                Text(ByteCountFormatter.string(fromByteCount: Int64(file.data.count), countStyle: .file))
                                    .font(.caption).foregroundStyle(.secondary)
                                Button {
                                    files.removeAll { $0.id == file.id }
                                    error = nil
                                } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                                        .frame(width: 40, height: 40)
                                }.accessibilityLabel("移除 \(file.name)")
                            }
                        }
                    }
                }
                .frame(height: CGFloat(min(3, files.count)) * 40)
            }
        }
        .disabled(importing)
        .font(.subheadline)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color.white)
        .fileImporter(isPresented: $pickingFiles, allowedContentTypes: [.data], allowsMultipleSelection: true) { result in
            importing = true
            error = nil
            Task { @MainActor in
                defer { importing = false }
                do {
                    let urls = try result.get()
                    let added = try await MailFile.read(urls, remaining: MailFile.limit - total)
                    files.append(contentsOf: added)
                } catch { self.error = error.localizedDescription }
            }
        }
        .onChange(of: photos) { selection in
            guard !selection.isEmpty else { return }
            importing = true
            error = nil
            Task { @MainActor in
                defer { photos = []; importing = false }
                do {
                    var space = MailFile.limit - total
                    var added = [MailFile]()
                    for photo in selection {
                        guard let data = try await photo.loadTransferable(type: Data.self),
                              let source = CGImageSourceCreateWithData(data as CFData, nil),
                              let type = CGImageSourceGetType(source),
                              let ext = UTType(type as String)?.preferredFilenameExtension else {
                            throw SoapError.transport("无法读取照片，请从文件中添加")
                        }
                        let name = "照片-\(UUID().uuidString.prefix(8)).\(ext)"
                        added.append(try MailFile(name: name, data: data, remaining: space))
                        space -= data.count
                    }
                    files.append(contentsOf: added)
                } catch { self.error = error.localizedDescription }
            }
        }
    }
}
