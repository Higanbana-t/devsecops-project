# Kiểm thử DevSecOps

## Phase 13A — Bằng chứng CD và công việc còn lại

| Ca | Kết quả và phạm vi |
| --- | --- |
| Full CD #9 (48926406732) | CI, Security Gates, Publish, truyền digest, Deploy và health đúng SHA PASS trong môi trường thử nghiệm riêng. DAST bị hủy do job timeout khi pull image. Chỉ có log, thiếu HTML, JSON và bằng chứng crawl. |
| Full CD #10 | ZAP dùng cache nhưng scanner exit 137 và upload artifact timeout. DAST chưa nghiệm thu. Exit 137 cho biết tiến trình bị kill, chưa đủ để quy kết OOM. |
| Đo độc lập trên Ubuntu | `java -version` mất 1 phút 59 giây, `zap.sh -version` mất 6 phút 15 giây. Có dấu hiệu CPU saturation. Còn cần đo tải, CPU steal, áp lực bộ nhớ và I/O cùng thời điểm. |
| Rollback | 7 ca local Phase 8 PASS. Rollback trên Ubuntu vẫn chờ kiểm thử và thu bằng chứng health đúng phiên bản cũ. |

Tách thời gian pull, scan và upload khi chẩn đoán lần chạy tiếp theo. Chỉ nghiệm thu ZAP khi crawl có URL, đủ 7 rule và log, HTML, JSON thuộc cùng run. Giữ các mức cảnh báo hiện hành. [Các bước tiếp tục](HANDOVER.md)

## Nghiệm thu Security Gate trên GitHub Actions giai đoạn 12.5

Kết quả thực tế từ repository private `NguyenVanDuy-28/devsecops-testing` (remote `testing`), dùng GitHub-hosted Runner. Theo thông tin nghiệm thu, repository thử nghiệm không có Self-Hosted Runner, Repository Secrets hoặc Environment Secrets. Kết quả dựa trên Artifact JSON và ảnh GitHub Actions do người dùng cung cấp.

| Workflow và thời gian | Nhánh và commit | Job trước gate | Kết quả gate và bằng chứng |
| --- | --- | --- | --- |
| #1, 1 phút 16 giây | `duy`, `3582e8e1231ae02ed1e6a4084025eccfb4ad8cc6` | CI sạch | Workflow `success`. |
| #2, 29 giây | `duy-test-gitleaks`, `a4fa1dc` | Pytest và Semgrep thành công | Gitleaks exit 1, 1 finding `github-pat`, `Secret` và `Match` đều `REDACTED`. Build, Deploy và DAST bị bỏ qua. [Run 48745275972](https://github.com/NguyenVanDuy-28/devsecops-testing/actions/runs/48745275972) |
| #3, 40 giây | `duy-test-semgrep`, `accb94ccf45af9b5117af31df5b05b9f190cc001` | Pytest và Gitleaks thành công | Semgrep 1.189.0 quét 8 file, thực thi 159 rule, exit 1, 1 blocking finding, 0 lỗi scanner. JSON ghi `security.semgrep.fastapi-debug-enabled`, severity `ERROR`, `app/semgrep_gate_fixture.py:3`. Build, Deploy và DAST bị bỏ qua. [Run 48751087469](https://github.com/NguyenVanDuy-28/devsecops-testing/actions/runs/48751087469) |
| #4, 1 phút 22 giây | `duy-test-trivy`, `0dc661df86ace7221b2f008b37a5697509235fb4` | Pytest, Gitleaks, Semgrep và Docker Build thành công | Trivy exit 1. JSON ghi 8 HIGH, 0 CRITICAL, toàn bộ thuộc `urllib3 1.26.4`. Image tag khớp SHA thử nghiệm. Có 3 artifact. Publish, Deploy và DAST bị bỏ qua. [Run 48753663665](https://github.com/NguyenVanDuy-28/devsecops-testing/actions/runs/48753663665) |

Ba run fixture có kết luận workflow `failure` đúng kỳ vọng. Mỗi ca đạt nghiệm thu vì log và JSON chỉ ra vi phạm dự kiến tại đúng gate. Nếu lỗi tải rule, lỗi tải DB, lỗi khởi chạy công cụ hoặc thiếu JSON cần để đối chiếu, phân loại là lỗi kỹ thuật hoặc thiếu bằng chứng; trạng thái `failure` đơn lẻ không đủ để nghiệm thu gate.

