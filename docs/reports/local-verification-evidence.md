# Chứng cứ nghiệm thu local

Bản trích xuất chọn lọc từ kết quả đã chạy ngày 10/12/2026. Số finding, rule và severity được đối chiếu với JSON hiện có. Exit code và kết quả HTTP lấy từ các lượt nghiệm thu đã ghi trong tài liệu. File này không thay thế báo cáo của công cụ.

## Ca kiểm thử scanner

| Công cụ và ca | Kết quả đã ghi nhận | Exit |
| --- | --- | ---: |
| Gitleaks, lịch sử sạch | 0 finding | 0 |
| Gitleaks, snapshot sạch | 0 finding | 0 |
| Gitleaks, token tổng hợp cách ly | 1 finding `github-pat`. Đã xác nhận redact trong JSON và log verbose | 1 |
| Gitleaks, xóa file fixture ở commit tiếp theo | 1 finding `github-pat` còn trong lịch sử HEAD | 1 |
| Gitleaks, ref cách ly tạo từ commit sạch | 0 finding | 0 |
| Semgrep, fixture eval | 1 finding `python-dynamic-evaluation`, ERROR, dòng 1 | 1 |
| Semgrep, fixture exec | 1 finding `python-dynamic-evaluation`, ERROR, dòng 1 | 1 |
| Semgrep, fixture FastAPI debug | 1 finding `fastapi-debug-enabled`, ERROR, dòng 3 | 1 |
| Trivy, fixture urllib3 1.26.4 | 8 HIGH và 0 CRITICAL, gồm CVE-2021-33503. Bản sửa cho CVE này là 1.26.5 | 1 |

Nguồn kiểm tra gồm các JSON fixture Gitleaks giai đoạn 4, Semgrep giai đoạn 5 và Trivy giai đoạn 6. Bản trích xuất chỉ dùng mã rule/CVE, số lượng, severity, phiên bản và dòng của fixture. Các kết quả ZAP được lưu riêng dưới dạng báo cáo đầy đủ. [Mục lục báo cáo](README.md)

## Dấu hiệu trong log rollout

| Ca local | Dòng hoặc dấu hiệu đã đối chiếu trong log | Exit deploy |
| --- | --- | ---: |
| Deploy lần đầu | `Healthy revision: local-check` | 0 |
| Nâng cấp | `Healthy revision: rollback-candidate` | 0 |
| Cùng digest, sai phiên bản kỳ vọng | `already running revision rollback-candidate, expected wrong-version` | 1 |
| Digest khác, sai phiên bản kỳ vọng | Health check báo sai kỳ vọng, sau đó `Healthy revision: rollback-candidate` | 1 |
| Image mới unhealthy | Compose báo app unhealthy, sau đó `Healthy revision: rollback-candidate` | 1 |
| Deploy lần đầu với image unhealthy | `No healthy app was running before deployment. Stopping the failed stack.` | 1 |
| Compose rollback lỗi mô phỏng | `Automatic rollback failed`. HTTP vẫn healthy với phiên bản mới bị từ chối | 1 |

Hai ca tự phục hồi được xác minh thêm bằng HTTP 200 và đúng phiên bản cũ. Dấu hiệu trên lấy từ các log rollout giai đoạn 8 đã đối chiếu lại. [Phương pháp kiểm thử](../TESTING.md#nghiệm-thu-deployment-và-rollback)

## Kiểm thử workflow

Giai đoạn 9–10 ghi nhận 6 ca trigger/ref, 8 ca lỗi phụ thuộc và 16 ca Bash với lệnh giả lập. Local cũng chạy pytest 6/6, actionlint, kiểm tra cú pháp Bash và `git diff --check`. Chuỗi GitHub-hosted runner, registry Docker Hub, artifact upload và Ubuntu thật còn chờ giai đoạn 12. [Ma trận workflow](../TESTING.md#ma-trận-chặn-pipeline)
