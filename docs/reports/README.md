# Báo cáo kiểm thử local

Các báo cáo được tạo tại máy phát triển ngày 10/12/2026.

| Báo cáo | Phạm vi | Kết quả |
| --- | --- | --- |
| [Gitleaks](gitleaks-report.json) | Lịch sử HEAD, 4 commit | 0 finding |
| [Semgrep](semgrep-report.json) | `app/`, rule packs Python và OWASP cùng custom rules | 0 finding |
| [Trivy](trivy-report.json) | Image `devsecops-demo:local`, Alpine và gói Python | 0 HIGH/CRITICAL |
| [ZAP HTML giai đoạn 7](zap-phase7-report.html), [ZAP JSON giai đoạn 7](zap-phase7-report.json) | Baseline sau khi cập nhật header, 8 URL | 66 PASS, 2 WARN, 0 FAIL |
| [ZAP HTML trước thay đổi](zap-report.html), [ZAP JSON trước thay đổi](zap-report.json) | Baseline dùng để so sánh, 8 URL | 65 PASS, 3 WARN, 0 FAIL |

Giai đoạn 10 chạy lại Gitleaks, Semgrep và Trivy, đồng thời xác nhận báo cáo ZAP giai đoạn 7 vẫn áp dụng cho stack local. [Kết quả tích hợp và vị trí báo cáo mới](../TESTING.md#kiểm-thử-tích-hợp-giai-đoạn-10)

[Bản trích xuất chứng cứ bàn giao](local-verification-evidence.md) giữ kết quả ca lỗi của scanner, các marker rollout và số ca mô phỏng workflow được ghi nhận trước đó. File chỉ chứa kết quả đã chọn, không chứa chuỗi fixture, nội dung source trích từ finding hoặc log gốc.

Bản Trivy lưu trong Git giữ kết quả quét và các định danh image, bỏ trường `Metadata.ImageConfig` chứa lịch sử build. Báo cáo gốc và fixture kiểm thử được giữ trong `.tools/verification/reports/` trên máy phát triển. Các lần chạy CI tạo artifact riêng cho commit được kiểm tra.