Ghi nhận cảnh báo Node.js 20 deprecated ở một số Actions và cảnh báo của Trivy về thông tin EOL Alpine 3.25. Các run này chỉ nghiệm thu CI và Security Gate trên GitHub-hosted Runner. Docker Hub, Ubuntu, deployment thật và OWASP ZAP trên GitHub Actions vẫn chờ kiểm chứng.


## Kiểm thử chốt phát hành giai đoạn 12.2

| Phép thử | Kết quả local |
| --- | --- |
| Chốt HEAD bằng API giả lập | 5 ca qua. HEAD trùng cho tiếp tục. SHA cũ, dữ liệu thiếu/sai và lỗi mạng đều fail |
| Xác minh log ZAP | Log thật giai đoạn 7 qua. 13 fixture phân biệt PASS/WARN/FAIL với rule bị bỏ, IGNORE, log rỗng và crawl 0 URL |
| Bash của job ZAP với Docker stub | 8 ca qua. Phân biệt exit 0/1/2/125, từ chối rule thiếu dù exit 0/2, từ chối thiếu HTML dù exit 0/2 |
| Bash của job deploy | 3 ca qua. Chỉ ca SHA hiện tại và không có project cũ gọi script deploy |
| `deploy.sh` và rollback tự động | Ba ca Docker/HTTP stub dùng đúng project `devsecops-production`, project local override và mặc định `deploy`. Tag rollback đúng project, health trả phiên bản cũ và deploy giữ exit 1 |

Đây là kiểm tra log đã có và mô phỏng local. Bằng chứng ZAP cho biết Baseline đã crawl và ghi kết quả từng rule trong tập bắt buộc, không diễn giải PASS thành kết quả trên mọi URL. Cấu hình runner, chuyển đổi project cũ và lưu artifact trên Ubuntu cần kiểm chứng khi được phép.

## Kiểm thử tích hợp giai đoạn 10

Ngày 10/12/2026, chạy trên working tree `devsecops-completion` tại HEAD `575552b`. Trình tự gồm pytest và pip check, kiểm tra tĩnh và Docker config, Gitleaks lịch sử và snapshot, Semgrep, đối chiếu image, Trivy, HTTP và Edge, đối chiếu log ZAP và rollback, rồi mô phỏng workflow. Pytest đạt 6/6 và pip check qua. Chạy scanner tuần tự và giữ nguyên stack local.

- Gitleaks quét lịch sử và snapshot hiện tại, exit 0 và 0 finding. Semgrep dùng `--error --strict`, hai pack registry và custom rules, quét 7 file, exit 0 và 0 finding. Trivy quét OS và Python với bộ lọc HIGH/CRITICAL trên image đang chạy, trả 0 HIGH, 0 CRITICAL và exit 0.
- Đối chiếu báo cáo đã lưu. Gitleaks áp dụng cho cùng lịch sử HEAD, Semgrep cùng phạm vi và kết quả, Trivy cùng config ID và lớp filesystem. Báo cáo ZAP giai đoạn 7 vẫn áp dụng do cùng stack, image, cấu hình proxy, rules và target. [Mục lục báo cáo](reports/README.md)
- Chạy `health-check.sh local-check`, kiểm tra tám tuyến HTTP và Edge headless qua cổng 18082. Bảy tuyến hiện có trả 200, tuyến sai trả 404. Kiểm tra CSP, Permissions-Policy, CORP, Cache-Control và các header cơ bản cùng giao diện.
- Dùng lại báo cáo ZAP và log đủ bảy ca deploy/rollback. Đối chiếu script và cấu hình với thời điểm kiểm thử, xác nhận hai ca tự phục hồi đúng version. Chạy lại 6 ca mô hình trigger, 8 ca lỗi phụ thuộc và 16 ca Bash dùng lệnh giả lập từ giai đoạn 9.
- Báo cáo Gitleaks mới nằm trong `.tools/verification/phase10-gitleaks-yyue7w49/`. JSON Semgrep mới ở `C:/Users/Admin/AppData/Local/Temp/devsecops-phase10-semgrep-e5730ac1304d47e7a322cc091b5445e5.json`. JSON Trivy mới ở `C:/Users/Admin/AppData/Local/Temp/devsecops-phase10-trivy-f3322b51f4ac49c292364213fe7599f7/trivy-report.json`.

