# DevSecOps Project

Dự án dùng một ứng dụng FastAPI để minh họa quy trình DevSecOps từ kiểm thử mã nguồn đến xác minh phiên bản đang chạy. Trang chủ hiển thị trạng thái, môi trường và phiên bản. API `/api/health` cung cấp thông tin để kiểm tra deployment và rollback.

Phiên bản bàn giao đã qua kiểm thử tích hợp local. GitHub Actions, Docker Hub và Ubuntu runner thật sẽ được kiểm chứng ở giai đoạn 12. [Trạng thái và checklist bàn giao](docs/PROJECT_STATUS.md)

## Kiến trúc và công nghệ

```text
Trình duyệt → Nginx :80 → FastAPI/Uvicorn :8000
GitHub Actions → Docker Hub → Docker Compose trên Ubuntu
```

FastAPI dùng Jinja2 và HTML/CSS cho trang chủ. Nginx làm reverse proxy và bổ sung HTTP security headers. Docker đóng gói ứng dụng, Docker Compose quản lý hai service trên cùng mạng nội bộ và chỉ publish cổng Nginx. GitHub Actions điều phối pytest, Gitleaks, Semgrep, Trivy và OWASP ZAP.

## Cấu trúc và phân công

```text
.github/workflows/   GitHub Actions workflow
app/                 FastAPI, router, service, template và CSS
deploy/              Docker Compose, Nginx và Bash scripts
security/            Quy tắc Gitleaks, Semgrep, Trivy và ZAP
tests/               Automated Testing bằng pytest
docs/                Tiến độ, hướng dẫn kiểm thử và báo cáo local
Dockerfile           Image ứng dụng
requirements.txt     Dependency runtime
requirements-dev.txt Dependency runtime và kiểm thử
Makefile             Lệnh tắt cho build, chạy local và pytest
AGENTS.md            Quy ước làm việc trong repository
```

| Thành viên | Phạm vi | Đường dẫn |
| --- | --- | --- |
| TV1 | FastAPI, pytest, Docker, Nginx, CI/CD và Ubuntu Runner | [app](app/) · [tests](tests/) · [deploy](deploy/) · [workflow](.github/workflows/devsecops-pipeline.yml) |
| TV2 | Gitleaks và kiểm thử secret scanning | [Gitleaks](security/gitleaks/) |
| TV3 | Semgrep và quy tắc SAST nội bộ | [Semgrep](security/semgrep/) |
| TV4 | Trivy và Security Gate của Docker image | [Trivy](security/trivy/) |
| TV5 | OWASP ZAP Baseline và báo cáo | [ZAP](security/zap/) · [Báo cáo](docs/reports/README.md) |

## Cài đặt và chạy local trên Windows

Cần Git, PowerShell và Python 3.12, gồm Python Launcher `py`. Để chạy bằng container, cần Docker Desktop ở chế độ Linux containers và Docker Compose hỗ trợ `up --wait`. Các lệnh dưới đây chạy tại thư mục gốc repository.

### Clone, tạo môi trường và chạy pytest

```powershell
git clone https://github.com/Higanbana-t/devsecops-project.git
Set-Location devsecops-project
py -3.12 -m venv .venv
./.venv/Scripts/python.exe -m pip install -r requirements-dev.txt
./.venv/Scripts/python.exe -m pip check
./.venv/Scripts/python.exe -m pytest -q
```

Dùng bản mã nguồn bàn giao nếu các thay đổi nghiệm thu vẫn ở working tree local. Lệnh clone lấy phiên bản hiện có trên GitHub. Bộ pytest hiện có 6 test bao phủ trang chủ, health, cấu hình phiên bản mặc định và ghi đè, CSS, tài liệu API và tuyến 404. [Kịch bản và kết quả kiểm thử](docs/TESTING.md)

### Chạy trực tiếp FastAPI

```powershell
./.venv/Scripts/python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Mở `http://127.0.0.1:8000/`. Dùng PowerShell khác để gọi `Invoke-RestMethod http://127.0.0.1:8000/api/health`. Các tuyến tài liệu là `/docs`, `/redoc` và `/openapi.json`. Dừng Uvicorn bằng Ctrl+C.

### Chạy Docker Compose và Nginx

Các lệnh dưới đây dùng project và image tag riêng cho lượt chạy này.

