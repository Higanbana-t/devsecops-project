# Bàn giao DevSecOps

## Nhận mã nguồn và chạy local

Sau khi người bàn giao xác nhận nhánh `duy` đã được push, lấy đúng nhánh và đối chiếu SHA với biên bản bàn giao.

```powershell
git clone --branch duy --single-branch https://github.com/Higanbana-t/devsecops-project.git
Set-Location devsecops-project
git rev-parse HEAD
py -3.12 -m venv .venv
./.venv/Scripts/python.exe -m pip install -r requirements-dev.txt
./.venv/Scripts/python.exe -m pytest
./.venv/Scripts/python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Dùng [README](../README.md) để chạy thêm Docker Compose và Nginx bằng project local riêng. Xem [TESTING](TESTING.md) và [báo cáo bảo mật](reports/README.md) để đối chiếu bằng chứng.

## GitHub Actions và Docker Hub

| Loại | Tên | Chuẩn bị |
| --- | --- | --- |
| Repository Variable | `DOCKERHUB_IMAGE` | Image của nhóm theo dạng `namespace/repository`. |
| Repository Secret | `DOCKERHUB_USERNAME` | Docker ID có quyền publish. |
| Repository Secret | `DOCKERHUB_TOKEN` | Access Token có thời hạn, quyền Read & Write, không cần Delete. |
| Token tự cấp | `GITHUB_TOKEN` | Workflow dùng `contents: read` để checkout và kiểm tra HEAD. |

Khai báo Variables và Secrets trong Settings → Secrets and variables → Actions. Chỉ nhập token qua giao diện GitHub. Với image private, cấu hình quyền pull chỉ đọc riêng cho tài khoản chạy service trên Ubuntu. Nếu dùng image public, runner có thể pull theo digest không cần đăng nhập.

Bảo vệ `main`, yêu cầu PR review và các check `automated-tests`, `gitleaks-scan`, `semgrep-scan`, `build-and-push`. Xác nhận gói GitHub hỗ trợ environment `production` và giới hạn environment vào ref tin cậy. Publish, Deploy và DAST chỉ đủ điều kiện ở push protected main. Kiểm tra CI trên `duy` hoặc PR trước. Chỉ thực hiện push vào main trong cửa sổ triển khai đã được duyệt.

## Ubuntu Self-Hosted Runner và triển khai

- Chuẩn bị Bash, Git, curl, Python 3, GNU timeout, Docker Engine và Compose hỗ trợ `up --wait`. Kiểm tra quyền Docker của user chạy systemd runner, dung lượng Docker và quyền ghi workspace/`RUNNER_TEMP`.
- Giới hạn runner cho workflow tin cậy. Deploy và ZAP đều dùng `[self-hosted, linux]`, nên chỉ một host được phép khớp hoặc cả hai job cùng dùng một label riêng chỉ gắn cho host triển khai.
- Kiểm kê project `deploy` cũ và cổng Nginx trước khi triển khai. Workflow dùng `devsecops-production`, mặc định Nginx bind cổng 80. FastAPI dùng cổng 8000 nội bộ. Kiểm tra DNS, HTTPS outbound đến GitHub, artifact endpoints và Docker Hub.
- Khi có run được phép, lưu commit SHA, tag, digest và tên runner. Xác nhận digest đã publish được Deploy pull, Compose healthy và `/api/health` trả đúng SHA qua Nginx. Kiểm tra SHA phải vẫn là HEAD của `main` trước Publish và Deploy.

## Tiếp tục DAST và Rollback

**DAST chưa nghiệm thu.** Run #9 timeout khi đang pull. Run #10 dùng cache, scanner exit 137 và upload artifact timeout. Đo riêng trên Ubuntu cho thấy `java -version` mất 1 phút 59 giây và `zap.sh -version` mất 6 phút 15 giây, có dấu hiệu CPU saturation. Kiểm tra thêm tải CPU, steal, bộ nhớ, I/O, log kernel/Docker và thời gian upload trước khi xác định nguyên nhân hoặc chỉnh tài nguyên.

Dùng ZAP Baseline 2.17.1 qua loopback trong network namespace Nginx. Theo dõi thời gian từ chuẩn bị image đến upload. Xác nhận crawl có URL, đủ 7 rule và artifact chứa HTML, JSON, log cùng run. Giữ nguyên policy khi xử lý WARN/FAIL.

**Rollback trên Ubuntu chưa nghiệm thu.** Trên project/port cô lập đã được cấp phép, triển khai phiên bản A theo digest và xác minh health. Triển khai phiên bản B với SHA kỳ vọng cố tình sai để tạo lỗi health/version, rồi xác nhận script trả lỗi và `/api/health` quay về A. Lưu digest, exit code và phiên bản thực tế trước/sau. Kiểm tra cả ca triển khai lần đầu thất bại và ca rollback thất bại nếu môi trường cho phép. Khi gọi script rollback thủ công, đặt đúng `COMPOSE_PROJECT_NAME`, `HTTP_PORT` và phiên bản mong đợi. Rollback phục hồi image app, còn cấu hình Nginx và hạ tầng cần quy trình khôi phục riêng.