Chạy `python -m pytest` trong virtual environment đã cài `requirements-dev.txt`. Kiểm thử bao phủ trang chủ, health API, CSS, OpenAPI, Swagger UI, ReDoc và tuyến không tồn tại. Sau khi chạy Compose theo README, dùng `docker compose -f deploy/docker-compose.yml exec nginx nginx -t` và gọi theo cổng đã cấu hình để kiểm tra HTTP và các header.

## Phạm vi bằng chứng bàn giao

| Phương pháp | Phạm vi đã kiểm chứng | Giới hạn |
| --- | --- | --- |
| FastAPI TestClient và Uvicorn | 6 test tự động, nguồn phiên bản mặc định/ghi đè và HTTP local | TestClient chạy trong tiến trình kiểm thử. Kiểm thử Uvicorn bổ sung giao tiếp HTTP |
| Docker Compose, Nginx và Edge headless | Readiness, reverse proxy, header, CSS và hiển thị tài liệu API | Stack local dùng HTTP. Kiểm tra tài liệu không thực hiện phiên OAuth |
| Gitleaks | Lịch sử tới được từ HEAD, snapshot và fixture có redact | Lịch sử nằm ngoài HEAD và dữ liệu ngoài snapshot không thuộc lượt quét này |
| Semgrep | SAST trên `app/` và fixture tĩnh riêng | Kết quả phụ thuộc rule pack và các mẫu rule. Fixture không được thực thi |
| Trivy | Gói OS và Python trong archive image ứng dụng, bộ lọc HIGH/CRITICAL và fixture urllib3 | Kết quả phụ thuộc vulnerability DB. Báo cáo không dùng để đánh giá image Nginx |
| ZAP Baseline | Spider và phân tích thụ động qua Nginx, đối chiếu báo cáo trước và sau thay đổi header | Phạm vi là những URL spider tìm được. Không dùng active scan hoặc phiên đăng nhập |
| Deploy và rollback | Docker Desktop, registry loopback và kiểm tra HTTP/phiên bản sau rollout | Ca rollback tự thất bại dùng lỗi Compose mô phỏng. Rollback phục hồi image ứng dụng với cấu hình hạ tầng hiện tại |
| GitHub Actions | Rà soát YAML, actionlint và mô phỏng Bash/quan hệ phụ thuộc | Runner, upload artifact và chuỗi publish → deploy → DAST trên hạ tầng thật chưa được chạy |

Mục lục báo cáo lưu hai lượt ZAP và bản trích xuất an toàn từ kết quả fixture, rollout và mô phỏng. [Bằng chứng bàn giao](reports/README.md)

## Nghiệm thu FastAPI và Automated Testing

| Test | Mục đích |
| --- | --- |
| `test_home_displays_status_and_version` | Kiểm tra HTTP 200, HTML, trạng thái, phiên bản từ `APP_VERSION` và liên kết health. |
| `test_health_returns_expected_metadata` | Kiểm tra HTTP 200, JSON, tên dịch vụ, trạng thái, hai biến môi trường ghi đè và timestamp UTC. |
| `test_health_uses_default_version_and_environment` | Xóa hai biến môi trường trong phạm vi test và xác nhận health dùng `1.0.0` và `production`. |
| `test_stylesheet_is_available` | Kiểm tra HTTP 200, kiểu nội dung CSS và selector `.card`. |
| `test_openapi_and_documentation_are_available` | Kiểm tra OpenAPI chứa tuyến health và HTML của Swagger UI, ReDoc tải được. |
| `test_unknown_route_returns_404` | Kiểm tra HTTP 404 và JSON lỗi chuẩn khi gọi API không tồn tại. |

Ngày 10/12/2026, `python -m pytest -v` trong `.venv` cho **6 PASS, 0 FAIL**. `python -m pip check` trả `No broken requirements found.`

Hai lượt kiểm tra trực tiếp qua Uvicorn trả HTTP 200 cho `/`, `/api/health`, `/static/css/style.css`, `/openapi.json`, `/docs`, `/docs/oauth2-redirect` và `/redoc`. `/api/unknown` trả HTTP 404. Trang chủ và health dùng đúng cặp phiên bản và môi trường mặc định `1.0.0` / `production`, rồi đúng cặp ghi đè `phase2-check` / `acceptance`. Cả hai tiến trình Uvicorn đã dừng sau kiểm tra.

## Nghiệm thu Docker và Nginx