```powershell
$env:COMPOSE_PROJECT_NAME = 'devsecops-local'
$env:HTTP_BIND = '127.0.0.1'
$env:HTTP_PORT = '8080'
$env:IMAGE_REF = 'devsecops-demo:workstation'
docker build --build-arg APP_VERSION=local -t $env:IMAGE_REF .
docker compose -f deploy/docker-compose.yml config --quiet
docker compose -f deploy/docker-compose.yml up -d --wait
docker compose -f deploy/docker-compose.yml ps
Invoke-RestMethod http://127.0.0.1:8080/api/health
docker compose -f deploy/docker-compose.yml logs --tail 30
```

Mở `http://127.0.0.1:8080/`, `/docs` hoặc `/redoc`. Nginx thêm CSP, X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy và CORP. Trang chủ, health và phản hồi 404 dùng `no-store`. CSS công khai có TTL 300 giây.

Khi muốn dừng đúng stack vừa tạo, chạy trong cùng phiên PowerShell:

```powershell
docker compose -p devsecops-local -f deploy/docker-compose.yml down
```

## CI/CD và Security Gate

```mermaid
flowchart TD
    Start["Push nhánh, PR vào main hoặc workflow_dispatch"]
    Start --> Tests["Automated Testing"]
    Start --> GL["Gitleaks"]
    Start --> SG["Semgrep"]
    Tests --> Build["Build Docker image theo SHA"]
    GL --> Build
    SG --> Build
    Build --> TV["Trivy Security Gate"]
    TV --> Publish["Push Docker Hub và ghi nhận digest"]
    Publish --> Deploy["Deploy theo digest trên Ubuntu"]
    Deploy --> Health["Health check và xác minh SHA"]
    Health --> ZAP["OWASP ZAP Baseline"]
```

Ba job đầu có thể chạy song song. Build bắt đầu khi cả ba qua. Publish, deploy và DAST yêu cầu push lên main được bảo vệ, hoặc đáp ứng ngoại lệ demo bên dưới. Push nhánh khác, PR vào `main` và `workflow_dispatch` thực hiện phần kiểm thử và build/quét. Workflow nhóm concurrency theo sự kiện và ref để một lượt push `main` đang chạy có thể hoàn tất cả deploy lẫn DAST trước lượt tiếp theo. Trước publish và ngay trước deploy, workflow hỏi GitHub về HEAD hiện tại của `main` và chặn nếu SHA đã cũ hoặc API không xác minh được. Rollback có chủ đích vẫn thực hiện bằng script rollback. Các lần chạy tạo từ workflow cũ trước khi có chốt này cần kiểm soát riêng.

| Công cụ | Phạm vi và chính sách | Artifact |
| --- | --- | --- |
| Gitleaks 8.30.1 | Rule mặc định, quét các commit tới được từ HEAD checkout, redact 100%. Finding làm job fail. | `gitleaks-report` |
| Semgrep 1.189.0 | Quét `app/` bằng `p/python`, `p/owasp-top-ten` và custom rules cho `eval`, `exec`, `FastAPI(debug=True)`. Workflow dùng `--error --strict`. | `semgrep-report` |
| Trivy 0.77.0 | Quét archive của image vừa build, gồm gói OS và thư viện. Chặn HIGH/CRITICAL, gồm cả finding chưa có bản vá. File ignore hiện không có ngoại lệ CVE. | `trivy-report` |
| ZAP 2.17.1 | Spider và phân tích thụ động qua Nginx sau deploy. Exit 1 làm DAST fail vì finding, exit 2 ghi WARN và yêu cầu đủ báo cáo. Mã lỗi kỹ thuật làm job fail. | `zap-report` |

Build, `docker save` để quét và push dùng cùng tag `$IMAGE_NAME:$GITHUB_SHA` trong một job. Image ghi SHA vào `APP_VERSION` và nhãn revision. Job publish kiểm tra digest rồi truyền `IMAGE_REF` cho deploy trong cùng workflow run. ZAP chạy sau deployment và health check đúng SHA.

## Deployment, health check và rollback trên Ubuntu

Runner Linux self-hosted cần Bash, curl, Python 3, Docker Engine, Compose hỗ trợ `up --wait` và quyền truy cập registry. Workflow dùng runner label `self-hosted` và `linux`, environment `production` cho job deploy. Deploy và ZAP cần cùng host. Ở giai đoạn 12.7, xác minh runner hiện có và chọn đúng một runner đủ điều kiện, hoặc gắn một label riêng như `devsecops-production` cho đúng một runner rồi áp dụng cùng bộ label cho hai job. Docker Hub dùng `DOCKERHUB_USERNAME` và `DOCKERHUB_TOKEN` ở bước publish.

