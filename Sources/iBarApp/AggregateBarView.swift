import SwiftUI

struct AggregateBarView: View {
    @ObservedObject var viewModel: AggregateBarViewModel

    var body: some View {
        HStack(spacing: 7) {
            Button {
                viewModel.openSettings()
            } label: {
                Image(nsImage: viewModel.applicationIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .frame(width: 40, height: 40)
                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(AggregateIconButtonStyle())
            .help("打开 ibar_new 设置")
            .accessibilityLabel("打开 ibar_new 设置")
            .accessibilityIdentifier("ibar_new.openSettings")

            Divider()
                .frame(height: 28)
                .opacity(0.45)

            Group {
                if !viewModel.hasAccessibilityPermission {
                    Label("授权辅助功能后可操作图标", systemImage: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                } else if viewModel.items.isEmpty {
                    Text("此区域暂无隐藏图标")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 6) {
                            ForEach(viewModel.items) { item in
                                Button {
                                    viewModel.click(item)
                                } label: {
                                    Image(nsImage: viewModel.icon(for: item))
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 28, height: 28)
                                        .frame(width: 40, height: 40)
                                        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                }
                                .buttonStyle(AggregateIconButtonStyle())
                                .help(item.displayName)
                                .accessibilityLabel(item.displayName)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 9)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 7)
        .frame(minWidth: 170, maxWidth: .infinity, minHeight: 58, maxHeight: 58)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.black.opacity(0.22))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.2), lineWidth: 0.8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .alert(
            "无法打开图标",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("好", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "未知错误")
        }
    }
}

private struct AggregateIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(.white.opacity(configuration.isPressed ? 0.2 : 0.06))
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