Ngày 10/12/2026, dùng stack hiện có ở `http://127.0.0.1:18082`. Đã chạy `docker compose config`, `docker compose ps`, `docker inspect`, `nginx -t` và `docker compose logs` trong cửa sổ kiểm thử. Hai container đều healthy. App dùng UID/GID 1000 và `pip check` trong container qua. Image khớp tệp ứng dụng và requirements tại thời điểm nghiệm thu.

| Tuyến qua Nginx | HTTP | Kết quả |
| --- | --- | --- |
| `/` | 200 | HTML hiển thị `local-check` và trạng thái HEALTHY. |
| `/api/health` | 200 | JSON trả `healthy`, `local-check` và `production`. |
| `/static/css/style.css` | 200 | `text/css` có selector `.card`. |
| `/openapi.json` | 200 | JSON mô tả tuyến health. |
| `/docs`, `/docs/oauth2-redirect`, `/redoc` | 200 mỗi tuyến | Nội dung HTML đúng. Edge hiển thị thao tác health trong Swagger UI và ReDoc. |
| `/api/unknown` | 404 | JSON trả `Not Found`, log FastAPI và Nginx ghi đúng 404. |

| Security header | Giá trị quan sát được |
| --- | --- |
| `X-Frame-Options` | `DENY` |
| `X-Content-Type-Options` | `nosniff` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` |
| `Content-Security-Policy` | Chính sách mặc định `default-src 'self'; base-uri 'none'; object-src 'none'; frame-ancestors 'none'; form-action 'self'`. `/docs`, `/docs/oauth2-redirect` và `/redoc` có chính sách riêng để tải tài nguyên tài liệu cần thiết. |

Bốn header có trên cả HTTP 200 và 404 đã kiểm tra. Edge headless xác nhận CSS được áp dụng và Swagger UI, ReDoc hiển thị mà không có lỗi CSP hoặc lỗi JavaScript. Log của lượt nghiệm thu không có lỗi upstream hay HTTP 5xx.

## Kiểm tra gate theo công cụ

### Nghiệm thu Deployment và Rollback

Dùng hai project Compose cách ly, `devsecops-phase8-rollout` trên cổng 18180 và `devsecops-phase8-first-fail` trên cổng 18181. Registry thử chỉ bind `127.0.0.1:18500`. Dùng lại image `local-check`, `rollback-candidate` và tạo một image nhẹ từ base local để trả 404 cho health endpoint. Các ca gọi `deploy.sh` bằng digest của registry local và đưa phiên bản mong đợi làm đối số thứ hai.

Kiểm tra healthy sau deploy hoặc rollback bằng request HTTP trực tiếp tới Nginx và so sánh cả `status` lẫn `version`. Ca rollback lỗi cố ý cho lệnh Compose `up` trong rollback trả 42 qua wrapper dành riêng cho test để kiểm tra đường báo lỗi. Registry, Compose project và stack DAST được tách riêng.

| Ca local | Kết quả | Exit deploy | Phiên bản trước | Phiên bản sau và health |
| --- | --- | ---: | --- | --- |
| Deploy lần đầu | PASS | 0 | Chưa có | `local-check`, HTTP 200 healthy |
| Nâng cấp theo digest mới | PASS | 0 | `local-check` | `rollback-candidate`, HTTP 200 healthy |
| Cùng digest, kỳ vọng sai | PASS | 1 | `rollback-candidate` | Giữ nguyên `rollback-candidate`, HTTP 200 healthy. Tag rollback vẫn trỏ bản cũ |
| Digest khác, kỳ vọng phiên bản sai | PASS | 1 | `rollback-candidate` | Tự phục hồi `rollback-candidate`, HTTP 200 healthy |
| App mới không đạt health check | PASS | 1 | `rollback-candidate` | Compose báo app mới unhealthy. Tự phục hồi `rollback-candidate`, HTTP 200 healthy |
| Deploy lần đầu với image unhealthy | PASS | 1 | Chưa có | Cả hai service dừng, health endpoint không phản hồi |
| Lỗi ngay trong rollback, mô phỏng Compose trả 42 | PASS | 1 | `rollback-candidate` | Image vừa triển khai vẫn trả HTTP 200 healthy với `local-check`. Script ghi `Automatic rollback failed` và giữ trạng thái deploy thất bại |

Log các ca nằm trong `C:/Users/Admin/AppData/Local/Temp/devsecops-phase8-5b6906b181394dfeafce5e6426082c2f/`. Rollback phục hồi image ứng dụng bằng tag theo project và dùng cấu hình Compose/Nginx hiện tại. Kết quả trên thuộc Docker Desktop local. Chặn DAST khi deploy trả 1 đã được đối chiếu trong YAML và bằng actionlint.

### Nghiệm thu OWASP ZAP (TV5)

Baseline dùng spider để tìm URL và phân tích thụ động các phản hồi. Lượt local dùng image `zaproxy/zap-stable:2.17.1`, kết nối loopback của Nginx trong project đang phục vụ `http://localhost:18082`. Chỉ quét `http://127.0.0.1` trong namespace của Nginx. Dùng `-c rules.tsv -m 1 -T 5 -r zap-report.html -J zap-report.json`. Bản thử bỏ cập nhật add-on không nạp ba rule đang cần đối chiếu, nên kết quả đó bị loại khỏi nghiệm thu. [Tài liệu Baseline](https://www.zaproxy.org/docs/docker/baseline-scan/)