### Docker Hub và CD demo

Trong Settings → Secrets and variables → Actions, đặt repository variable `DOCKERHUB_IMAGE` theo dạng `namespace/repository`. Repo demo dùng `duy2804/devsecops-demo`, còn repo nhóm dùng namespace riêng. Khi biến trống, CI build và quét `devsecops-app-ci:$GITHUB_SHA`; publish sẽ báo lỗi trước khi đăng nhập. Thêm `DOCKERHUB_USERNAME` (Docker ID) và `DOCKERHUB_TOKEN` (Access Token có hạn, Read & Write) vào repository secrets. Ubuntu có thể pull image demo public theo digest mà không cần đăng nhập.

Chỉ repository private `NguyenVanDuy-28/devsecops-testing` có thể bật ngoại lệ cho GitHub Free bằng repository variable `ENABLE_DEMO_CD` giá trị `true`. Ngoại lệ chỉ áp dụng cho push lên `main`. Giới hạn quyền ghi và sửa workflow cho người tin cậy. Environment `production` vẫn được khai báo; demo không dựa vào environment secrets hoặc protection rules. Chỉ bật ngoại lệ khi runner Ubuntu đã được cách ly và sẵn sàng. Repository nhóm tiếp tục yêu cầu `main` được bảo vệ.

Workflow đặt `COMPOSE_PROJECT_NAME=devsecops-production`. Trước lần áp dụng đầu tiên trên Ubuntu, kiểm kê Compose project cũ và service đang giữ cổng Nginx. Workflow chặn rollout nếu còn container mang project label `deploy`. Lập phương án chuyển đổi stack cũ sau khi xác minh host và được phép. Lượt thử local có thể đặt tên riêng bằng `COMPOSE_PROJECT_NAME`.

Deploy pull theo digest, chờ cả app và Nginx healthy trong Compose rồi kiểm tra JSON từ `/api/health` qua Nginx. `compose up --wait` giới hạn 75 giây. HTTP health check mặc định thử tối đa 12 lần, timeout 5 giây mỗi request và nghỉ 2 giây giữa các lần.

Trước rollout, script lưu image ID đang healthy vào tag rollback theo Compose project và ghi nhận phiên bản từ health. Rollout lỗi sẽ thử phục hồi image đó và xác minh đúng phiên bản cũ. Deploy vẫn trả lỗi sau khi rollback thành công, vì vậy DAST bị bỏ qua. Nếu chưa có phiên bản healthy, script dừng stack lỗi.

Ví dụ Ubuntu Bash dùng để kiểm tra phiên bản sau khi có deployment được phép:

```bash
read -r -p 'Commit SHA cần xác minh: ' expected_version
bash deploy/scripts/health-check.sh "$expected_version"
```

Khi được phép rollback thủ công trên máy triển khai, chạy `bash deploy/scripts/rollback.sh` từ repository với cùng Compose project name và HTTP port đã dùng khi triển khai. Script nhận phiên bản kỳ vọng làm đối số tùy chọn. Tag rollback nằm trên chính host đó.

## Báo cáo và giới hạn

Xem báo cáo từ máy phát triển trong [docs/reports](docs/reports/README.md). Với một workflow run trên GitHub, mở **Actions → workflow run → Artifacts**. Upload được thử khi scanner thành công hoặc thất bại nếu báo cáo đã được tạo. Gitleaks, Semgrep và Trivy có JSON. ZAP có HTML, JSON và log Baseline. Job ZAP yêu cầu crawl có URL và log ghi kết quả cho đủ rule bắt buộc, kể cả rule PASS.

- Stack local dùng HTTP. Swagger UI và ReDoc phụ thuộc tài nguyên CDN.
- Trivy đánh giá image FastAPI theo database và bộ lọc tại thời điểm quét. Image Nginx chưa thuộc phạm vi gate và base image Python dùng tag chưa ghim digest. Semgrep registry rules cũng có thể thay đổi.
- ZAP Baseline giai đoạn 7 còn hai nhóm WARN về cache và COEP/COOP. Rollback phục hồi image ứng dụng trong cấu hình hạ tầng hiện tại.
- Quyền GitHub, Docker Hub, branch protection, runner access và quy trình kiểm soát rerun commit cũ cần được xác minh trước lượt CI/CD thực tế. [Checklist giai đoạn 12](docs/PROJECT_STATUS.md#checklist-giai-đoạn-12)
