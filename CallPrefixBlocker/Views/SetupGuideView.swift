import SwiftUI
import UIKit

struct SetupGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Bật chặn cuộc gọi trên iPhone")
                        .font(.title2.bold())

                    Text("Apple yêu cầu người dùng cấp quyền một lần trong Cài đặt hệ thống để ứng dụng có thể chặn cuộc gọi tự động qua CallKit.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    stepCard(
                        number: "1",
                        title: "Mở ứng dụng Cài đặt (Settings)",
                        detail: "Trên iOS 18+: vào Cài đặt → Ứng dụng (Apps) → Điện thoại (Phone).\nTrên iOS 16–17: vào Cài đặt → Điện thoại (Phone)."
                    )

                    stepCard(
                        number: "2",
                        title: "Chọn \"Chặn cuộc gọi & ID\"",
                        detail: "Tiếng Anh: \"Call Blocking & Identification\"."
                    )

                    stepCard(
                        number: "3",
                        title: "Bật công tắc cho \"Chặn Đầu Số\"",
                        detail: "Gạt nút sang màu xanh lá. Sau đó quay lại ứng dụng này — mọi đầu số như 028710** sẽ tự động bị iPhone chặn hoàn toàn (không đổ chuông)."
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Label("Lưu ý kỹ thuật", systemImage: "info.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.blue)
                        Text("• Khi số thuộc đầu số 028710** gọi đến, iPhone sẽ tự động từ chối ngay ở tầng hệ điều hành mà không làm phiền bạn.\n• Dữ liệu hoàn toàn lưu nội bộ trên máy, không gửi danh bạ hay lịch sử cuộc gọi lên mạng.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Mở Cài đặt iPhone", systemImage: "gearshape.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Hướng dẫn kích hoạt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func stepCard(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Color.accentColor)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