| Nhóm WARN trước thay đổi | URL và mức rủi ro | Nguyên nhân và xử lý |
| --- | --- | --- |
| Cache `10049` | `/`, `/sitemap.xml`, `/static/css/style.css`. Informational. | Thiếu chỉ thị thời gian cache rõ ràng. Dùng `no-store` cho trang chủ, health và 404 để tránh thông tin phiên bản, sức khỏe hoặc lỗi bị lưu cũ. CSS công khai giữ TTL 300 giây. |
| Permissions-Policy `10063` | `/`. Low. | Chưa hạn chế tính năng trình duyệt. Chặn camera, microphone và vị trí vì ứng dụng không dùng chúng. |
| Cross-Origin `90004` | COEP và COOP trên `/`. CORP trên `/`, `/api/health` và `/static/css/style.css`. Low. | Thêm CORP `same-origin` cho tài nguyên ứng dụng. Giữ COEP và COOP ở cấu hình trình duyệt mặc định vì đồ án không cần cross-origin isolation. COEP có thể ảnh hưởng tài nguyên CDN và COOP có thể ảnh hưởng luồng popup khác origin. |

Sau reload, HTTP trả 200 cho trang chủ, health, CSS, OpenAPI, Swagger UI, OAuth redirect và ReDoc, và trả 404 cho sitemap không tồn tại. Health trả `healthy` và `local-check`. Edge headless kiểm tra CSS thực tế, hiển thị Swagger UI và ReDoc, không ghi nhận lỗi CSP hoặc JavaScript. Kết quả không xác nhận một phiên OAuth thực tế.

| Kết quả Baseline | URL | PASS | WARN | FAIL | Exit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Báo cáo trước thay đổi | 8 | 65 | 3 | 0 | 2 |
| Sau thay đổi, nạp đủ ba rule đối chiếu | 8 | 66 | 2 | 0 | 2 |

Sau thay đổi, rule Permissions-Policy chuyển sang PASS. JSON còn 4 mục alert thuộc 2 mã quy tắc. Mã `90004` báo thiếu COEP và COOP tại trang chủ. Mã `10049` ghi nhận `/`, `/api/health`, `/robots.txt` không được lưu cache và CSS được lưu cache theo chính sách đã chọn. Xem báo cáo mới. [HTML](reports/zap-phase7-report.html) · [JSON](reports/zap-phase7-report.json)

### Nghiệm thu Trivy và Security Gate (TV4)

Ngày 10/12/2026, Trivy 0.77.0 dùng DB schema 2 cập nhật `2026-12-10T07:07:18Z`. Chạy tuần tự hai archive đã lưu với `--scanners vuln --pkg-types os,library --severity HIGH,CRITICAL --exit-code 1 --format json` và `.trivyignore` hiện có. Lượt local dùng cache offline. Image ứng dụng trả 0 HIGH, 0 CRITICAL, exit 0. Fixture urllib3 trả 8 HIGH, 0 CRITICAL, exit 1. Không chạy ứng dụng từ fixture.

| CVE trong fixture | Severity | Bản đang cài | Bản sửa theo JSON |
| --- | --- | --- | --- |
| CVE-2021-33503 | HIGH | 1.26.4 | 1.26.5 |
| CVE-2023-43804 | HIGH | 1.26.4 | 2.0.6, 1.26.17 |
| CVE-2025-66418 | HIGH | 1.26.4 | 2.6.0 |
| CVE-2025-66471 | HIGH | 1.26.4 | 2.6.0 |
| CVE-2026-21441 | HIGH | 1.26.4 | 2.6.3 |
| CVE-2026-44431 | HIGH | 1.26.4 | 2.7.0 |
| CVE-2026-97687 | HIGH | 1.26.4 | 2.8.0 |
| CVE-2026-97689 | HIGH | 1.26.4 | 2.8.0 |

Kiểm tra `Metadata.ImageID` và `Metadata.DiffIDs` trong JSON để đối chiếu config digest và thứ tự lớp filesystem của archive. Hai mục `os-pkgs` và `lang-pkgs` ghi phạm vi OS và thư viện. Finding của fixture có CVE, package, severity, phiên bản đang cài và phiên bản sửa. Vị trí hai JSON mới được ghi trong [tiến độ dự án](PROJECT_STATUS.md).

Workflow xuất JSON từ cùng phép quét quyết định gate. `.trivyignore` không có ngoại lệ CVE và workflow không dùng `--ignore-unfixed`. Kết quả PASS chỉ áp dụng cho các finding thuộc bộ lọc và DB đã dùng.

### Nghiệm thu Gitleaks (TV2)

Ngày 10/12/2026, Gitleaks 8.30.1 quét 4 commit tới được từ HEAD và snapshot 37 file working tree qua `gitleaks dir`. Cả hai lượt có 0 finding và exit 0. Báo cáo sạch sẵn có trong `docs/reports/gitleaks-report.json` cũng có 0 finding.

Để demo, tạo repository cách ly với một commit gốc sạch. Commit một token tổng hợp giả, rồi chạy `gitleaks git <repo> --log-opts=HEAD --config <config> --redact=100 --report-format=json --report-path <report>`. Lượt nghiệm thu trả 1 finding `github-pat` và exit 1. Chạy thêm một lượt với `--verbose` rồi kiểm tra token gốc vắng mặt trong stdout, stderr và JSON. Log verbose và các trường JSON `Secret`, `Match` phải có dấu `REDACTED`.

Commit xóa file fixture vẫn cho 1 finding và exit 1 vì commit cũ còn trong lịch sử HEAD. Chuyển sang nhánh demo mới tạo từ commit gốc sạch cho 0 finding và exit 0. Thao tác này giữ nguyên repo dự án và minh họa cách tạo ref sạch từ trước lúc xuất hiện fixture.

Log và JSON của lượt nghiệm thu nằm trong `.tools/verification/gitleaks-phase4-3odl2qix/reports/`. Kiểm tra tĩnh xác nhận bước upload chạy với `always()` và job thất bại sẽ chặn các job phụ thuộc. Việc upload thực tế trên GitHub chưa chạy.

### Các kịch bản kiểm thử

**Nghiệm thu Semgrep (TV3), 10/12/2026.** Chạy `semgrep scan --validate --config=security/semgrep/custom-rules.yml` trên Semgrep 1.189.0, kết quả 2 rule hợp lệ và exit 0. Quét `app/` với `--error --strict`, hai pack `p/python`, `p/owasp-top-ten` và custom config, kết quả 7 file, 0 finding, 0 lỗi scanner và exit 0.

Quét từng fixture riêng với `--no-git-ignore --error --strict` và custom config. `eval.py:1` và `exec.py:1` khớp `python-dynamic-evaluation`. `fastapi-debug.py:3` khớp `fastapi-debug-enabled`. Mỗi fixture có 1 finding ERROR và exit 1. Các đoạn mẫu chỉ được phân tích tĩnh.

Trong JSON, kiểm tra `check_id`, `extra.severity`, `path`, `start.line`, `end.line` và `extra.message`. Rule ID đầy đủ có thể mang tiền tố đường dẫn của config. Bản JSON của lượt này nằm trong `.tools/verification/phase5-semgrep/`. Artifact và gate trên runner GitHub mới được kiểm tra qua YAML và actionlint.

| Bước | Kịch bản trên môi trường cách ly | Điều kiện đạt |
| --- | --- | --- |
| Gitleaks | Tạo repository Git tạm ngoài các nhánh dùng chung, commit chuỗi nhận diện tổng hợp giả, rồi chạy `gitleaks git` với config trong repository, `--log-opts=HEAD`, `--redact=100` và báo cáo JSON. | Repo sạch trả 0. Repo fixture trả 1, có rule ID trong JSON và giá trị gốc đã được che. |
| Semgrep | Quét `app/` bằng hai registry packs và custom rules. Trong thư mục fixture riêng, quét đoạn `eval("1+1")`, `exec("print(1)")` và `FastAPI(debug=True)` bằng custom rules với `--error --strict`. | Mã sạch trả 0. Fixture trả 1 và có đủ ba finding. |
| Trivy | Dùng `docker save` và quét archive app. Trong Docker context riêng, tạo image fixture chỉ cài urllib3 1.26.4 để kiểm chứng CVE-2021-33503. | Mã 1 và CVE trong JSON với cùng bộ lọc của CI. Image fixture chỉ dùng để quét local. |
| ZAP | Sau khi health check thành công, chạy `zap-baseline.py` qua Nginx và truyền `-c rules.tsv -m 1 -T 5 -r zap-report.html -J zap-report.json`. | 0 là PASS. 2 là WARN. 1 có ít nhất một FAIL. Mã khác là lỗi thực thi. Có HTML và JSON khi công cụ tạo báo cáo. |
| Rollback | Dùng project Compose riêng với phiên bản healthy, rồi gọi script deploy với digest hoặc tag image trên registry kiểm thử và SHA mong đợi sai. Lặp lại trên project mới, chưa có app. | Deploy trả lỗi. Project có phiên bản trước quay về đúng version healthy. Project lần đầu dừng stack lỗi. |

Gitleaks đọc lịch sử của HEAD, nên xóa chuỗi fixture ở commit kế tiếp vẫn giữ finding từ commit cũ. Dùng một repository tạm hoặc nhánh fixture mới dựa trên commit sạch cho lần chạy tiếp theo. Giữ fixture ngoài `main` và giữ nguyên lịch sử nhánh chung. Khi fixture Semgrep nằm trong thư mục bị Git bỏ qua, quét đường dẫn file tường minh với `--no-git-ignore`. [Advisory của fixture Trivy](https://github.com/urllib3/urllib3/security/advisories/GHSA-q2q7-5pp4-w6pg)

## Kiểm tra workflow

### Nghiệm thu GitHub Actions và CI/CD

```text
Automated Testing ─┐
Gitleaks ────────────┼─> Build ─> Trivy ─> Push ─> Deploy + health ─> Health + ZAP
Semgrep ─────────────┘                    (chỉ push main được bảo vệ trở đi)
```

Bảng áp dụng khi các bước phụ thuộc đạt. `workflow_dispatch` cần workflow hiện diện trên default branch để GitHub nhận sự kiện. [Các sự kiện GitHub Actions](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch)

| Job hoặc bước | Runner | Needs | Push main được bảo vệ | Push nhánh khác hoặc main chưa bảo vệ | PR vào main | Dispatch |
| --- | --- | --- | --- | --- | --- | --- |
| `automated-tests` | `ubuntu-latest` | Trống | Chạy | Chạy | Chạy | Chạy |
| `gitleaks-scan` | `ubuntu-latest` | Trống | Chạy | Chạy | Chạy | Chạy |
| `semgrep-scan` | `ubuntu-latest` | Trống | Chạy | Chạy | Chạy | Chạy |
| `build-and-push` gồm Build và Trivy | `ubuntu-latest` | Cả ba job trên | Chạy | Chạy | Chạy | Chạy |
| Push trong `build-and-push` | `ubuntu-latest` | Build, Trivy và các bước trước qua | Chạy | Bỏ qua | Bỏ qua | Bỏ qua |
| `deploy` và health | `self-hosted, linux` | `build-and-push` | Chạy | Bỏ qua | Bỏ qua | Bỏ qua |
| `dast-zap` gồm health và ZAP | `self-hosted, linux` | `deploy` | Chạy | Bỏ qua | Bỏ qua | Bỏ qua |

### Ma trận chặn pipeline

| Tình huống | Kết quả theo cấu hình | Phần bị chặn |
| --- | --- | --- |
| Tất cả qua, push main được bảo vệ | Build, Trivy, push, deploy, health và DAST chạy | Không |
| Pytest fail | Job test fail, hai job scan độc lập vẫn có thể chạy | Build, Trivy, push, deploy, DAST |
| Gitleaks phát hiện secret | Job Gitleaks fail, upload thử báo cáo | Build, Trivy, push, deploy, DAST |
| Semgrep phát hiện vi phạm | `--error` làm job fail, upload thử báo cáo | Build, Trivy, push, deploy, DAST |
| Docker build hoặc save fail | Job build fail, upload Trivy có thể thiếu file | Phần scan chưa tới, push, deploy, DAST |
| Trivy phát hiện HIGH/CRITICAL | Exit 1, upload thử JSON đã tạo | Push, deploy, DAST |
| Push hoặc kiểm tra digest fail | Job build/publish fail, thiếu output hợp lệ | Deploy, DAST |
| Deploy hoặc health trong deploy fail | Job deploy fail | DAST |
| Deploy fail, rollback thành công | Deploy vẫn trả 1, ứng dụng có thể đã healthy lại | DAST |
| Health trước ZAP fail | Job DAST fail trước khi cấp thư mục báo cáo | Scan và upload ZAP |
| ZAP FAIL | Exit 1 làm job DAST fail, upload báo cáo nếu có | DAST kết thúc sau deploy |
| ZAP chỉ WARN | Exit 2 được ghi cảnh báo, job qua nếu đủ hai báo cáo | Không |
| Lỗi kỹ thuật scanner/công cụ | Gitleaks, Semgrep hoặc Trivy fail ở gate tương ứng. ZAP mã ngoài 0/1/2 làm DAST fail riêng | Các bước phụ thuộc sau gate tương ứng |

Artifacts theo YAML gồm `gitleaks-report` (JSON), `semgrep-report` (JSON), `trivy-report` (JSON), `zap-report` (HTML và JSON). Ba scanner trước deploy dùng `always()`. ZAP dùng `always()` cùng điều kiện đã cấp thư mục báo cáo mới. Artifact chỉ có nội dung khi file được scanner tạo thành công và bước upload chạy được.

### Điều kiện cho giai đoạn 12

- Xác nhận quyền chạy GitHub Actions và runner GitHub-hosted. Thử trên nhánh hoặc PR được phép trước khi bật phát hành. Đối chiếu log, artifact và trạng thái skip của các bước phát hành.
- Thiết lập rule bảo vệ `main` với review và required checks phù hợp, giới hạn quyền thay đổi workflow và kiểm tra environment `production` đã giới hạn đúng ref. `github.ref_protected` chỉ cho biết có branch protection hoặc ruleset. [GitHub Actions contexts](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts)
- Xác nhận quyền truy cập runner từ phía GitHub. YAML chỉ giới hạn các job đã khai báo. Cần giới hạn runner Linux của dự án cho workflow tin cậy ở ref main nếu hạ tầng hỗ trợ, hoặc có cấu hình cách ly tương đương trước khi nhận workflow do bên không tin cậy kiểm soát. Deploy và DAST cần cùng máy. Runner cần Docker, Compose hỗ trợ `--wait`, Bash, curl, Python 3, cổng Nginx và khả năng truy cập các registry. [Quyền truy cập self-hosted runner](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/manage-access)
- Khi được cấp quyền, xác minh hai Docker Hub Secrets có quyền publish vào repository khai báo qua `DOCKERHUB_IMAGE`, runner Ubuntu đọc được digest từ registry và có đường ra tới các nguồn rule/DB. Kiểm tra chính sách cấp secrets đối với người có quyền sửa workflow. Chạy thực tế để đối chiếu digest, health theo SHA, báo cáo hậu triển khai và concurrency. Rerun commit cũ cần được kiểm soát ở quy trình phát hành.

Kiểm tra giai đoạn 9 gồm pytest thật local 6/6, actionlint 1.7.12, kiểm tra whitespace, 6 tình huống trigger/ref, 8 lỗi trong mô hình phụ thuộc và 16 ca Bash với lệnh giả lập. Docker, scanner, Actions scheduler, artifact upload và Ubuntu runner không được thực thi trong mô phỏng.

Workflow dùng `needs` để yêu cầu ba kiểm tra đầu thành công. Bước push nằm sau lệnh Trivy và upload report. Upload artifact chạy với `always()` để giữ báo cáo được tạo khi gate lỗi. Deploy phụ thuộc job build thành công và DAST phụ thuộc deploy.

Kiểm tra bằng `actionlint .github/workflows/devsecops-pipeline.yml`. Khi được phép chạy trên GitHub, dùng PR hoặc push vào nhánh thử nghiệm để xác nhận build và quét chạy trên runner được host. Các trạng thái push Docker Hub, deploy Ubuntu và DAST trên runner thật cần được xác nhận riêng khi nhóm cấp quyền. Kết quả kiểm thử local được ghi ở [PROJECT_STATUS.md](PROJECT_STATUS.md).
