# Tiến độ dự án

## Phase 13A — Trạng thái bàn giao

- **PASS trong môi trường riêng:** CI sạch và ba Security Gate đã được kiểm chứng trên GitHub Actions. Run #9 (48926406732) xác nhận Publish Docker Hub, chuyển digest giữa các job, Deploy Ubuntu và health đúng SHA. Bằng chứng này thuộc môi trường thử nghiệm, còn pipeline CD cấu hình cho repository nhóm cần được chạy riêng.
- **DAST chưa nghiệm thu:** Run #9 hết thời gian trong khi pull image. Run #10 dùng cache, scanner exit 137 và upload artifact timeout. Trên Ubuntu, phép đo riêng `java -version` mất 1 phút 59 giây và `zap.sh -version` mất 6 phút 15 giây. Có dấu hiệu CPU saturation. Chưa xác định nguyên nhân cuối cùng.
- **Rollback chưa nghiệm thu trên Ubuntu:** 7 ca local Phase 8 đã qua, còn cần kiểm tra trên hạ tầng được cấp phép.
- Nhánh bàn giao dùng protected main và environment `production`. Cấu hình registry và runner do nhóm quản lý. Xem [runbook bàn giao](HANDOVER.md).

## Giai đoạn 12.5c — Kết thúc nghiệm thu Security Gate

**PASS trên GitHub Actions.** CI sạch và ba ca chặn được nghiệm thu trên repository private `NguyenVanDuy-28/devsecops-testing` (remote `testing`). Các job thực thi dùng GitHub-hosted Runner. Môi trường thử nghiệm không có Self-Hosted Runner, Repository Secrets hoặc Environment Secrets. Trước khi cập nhật tài liệu, `duy` ở SHA `3582e8e1231ae02ed1e6a4084025eccfb4ad8cc6` và working tree sạch. Truy vấn Git xác nhận cả ba ref fixture có trên `testing` và không có trên `origin` (`Higanbana-t/devsecops-project`).

| Ca | Kết quả nghiệm thu |
| --- | --- |
| Mã nguồn sạch | CI thành công, 1 phút 16 giây. |
| Gitleaks | 1 finding `github-pat`, exit 1, JSON đã che `Secret` và `Match`. Build bị chặn. |
| Semgrep | 1 blocking finding, severity `ERROR`, exit 1. Build bị chặn. |
| Trivy | Docker Build thành công. Gate chặn `urllib3 1.26.4` với 8 HIGH, 0 CRITICAL, exit 1. |

Chi tiết run, commit, bằng chứng và tiêu chí phân biệt lỗi scanner nằm trong [tài liệu kiểm thử](TESTING.md#nghiệm-thu-security-gate-trên-github-actions-giai-đoạn-125). Docker Hub, deployment thật trên Ubuntu và OWASP ZAP trên GitHub Actions vẫn chưa được nghiệm thu. Ghi nhận cảnh báo Node.js 20 deprecated ở một số Actions và cảnh báo về thông tin EOL của Alpine 3.25. Việc nâng cấp Actions và thay đổi workflow nằm ngoài đợt tổng hợp này.

Giữ ba nhánh và các run để demo. Trước khi artifact hết hạn, lưu JSON đã kiểm tra redact, ảnh job và bảng đối chiếu repository, run ID, SHA và kết quả vào nơi lưu có kiểm soát quyền truy cập. Sau demo, khi được phép và đã xác minh bản lưu, chuyển về `duy` rồi chỉ xóa ba nhánh fixture ở local và remote `testing`. Giữ `duy`, `main` và `origin` ngoài thao tác dọn dẹp.

### Checklist 12.6 — Docker Hub

- [ ] Xác nhận namespace, repository image, visibility và quyền push/pull của tài khoản dùng cho CI.
- [ ] Xác nhận tên `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` và phạm vi quyền tối thiểu. Giữ giá trị ngoài log và tài liệu.
- [ ] Xác nhận branch protection và required checks trước lần publish được cấp phép. Dùng commit sạch đã qua Security Gate.
- [ ] Đối chiếu tag theo commit SHA, digest do job publish xuất và digest có thể pull. Lưu kết quả đã loại thông tin nhạy cảm.

### Checklist 12.7 — Ubuntu Self-Hosted Runner trên VMware

- [ ] Xác nhận đúng VM, dung lượng đĩa, kết nối GitHub/Docker Hub, Docker Engine và Docker Compose v2.
- [ ] Xác nhận quyền quản trị GitHub, runner group, giới hạn workflow/ref được truy cập, branch protection và environment `production`. Cách ly runner khỏi nhánh thử nghiệm và PR không tin cậy.
- [ ] Xác nhận Deploy và ZAP chỉ có một runner đủ điều kiện trên đúng VM. Kiểm tra label hiện tại trước khi chọn label riêng.
- [ ] Kiểm tra quyền Docker của tài khoản runner, khả năng pull theo digest, port, Compose project cũ và kế hoạch chuyển sang `devsecops-production`.
- [ ] Khi được phép triển khai, xác minh digest, `APP_VERSION` qua `/api/health`, kiểm soát rerun commit cũ và bằng chứng ZAP sau deploy trên cùng host.


## Giai đoạn 12.2 — Chốt kỹ thuật trước phát hành ngày 11/12/2026

**PASS local.** Chốt HEAD dùng API GitHub và token tích hợp với quyền `contents: read` trước publish và trước lúc gọi deploy. SHA cũ, lỗi API hoặc phản hồi không xác minh được làm bước thất bại. Ba job CI, build/quét trên PR và nhánh phát triển giữ nguyên. Concurrency tiếp tục tuần tự hóa các lượt push main. Chốt kiểm tra hai thời điểm, nên vẫn có khoảng thời gian nhỏ để main thay đổi sau mỗi lần kiểm tra. Workflow cũ đã tạo trước chốt cần được quản lý riêng.

- ZAP lưu log riêng, giữ exit code scanner qua `tee` và kiểm tra một crawl có URL cùng kết quả theo ID cho 10020, 10021, 10038, 10049, 10055, 10063 và 90004. PASS là bằng chứng có trạng thái rule. IGNORE, rule vắng mặt hoặc báo cáo thiếu làm job thất bại. Các rule 10049, 10063 và 90004 được ghi rõ là WARN, giữ chính sách đã nghiệm thu.
- Workflow đặt project `devsecops-production` cho deploy, rollback tự động và ZAP lookup. Scripts cùng dùng giá trị `COMPOSE_PROJECT_NAME`, cho phép override local và giữ mặc định `deploy` khi gọi thủ công. Workflow chặn nếu còn container thuộc project `deploy`. Cần kiểm kê mọi project cũ và cổng Nginx trên Ubuntu trước khi áp dụng tên mới.
- Bản ZIP bàn giao giữ nguyên, thêm ignore chính xác ở Git và Docker build context. ZIP không nằm trong danh sách file Git theo dõi.
- Log Baseline thật giai đoạn 7 qua bộ xác minh. Mô phỏng local qua 5 ca chốt HEAD, 13 ca log, 8 ca Bash ZAP, 3 ca Bash deployment và 3 ca Compose project/rollback. Không cần chạy lại scanner hoặc build.
- Giai đoạn 12.7 cần xác minh runner group, label và số host đủ điều kiện. Giữ label `self-hosted, linux` trong YAML hiện tại. Đề xuất thêm cùng label riêng `devsecops-production` cho hai job sau khi bảo đảm chỉ một runner đúng host mang label đó, hoặc giới hạn còn đúng một runner đủ điều kiện. Kiểm tra chính sách GitHub ngăn code không tin cậy dùng runner.
- Trivy hiện quét image FastAPI. Image Nginx chưa được quét theo gate và base image Python chưa ghim digest. Giai đoạn 12.1 xác minh công khai `main` chưa được bảo vệ ở thời điểm kiểm tra. Quyền quản trị, required checks và environment `production` tiếp tục chờ xác minh. [Ca kiểm thử](TESTING.md#kiểm-thử-chốt-phát-hành-giai-đoạn-122)

## Giai đoạn 11 — Tài liệu bàn giao và rà soát cuối ngày 10/12/2026

**PASS bàn giao local.** Working tree nhánh `devsecops-completion` tại HEAD `575552b` giữ nguyên logic và cấu hình đã nghiệm thu. README mô tả kiến trúc, cách chạy Windows PowerShell, lệnh kiểm tra trên Ubuntu Bash, Mermaid CI/CD, Security Gate, digest, rollback và cách đọc artifact. `AGENTS.md` phản ánh điều kiện push vào main được bảo vệ và phân biệt các loại bằng chứng.

- Kiểm tra lại tài liệu kiểm thử, các báo cáo JSON/HTML và hai lượt ZAP trước/sau. Lưu [bản trích xuất chứng cứ](reports/local-verification-evidence.md) từ JSON fixture và các marker trong log rollout, cùng số ca mô phỏng đã ghi. Giữ nguyên báo cáo gốc và các bằng chứng local.
- Kiểm tra Git, liên kết nội bộ, cấu trúc file, ignore rules và line endings. Ba Bash script được áp dụng `text eol=lf`. Các thư mục môi trường ảo, cache, archive và fixture trong `.tools/` nằm ngoài tập bàn giao Git.
- Giai đoạn này dựa trên kết quả nghiệm thu trước đó, không tạo bằng chứng chạy scanner hoặc build mới. Kết quả tích hợp vẫn PASS có lưu ý local. GitHub Actions thực tế, Docker Hub và Ubuntu thật còn chờ xác nhận ở giai đoạn 12.

### Checklist giai đoạn 12

- [ ] Xác nhận quyền truy cập repository GitHub, quyền xem Actions và tải artifact. Thống nhất người phê duyệt và phạm vi các lần chạy thật.
- [ ] Bảo vệ `main` bằng branch protection hoặc ruleset phù hợp. Yêu cầu review và kiểm tra các status check `automated-tests`, `gitleaks-scan`, `semgrep-scan` và `build-and-push` sau khi GitHub hiện đúng tên check. Rà soát quyền bypass.
- [ ] Xác nhận GitHub Actions được bật, có GitHub-hosted runner và chính sách cho phép các action theo SHA đã ghim. Kiểm tra workflow giữ `contents: read` và checkout không giữ credential.
- [ ] Xác nhận có `DOCKERHUB_USERNAME` và `DOCKERHUB_TOKEN` cho bước publish. Kiểm tra quyền ghi của tài khoản/token vào repository khai báo qua `DOCKERHUB_IMAGE` và quyền đọc phù hợp của runner, không in giá trị secret.
- [ ] Xác nhận environment `production` áp dụng cho job deploy, giới hạn ref được phép và cấu hình phê duyệt phù hợp.
- [ ] Xác nhận Ubuntu Self-Hosted Runner online với label `self-hosted` và `linux`. Kiểm tra runner group hoặc cơ chế cách ly chỉ cho workflow tin cậy trên main dùng runner triển khai. Đối chiếu quyền Docker của tài khoản dịch vụ.
- [ ] Kiểm tra Docker Engine, Compose có `up --wait`, Bash, curl, Python 3, cổng Nginx và lưu lượng đến registry, nguồn rule và vulnerability DB trên Ubuntu.
- [ ] Kiểm tra runner có thể pull image theo digest, phù hợp kiến trúc máy và không phụ thuộc tag `latest`.
- [ ] Đảm bảo job deploy và ZAP dùng cùng máy chủ và truy cập cùng Compose project. Với YAML hiện tại, xác nhận chỉ có một runner triển khai đủ điều kiện hoặc ràng buộc tương đương.
- [ ] Hạn chế rerun run phát hành cũ. Trước khi phê duyệt deploy, đối chiếu SHA với commit `main` được phép triển khai. Nếu cần lùi phiên bản, dùng quy trình rollback đã phê duyệt.
- [ ] Kiểm chứng theo thứ tự. Chạy nhánh hoặc PR đã được phép và xác nhận các gate, artifact, cùng trạng thái skip publish/deploy. Sau khi được phép phát hành, đối chiếu tag SHA và digest, health đúng phiên bản, ZAP sau deploy và concurrency. Lưu run ID và kết quả thực tế vào tài liệu tiến độ.

## Giai đoạn 10 — Kiểm thử tích hợp ngày 10/12/2026

**PASS có lưu ý local.** Kiểm tra working tree nhánh `devsecops-completion` tại HEAD `575552b`, gồm các thay đổi chưa commit. Không phát hiện regression trong phạm vi đã kiểm. Chỉ cập nhật tài liệu và mục lục báo cáo để phân biệt kết quả ZAP trước và sau khi sửa header.

| Thành phần | Phương thức | Kết quả |
| --- | --- | --- |
| FastAPI và dependency | Chạy lại pytest và pip check | 6 PASS, 0 FAIL. Không có dependency hỏng |
| Workflow và cấu hình | Chạy lại actionlint 1.7.12, bash -n, Git diff check, Compose config, nginx -t | Đều qua |
| Gitleaks 8.30.1 | Quét lịch sử HEAD và snapshot working tree | 0 finding, exit 0 ở cả hai lượt |
| Semgrep 1.189.0 | Quét lại `app/` với hai rule pack và custom rules | 7 file, 0 finding, 0 lỗi, exit 0 |
| Docker image và Trivy 0.77.0 | So hash tệp ứng dụng và requirements, rồi quét lại archive khớp các lớp của image đang chạy | 0 HIGH, 0 CRITICAL, exit 0. DB schema 2 cập nhật `2026-12-10T07:07:18Z`. Dùng cache offline |
| Nginx và health | Kiểm tra stack cổng 18082, HTTP và Edge headless | Hai service healthy, đúng `local-check`, 7 HTTP 200 và 1 HTTP 404 dự kiến. Header, CSS, Swagger UI và ReDoc đều qua |
| OWASP ZAP | Tái sử dụng giai đoạn 7 sau đối chiếu stack, image, Nginx, rules, target và tùy chọn Baseline | 8 URL, 66 PASS, 2 WARN, 0 FAIL, exit 2. Workflow chỉ đổi nơi nhận báo cáo |
| Deploy và rollback | Đối chiếu đủ 7 log giai đoạn 8 và script/cấu hình liên quan. Chạy lại probe phiên bản | Tái sử dụng kết quả 7/7, probe phiên bản qua |
| Security Gate CI/CD | Đọc workflow và chạy lại mô phỏng giai đoạn 9 | Qua 6 ca trigger/ref, 8 lỗi mô hình phụ thuộc, 16 ca Bash với lệnh giả lập |

- Kiểm tra danh sách file tracked và untracked chưa bị ignore, cùng `.gitignore` và `.dockerignore`. Không thấy fixture vi phạm, dependency fixture urllib3 1.26.4, token bị Gitleaks nhận diện, môi trường ảo, cache hoặc Docker archive trong tập file dự kiến đưa vào Git. Giới hạn phát hiện phụ thuộc bộ rule đã dùng.
- Stack sạch `devsecops-dast-verification` được giữ để demo. Docker có hai container đang chạy tại lúc kiểm kê. Không thấy container của các project rollout hoặc registry thử đã dọn. Scanner chạy tuần tự và dùng image/cache hiện có.
- Hai nhóm WARN ZAP là cache có chủ đích và COEP/COOP của trang chủ. Stack local dùng HTTP, Swagger UI và ReDoc phụ thuộc CDN. Trivy phản ánh ngưỡng và snapshot CVE hiện có, đồng thời báo thiếu dữ liệu EOL Alpine 3.25. Rollback khôi phục image ứng dụng và dùng cấu hình hạ tầng hiện tại.
- GitHub Actions, Docker Hub và Ubuntu thật chưa được kiểm chứng. Trước khi phát hành cần xác nhận branch protection, quyền dùng self-hosted runner và kiểm soát rerun commit cũ. [Chi tiết kiểm thử](TESTING.md)

## Giai đoạn 9 — Nghiệm thu GitHub Actions và CI/CD ngày 10/12/2026

**PASS rà soát tĩnh và mô phỏng local. GitHub Actions thực tế chưa được kiểm chứng.** Repository có một workflow. Ba job `automated-tests`, `gitleaks-scan` và `semgrep-scan` độc lập trên runner GitHub-hosted. Khi cả ba qua, `build-and-push` build và chạy Trivy trước bước publish. `deploy` phụ thuộc build/publish, còn `dast-zap` phụ thuộc deploy và kiểm tra health đúng SHA trước khi quét.

- Chỉnh `.github/workflows/devsecops-pipeline.yml` để chỉ publish, deploy và DAST khi sự kiện là push vào `main` và `github.ref_protected` là true. CI ở nhánh phát triển, PR và chạy thủ công vẫn có thể build và quét. Chỉnh artifact ZAP dùng thư mục tạm riêng từng lần quét và chỉ upload khi step đã cấp thư mục, tránh lấy file cũ trên self-hosted runner.
- Rà soát tag `$IMAGE_NAME:$GITHUB_SHA` dùng xuyên suốt build, save và push trong một job. `APP_VERSION` lấy SHA khi build. Digest được kiểm tra tên repository và định dạng sha256, xuất từ bước publish và chỉ được job deploy đọc qua `needs` trong cùng lần chạy. Không có lookup theo tag `latest` hay run khác.
- Quyền workflow là `contents: read`. Checkout dùng `persist-credentials: false`. `DOCKERHUB_USERNAME` và `DOCKERHUB_TOKEN` chỉ được tham chiếu tại bước publish, xác thực qua stdin. Không thấy literal credential hoặc biểu thức GitHub nội suy trực tiếp vào shell. Actions ghim commit SHA, scanner ghim phiên bản. Hai job self-hosted chỉ xuất hiện sau nhánh push main được bảo vệ trong workflow đã rà soát.
- Concurrency theo sự kiện và ref, `cancel-in-progress: false`. Các lần push main dùng cùng group từ đầu CI đến hết DAST. Lần đang chạy được giữ, tối đa một lượt pending theo mặc định và pending cũ có thể bị thay thế. Cấu hình không khóa thao tác thủ công trên máy chủ hoặc đảm bảo bản rerun là commit mới nhất. [Concurrency của GitHub Actions](https://docs.github.com/en/actions/concepts/workflows-and-actions/concurrency)
- Kiểm tra local cho `pytest -q` 6/6 PASS, actionlint 1.7.12 và `git diff --check` qua. Mô phỏng 6 cấu hình trigger/ref, 8 ca lỗi phụ thuộc và chạy 16 ca Bash lấy từ workflow với Docker/health stub. Không gọi scanner hoặc Docker thật trong phép mô phỏng. Chi tiết job, artifact, lỗi và điều kiện giai đoạn 12 ở [TESTING.md](TESTING.md#nghiệm-thu-github-actions-và-cicd).

## Giai đoạn 8 — Nghiệm thu Deployment và Rollback ngày 10/12/2026

**Kết quả PASS local.** Bảy ca đạt kỳ vọng, gồm deploy đầu, nâng cấp, hai trường hợp sai phiên bản, app unhealthy, deploy đầu thất bại và lỗi mô phỏng trong rollback. Cả hai ca tự phục hồi đều trả exit 1 cho deploy, rồi request độc lập qua Nginx xác nhận HTTP 200 healthy với đúng `rollback-candidate`. Khi mô phỏng Compose rollback trả 42, deploy ghi lỗi rollback và trả 1. Phiên bản mới bị từ chối vẫn có thể trả healthy, vì vậy cần kiểm tra cả phiên bản và kết quả rollout. [Kết quả từng ca](TESTING.md)

- Rà soát `deploy.sh`, `rollback.sh`, `health-check.sh`, Compose và workflow. `bash -n` qua cả ba script. `actionlint` và kiểm tra quan hệ job qua. Workflow truyền `IMAGE_REF` theo digest và `GITHUB_SHA` vào script trực tiếp. Deploy trả lỗi làm job thất bại và `needs: deploy` chặn DAST, kể cả khi rollback thành công. Đây là kết quả rà soát cấu hình GitHub Actions.
- Deploy pull image theo ref trước khi thay đổi stack. Compose có health check cho app và Nginx, interval 5 giây, timeout 5 giây, 6 lần thử và start period 10 giây. `compose up --wait` giới hạn 75 giây. Probe qua Nginx kiểm tra JSON healthy và phiên bản, mặc định tối đa 12 lần, curl tối đa 5 giây mỗi lần và nghỉ 2 giây giữa các lần.
- Giữ image ID của container healthy trước rollout dưới tag rollback theo Compose project. Sửa `deploy.sh` để từ chối trường hợp cùng image nhưng sai phiên bản trước khi ghi đè tag rollback, đồng thời ghi nhận phiên bản từ health endpoint hiện tại. Sửa `health-check.sh` để trả riêng phiên bản khi deploy cần lưu giá trị. Sửa `rollback.sh` để nhận và xác minh phiên bản cũ khi gọi tự động. Deploy vẫn trả exit 1 cho rollout lỗi. Deploy lỗi khi chưa có phiên bản healthy sẽ dừng stack.
- Đối chiếu bằng chứng trước sự cố về deploy theo digest, rollback sai phiên bản và dừng stack lần đầu. Lượt nghiệm thu dùng lại hai image ứng dụng cũ, registry loopback và một image kiểm thử health 404 riêng. Compose và workflow giữ nguyên.
- Đã dọn container và network của hai project giai đoạn 8, registry loopback cùng volume tạm của nó, hai image kiểm thử không còn dùng và các tag rollback/registry local dư. Hai project rollout cũ và registry cũ đã vắng mặt khi kiểm kê. Stack DAST vẫn có hai service healthy và trả `local-check` qua cổng 18082. Giữ các image dùng chung, cache và tài nguyên của dự án khác.

## Giai đoạn 7 — Nghiệm thu OWASP ZAP (TV5) ngày 10/12/2026

**PASS có lưu ý local.** Baseline 2.17.1 dùng spider và phân tích thụ động qua Nginx tại loopback trong namespace của container trên stack local. Trước thay đổi, báo cáo ghi 8 URL, 65 PASS, 3 WARN, 0 FAIL, exit 2. Sau thay đổi, lượt chạy với các tùy chọn Baseline như workflow ghi 8 URL, 66 PASS, 2 WARN, 0 FAIL, exit 2. Một lượt thử bỏ cập nhật add-on cho 0 WARN nhưng không nạp ba rule cần đối chiếu, nên không dùng để nghiệm thu.

- Rà soát image ZAP `zaproxy/zap-stable:2.17.1`, `security/zap/rules.tsv` và job `dast-zap`. Rule 10020, 10021 và 10038 là FAIL khi thiếu header tương ứng. Rule 10055 là WARN. Giữ nguyên mức xử lý của tất cả rule.
- Chỉ sửa `deploy/nginx/nginx.conf`. Thêm Permissions-Policy để tắt camera, microphone và vị trí, CORP `same-origin` và Cache-Control theo tuyến. Trang chủ, health và 404 dùng `no-store`. CSS công khai dùng TTL 300 giây. Giữ nguyên COEP và COOP để tránh ảnh hưởng tài nguyên CDN và luồng popup khác origin khi ứng dụng chưa cần cross-origin isolation.
- Tận dụng stack `devsecops-dast-verification` tại `http://localhost:18082`. Kiểm tra `nginx -t` rồi reload worker, không build image hoặc tạo stack mới. HTTP trả 200 cho trang chủ, health, CSS, OpenAPI, Swagger, OAuth redirect và ReDoc, trả 404 đúng dự kiến cho sitemap. Edge headless hiển thị trang chủ, CSS, Swagger UI và ReDoc, không ghi nhận lỗi CSP hoặc JavaScript.
- Kiểm tra YAML và actionlint qua. Theo cấu hình, job chạy sau `deploy` trên runner Linux self-hosted khi push main. Health check xác minh đúng SHA trước khi chạy ZAP. Workflow mount `rules.tsv` chỉ đọc và dùng `-c rules.tsv`. Exit 0 qua, exit 1 fail vì finding theo policy, exit 2 ghi WARN và yêu cầu đủ báo cáo, mã khác fail vì lỗi thực thi. Upload HTML và JSON dùng `always()`. Workflow chưa chạy trên Ubuntu thật.
- Sau sửa, `10063` (Permissions-Policy) qua và alert CORP biến mất. `90004` còn COEP và COOP mức Low tại trang chủ. `10049` còn các mục Informational, ghi nhận chủ đích không cache `/`, `/api/health`, `/robots.txt` và cache CSS công khai. Báo cáo [HTML](reports/zap-phase7-report.html) và [JSON](reports/zap-phase7-report.json) được lưu riêng để giữ báo cáo gốc phục vụ so sánh.

## Giai đoạn 6 — Nghiệm thu Trivy và Security Gate (TV4) ngày 10/12/2026

**Kết quả PASS local.** Dùng image Trivy 0.77.0 và vulnerability DB schema 2. `trivy version --format json` ghi DB cập nhật lúc `2026-12-10T07:07:18Z`, tải vào cache lúc `2026-12-10T08:52:11Z`, mốc cập nhật tiếp theo `2026-12-11T07:07:18Z` (UTC). Hai lượt quét chạy tuần tự với cùng cache, không tải DB mới và không build lại image.

| Image quét local | HIGH | CRITICAL | Exit code |
| --- | ---: | ---: | ---: |
| `devsecops-demo:local` đang chạy trong stack ứng dụng | 0 | 0 | 0 |
| `devsecops-demo:trivy-fixture-urllib3`, chứa urllib3 1.26.4 | 8 | 0 | 1 |

- `docker inspect` xác nhận container app dùng cùng image ID với tag local. Config ID trong [báo cáo đã lưu](reports/trivy-report.json) khớp SHA-256 của config trong archive. Danh sách digest lớp filesystem theo thứ tự của archive, báo cáo và Docker image đang chạy khớp nhau. Trivy nhận diện gói Alpine và Python.
- Gate và báo cáo JSON dùng chung một lệnh `trivy image --input ... --scanners vuln --pkg-types os,library --severity HIGH,CRITICAL --ignorefile ... --exit-code 1 --format json`. Không bật `--ignore-unfixed`, nên finding thuộc ngưỡng vẫn bị chặn dù chưa có bản vá. `.trivyignore` chỉ chứa comment, không có ngoại lệ CVE.
- Fixture báo 8 CVE HIGH, gồm CVE-2021-33503 ảnh hưởng bản đang cài 1.26.4, bản sửa 1.26.5. Xem đầy đủ CVE và các phiên bản sửa trong [quy trình kiểm thử](TESTING.md). JSON mới cho cả hai ca có metadata image, các mục OS/Python và finding nếu có. Hai file `trivy-phase6-app.json` và `trivy-phase6-urllib3.json` nằm trong thư mục tạm Windows `C:/Users/Admin/AppData/Local/Temp/devsecops-trivy-phase6-2566606d85ee46f698bd02cccd4d6777/`. Dùng thư mục tạm vì Docker CLI không ghi được file báo cáo mới vào workspace ở lượt này.
- Đã kiểm tra YAML và actionlint. Workflow build, save để quét rồi push cùng tag `$IMAGE_NAME:$GITHUB_SHA` trong một job, không build lại giữa scan và push. Sau push main, job đọc và kiểm tra digest rồi truyền `IMAGE_REF` đến deploy để pull theo digest. Trivy fail làm push bị bỏ qua và `needs` chặn deploy. Artifact `trivy-report` dùng `always()` để thử tải JSON đã tạo kể cả khi gate fail. Các hành vi CI này mới được rà soát cấu hình.
- Trivy cảnh báo thiếu thông tin EOL cho Alpine 3.25. Kết quả giới hạn trong DB đã dùng, phạm vi gói OS/thư viện và ngưỡng HIGH/CRITICAL. Chỉ cập nhật tài liệu nghiệm thu. Cấu hình gate và danh sách ngoại lệ giữ nguyên.

## Giai đoạn 5 — Nghiệm thu Semgrep (TV3) ngày 10/12/2026

**Kết quả PASS local.** Semgrep 1.189.0 quét `app/` với `p/python`, `p/owasp-top-ten` và hai rule trong `security/semgrep/custom-rules.yml`. Chạy `semgrep scan --validate` với custom config cho 2 rule hợp lệ, 0 lỗi cấu hình và exit 0. Chạy `semgrep scan --error --strict` trên ứng dụng cho 7 file, 0 finding, 0 lỗi scanner và exit 0, khớp báo cáo đã lưu trong `docs/reports/semgrep-report.json`.

| Fixture tĩnh | Rule ID trong cấu hình | Dòng | Severity | Finding | Exit |
| --- | --- | ---: | --- | ---: | ---: |
| `eval.py` | `python-dynamic-evaluation` | 1 | ERROR | 1 | 1 |
| `exec.py` | `python-dynamic-evaluation` | 1 | ERROR | 1 | 1 |
| `fastapi-debug.py` | `fastapi-debug-enabled` | 3 | ERROR | 1 | 1 |

- Quét riêng từng file cách ly với `--no-git-ignore --error --strict` và custom config. Chỉ phân tích tĩnh, không chạy fixture. Đối chiếu JSON có đầy đủ `check_id`, `extra.severity`, `path`, `start.line`, `end.line` và `extra.message`. Lưu bản JSON nghiệm thu tại `.tools/verification/phase5-semgrep/`.
- Rà soát YAML và chạy actionlint thành công. `--error` làm finding trả exit 1. `--strict` làm lỗi phân tích được xử lý nghiêm ngặt. Theo YAML, `needs` chặn `build-and-push` khi Semgrep fail và `deploy` phụ thuộc build. Upload dùng `always()` để thử tải artifact `semgrep-report` nếu JSON được tạo. Các hành vi này chưa được chạy trên GitHub Actions.
- Semgrep bản Windows cần truy cập certificate store. Dùng thư mục tạm Windows để tạo báo cáo khi phiên ngoài sandbox không ghi được thư mục workspace, rồi lưu các bản JSON vào `.tools/`. Hai registry pack có thể thay đổi theo thời gian. Custom rule debug kiểm tra mẫu `debug=True` trong mã nguồn. Không cần sửa rule hoặc workflow.

## Giai đoạn 4 — Nghiệm thu Gitleaks (TV2) ngày 10/12/2026

**Kết quả PASS local.** Dùng Gitleaks 8.30.1 bản Windows, cùng phiên bản với image `ghcr.io/gitleaks/gitleaks:v8.30.1` trong workflow. Cấu hình `security/gitleaks/.gitleaks.toml` bật rule mặc định và không khai báo allowlist riêng. Workflow checkout đủ lịch sử với `fetch-depth: 0`, quét các commit tới được từ HEAD bằng `gitleaks git --log-opts=HEAD`, đặt `--redact=100` và xuất JSON.

| Ca thử local | Finding | Exit code |
| --- | --- | --- |
| Lịch sử HEAD của dự án, 4 commit | 0 | 0 |
| Snapshot working tree, 37 file Git theo dõi hoặc chưa bị ignore, quét bằng `gitleaks dir` | 0 | 0 |
| Repository cách ly có commit chứa token tổng hợp | 1, `github-pat` | 1 |
| Repository cách ly sau commit xóa token | 1, `github-pat` | 1 |
| Nhánh mới bắt đầu từ commit sạch trước fixture | 0 | 0 |

- Kiểm tra stdout/stderr và JSON theo giá trị fixture. Token gốc vắng mặt ở cả lượt thông thường và lượt `--verbose`. Log verbose và các trường JSON `Secret`, `Match` có dấu che `REDACTED`.
- [Báo cáo sạch có sẵn](reports/gitleaks-report.json) là mảng rỗng. Báo cáo và log mới nằm trong `.tools/verification/gitleaks-phase4-3odl2qix/reports/`. Repository fixture nằm trong cùng thư mục kiểm thử cách ly và không thuộc lịch sử dự án.
- Đối chiếu YAML và chạy actionlint thành công. Theo cấu hình, bước upload dùng `always()` để thử tải artifact `gitleaks-report` nếu JSON được tạo. Khi Gitleaks fail, `needs` chặn `build-and-push`, vì vậy bước push image và job `deploy` phụ thuộc build không chạy. Chưa xác minh bằng lần chạy GitHub Actions thật.
- `git --log-opts=HEAD` chỉ quét lịch sử tới được từ ref checkout. Ca `dir` bổ sung kiểm tra thay đổi local chưa commit. Khi demo khôi phục, tạo ref mới từ commit sạch trong repo cách ly và chỉ đưa các thay đổi sạch sang ref đó. Giữ nguyên lịch sử repo dự án. Không cần sửa cấu hình Gitleaks hoặc workflow.

## Giai đoạn 3 — Nghiệm thu Docker và Nginx ngày 10/12/2026

**Kết quả PASS.** Nghiệm thu trên stack local `devsecops-dast-verification` hiện có. Docker CLI và Engine 29.9.3, Compose v5.7.0. Giữ nguyên Dockerfile, .dockerignore, Compose và Nginx.

- Dùng lại image `devsecops-demo:local` đã build thành công ở lượt trước từ `python:3.12-alpine`. Image đang chạy là Linux/amd64, Alpine 3.25.0, Python 3.12.16 và có nhãn phiên bản `local-check`. SHA-256 của tệp ứng dụng và `requirements.txt` khớp workspace sau khi chuẩn hóa xuống dòng. Dockerfile chỉ cài requirements runtime. `.dockerignore` loại Git, môi trường ảo, cache, test và báo cáo khỏi build context.
- Trong container app, `id` xác nhận `appuser` có UID/GID 1000. `python -m pip check` qua. `pip list` xác nhận FastAPI 0.135.1, Uvicorn 0.41.0 và Jinja2 3.1.6, cùng các dependency bắc cầu. pytest và HTTPX2 không có trong image.
- `docker compose config`, `docker compose ps` và `docker inspect` xác nhận hai service `app` và `nginx` trên bridge `devsecops-dast-verification_default`. App chạy cổng nội bộ 8000 với `APP_ENV=production`. Nginx 1.30.9 publish `127.0.0.1:18082 → 80/tcp`, chờ app healthy và chuyển tiếp tới `http://app:8000`. File Nginx mount chỉ đọc khớp workspace, `nginx -t` qua.
- Cả hai container healthy, không có probe thất bại liên tiếp và restart count bằng 0 tại lúc kiểm tra. Probe app gọi health qua cổng nội bộ của FastAPI. Probe Nginx gọi qua proxy. `docker compose logs` trong cửa sổ nghiệm thu không ghi nhận lỗi ứng dụng, lỗi upstream hay HTTP 5xx.
- Kiểm tra qua Nginx đạt bảy HTTP 200 và một HTTP 404 đúng dự kiến. Bốn security header có mặt trên mọi phản hồi được thử, gồm 404. Edge headless xác nhận trạng thái trang chủ, CSS thực tế, Swagger UI và ReDoc, không ghi nhận lỗi CSP hoặc lỗi JavaScript. Giá trị header và chi tiết tuyến có trong `docs/TESTING.md`.
- Không có lỗi cản trở nghiệm thu. Stack local phục vụ HTTP. Swagger UI và ReDoc vẫn cần CDN theo chính sách CSP riêng của các tuyến tài liệu. Không build lại hoặc khởi động lại container trong lượt này.

## Giai đoạn 2 — Nghiệm thu FastAPI và Automated Testing ngày 10/12/2026

**Kết quả PASS.** Đã rà soát `app/`, `tests/`, hai file requirements và Makefile. FastAPI phục vụ trang chủ Jinja2, CSS và tài liệu API. Router có một API nghiệp vụ `GET /api/health`. Trang chủ và API đọc phiên bản và môi trường từ cùng hàm `get_system_status()`.

- Bổ sung đúng một test trong `tests/test_main.py` để bảo vệ giá trị mặc định `1.0.0` và `production` khi hai biến môi trường chưa được đặt. Năm test trước đó đã bao phủ các chức năng chính và trường hợp cấu hình ghi đè. Giữ nguyên logic ứng dụng và các dependency.
- Chạy `./.venv/Scripts/python.exe -m pytest -v` với Python 3.12.16. Tổng 6 test, PASS 6, FAIL 0. Chạy `./.venv/Scripts/python.exe -m pip check` và nhận `No broken requirements found.`
- Khởi động hai tiến trình Uvicorn tạm bằng `python -m uvicorn app.main:app --host 127.0.0.1 --port <cổng thử nghiệm>`. Mỗi lượt có bảy tuyến HTTP 200 và một tuyến sai HTTP 404. Trang chủ và health khớp phiên bản và môi trường ở cả cấu hình mặc định lẫn ghi đè. Đã dừng cả hai tiến trình.
- Cập nhật `docs/TESTING.md` với danh sách test và kết quả HTTP. Không có lỗi làm cản trở nghiệm thu. Health hiện xác nhận ứng dụng phản hồi và trả metadata. Đồ án hiện không có dịch vụ phụ thuộc để kiểm tra qua endpoint này.

## Giai đoạn 1 — Khôi phục tiến độ sau sự cố ngày 10/12/2026

PASS áp dụng cho phạm vi đã kiểm chứng ghi trong bảng. Kết quả trước sự cố được đối chiếu với báo cáo và log thực thi còn lại. Chỉ chạy lại các kiểm tra nhẹ gồm pytest, lint, kiểm tra Compose và HTTP trên stack local đang chạy. Giữ nguyên source, container và dữ liệu Docker.

| Hạng mục | Trạng thái | Kết quả kiểm thử thực tế đã có | Vấn đề còn tồn tại | Công việc tiếp theo |
| --- | --- | --- | --- | --- |
| Git và tài liệu | PASS | `git status --short --branch`, `git diff --stat`, `git diff --check` và danh sách file xác nhận nhánh `devsecops-completion` tại `575552b`, có 11 file tracked đã sửa và các file mới dự kiến. Diff check qua. | Toàn bộ thay đổi vẫn ở working tree, gồm các file mới chưa được Git theo dõi. Git có cảnh báo chuyển LF/CRLF trên Windows. | Giữ nguyên working tree cho lượt nghiệm thu tiếp theo. |
| Python và ứng dụng local | PASS | Sau sự cố, `.venv` chạy Python 3.12.16, pip 26.3.1, `pip check` hợp lệ và `pytest -q` đạt 5/5. Trước sự cố, Uvicorn trực tiếp trả HTTP 200 và health phiên bản `1.0.0`. | Uvicorn trực tiếp chưa khởi chạy lại trong lượt đối chiếu này. | Dùng `.venv` hiện tại khi nghiệm thu ứng dụng. |
| Docker, Compose và Nginx local | PASS | Sau sự cố, Docker CLI/Engine 29.9.3 và Compose v5.7.0 phản hồi. `docker compose config --quiet` và `nginx -t` qua. Stack DAST còn chạy healthy, `curl` qua cổng 18082 trả HTTP 200, đủ bốn header và `version=local-check`. Trước sự cố, build và kiểm tra giao diện bằng Edge đã qua. | Socket Docker cần quyền ngoài sandbox. Stack `devsecops-dast-verification` vẫn chạy. Hai project kiểm thử rollout và registry tạm không còn container. | Quyết định giữ hoặc dừng stack DAST trong giai đoạn được giao tiếp theo. |
| Gitleaks local | PASS | JSON lưu lại có 0 finding trên lịch sử HEAD đã quét và 0 trên snapshot working tree lúc đó. Fixture có 1 `github-pat` và trường secret đã redact. | Lần chạy local dùng bản Windows sau lỗi quyền ghi bind mount của Docker Desktop. Job CI chưa chạy. | Xác minh job và artifact ở môi trường CI khi được phép. |
| Semgrep local | PASS | JSON 1.189.0 cho thấy 7 file, 0 lỗi và 0 finding. Fixture có đúng 3 finding, gồm 2 dynamic evaluation và 1 FastAPI debug. | Kết quả dựa trên lần quét local và phiên bản rule packs khi đó. | Xác minh job container và artifact trên runner được host khi được phép. |
| Trivy local | PASS | Báo cáo ghi scan Alpine và gói Python, 0 HIGH/CRITICAL. Fixture urllib3 có 8 HIGH, gồm CVE-2021-33503. Các lớp filesystem theo thứ tự của image đang chạy khớp `Metadata.DiffIDs` trong báo cáo. | Image ID do Docker và config ID ghi trong báo cáo khác nhau. Đối chiếu lớp filesystem chỉ áp dụng cho image local. Trivy đã cảnh báo thiếu thông tin EOL Alpine 3.25. | Xác minh digest phát hành và artifact của gate trong CI khi được phép. |
| ZAP local | PASS | Hai báo cáo còn đọc được, cùng bản gốc local và trỏ tới `http://127.0.0.1`. Log Baseline ghi 8 URL, 65 PASS, 3 nhóm WARN, 0 FAIL, exit 2. JSON có 5 mục alert thuộc 3 mã quy tắc. | Cảnh báo còn lại gồm cache, Permissions-Policy và nhóm Cross-Origin. CI chưa xác minh khâu mount và upload artifact trên Ubuntu. | Nghiệm thu các WARN và báo cáo trong giai đoạn được giao. |
| Workflow và script local | PASS | Chạy lại `actionlint`, `bash -n` cho ba script và `git diff --check` thành công. Mã thực tế khớp mô tả `needs`, Trivy trước push, deploy từ push main và ZAP sau health check. | Bằng chứng chỉ xác nhận cấu hình tĩnh và từng thành phần local. | Xác minh hành vi gate và artifact trên GitHub khi được phép. |
| Deploy theo digest và rollback local | PASS | Log trước sự cố xác nhận deploy thành công theo digest, rollback từ ca sai phiên bản về `local-check`, và ca deploy đầu tiên lỗi đã dừng cả hai service với exit 1. | Lần kiểm thử rollback dùng app lỗi do phiên bản dự kiến sai trong Compose local. | Giữ bằng chứng này cho nghiệm thu deployment. |
| Dọn stack DAST sau kiểm thử | CHƯA KIỂM CHỨNG | Bước dọn cuối bị gián đoạn hoặc chưa kết thúc trước sự cố. Sau khởi động lại, hai container DAST còn chạy healthy. | Chưa hoàn tất dọn stack DAST. | Chờ quyết định của người dùng ở giai đoạn sau. |
| GitHub Actions, Docker Hub và Ubuntu thật | CHƯA KIỂM CHỨNG | Working tree và log hiện có chỉ ghi bằng chứng local. | Còn xác minh artifact CI, push/pull Docker Hub, điều kiện quyền runner và environment production, deploy, rollback và DAST trên Ubuntu. | Thực hiện từng bước khi người dùng giao nhiệm vụ và cấp quyền phù hợp. |

Tài liệu và mã nguồn nhất quán về thứ tự pipeline, phạm vi local và kết quả kiểm thử. Hai chi tiết cần đọc theo đúng phạm vi là số WARN của ZAP đếm theo mã quy tắc và mã image local của Trivy được đối chiếu qua digest lớp filesystem. Phần dưới lưu lịch sử thực hiện trước sự cố.

## 1. Kiểm tra workspace và môi trường

- Đọc mã nguồn được Git theo dõi và đối chiếu tài liệu nhóm. Working tree ban đầu sạch trên main tại 575552b, cùng commit với origin/main. Git 2.56.0.windows.3.
- Chạy `git status --short`, `git branch -avv`, `git remote -v`, `git ls-files`, `py -0p`, `docker version`, `docker compose version` và dò Docker Desktop. Python launcher chưa thấy runtime. Docker CLI, Compose và dịch vụ Docker Desktop chưa tìm thấy trong phiên.
- Tạo nhánh local `devsecops-completion` bằng `git switch -c devsecops-completion` sau khi được cấp quyền ghi Git ref.
- Tạo AGENTS.md. Thứ tự thực hiện gồm chạy ứng dụng và pytest, cấu hình scanner và gate, kiểm tra Compose, health check và rollback, rồi tổng hợp kết quả thực tế.

## 2. Chạy ứng dụng local

- Cài CPython 3.12.16 trong `.tools/` qua uv và dùng `.venv` cho ứng dụng. Chạy `python -m uvicorn app.main:app --host 127.0.0.1 --port 18001`. Trang chủ trả 200 và health báo healthy phiên bản 1.0.0.
- Tìm thấy Docker Desktop 4.99.0, Engine 29.9.3 và Compose v5.7.0 qua đường dẫn cài đặt bên ngoài sandbox. Dùng thư mục Docker CLI config riêng của dự án để tìm Compose và Buildx.
- Chạy `docker build --build-arg APP_VERSION=local-check -t devsecops-demo:local .`, `docker compose config --quiet`, `docker compose up -d --wait` và `nginx -t`. Trang chủ, health, Swagger, ReDoc, OpenAPI và CSS đều trả HTTP 200 qua Nginx. Payload health có `version=local-check`. Log Nginx và Uvicorn có dòng 200 tương ứng.
- Chỉnh `app/main.py`, Dockerfile, Docker Compose và cấu hình Nginx trong quá trình chạy thử. Đường dẫn tài nguyên FastAPI dựa trên vị trí module. Image có version khi build và chỉ chứa dependency runtime.

## 3. Automated testing

- Thêm `tests/test_main.py`, `requirements-dev.txt`, sửa Makefile và tích hợp job `automated-tests`.
- Chạy `python -m pytest -q` với dependency hiện tại. Kết quả **5 passed**. Chuyển client test từ HTTPX sang HTTPX2 sau cảnh báo deprecation của Starlette. Thực hiện lại cài dependency đầy đủ bằng `uv pip install -r requirements-dev.txt`.

## 4. Gitleaks

- Thêm `security/gitleaks/.gitleaks.toml` và job `gitleaks-scan` dùng rule mặc định, checkout full history, quét HEAD và xuất report redact 100%.
- Chạy `gitleaks git` 8.30.1 bản Windows do container Docker Desktop gặp lỗi quyền ghi bind mount. Repo hiện tại qua cả 4 commit, 0 leak. Repo thử nghiệm độc lập báo 1 finding `github-pat`, trả exit 1. Kiểm tra JSON xác nhận không chứa chuỗi gốc.

## 5. Semgrep

- Thêm hai custom rules và job `semgrep-scan`. Chạy `semgrep scan --error --strict` 1.189.0 với hai registry packs và custom rules. Quét 7 file, 0 finding.
- Quét riêng file fixture với `--no-git-ignore` để chọn file nằm trong thư mục kiểm thử bỏ qua bởi Git. Có 3 finding blocking và exit 1, gồm `eval`, `exec` và debug FastAPI.

## 6. Trivy

- Thêm `security/trivy/.trivyignore` trống ngoại lệ và bước gate trong job build. Một lần quét tạo JSON và dùng cùng bộ lọc để quyết định gate.
- Chạy `docker save` và `trivy image --input` 0.77.0 trên image ứng dụng. Kết quả exit 0, 0 HIGH/CRITICAL. Trivy nhận diện Alpine 3.25.0 và các gói Python. Công cụ báo chưa có thông tin EOL của Alpine 3.25 trong danh sách của nó.
- Docker Desktop không cho scanner ghi thư mục host bind mount. Lần chạy lại giữ kết quả trong container và trích xuất bằng `docker cp`. Fixture Jinja2 3.1.4 qua gate vì advisory mục tiêu dưới ngưỡng. Fixture urllib3 1.26.4 trả exit 1 với 8 HIGH, gồm CVE-2021-33503. Giữ nguyên bộ lọc và danh sách ngoại lệ.

## 7. ZAP và HTTP headers

- Thêm `security/zap/rules.tsv` và job `dast-zap` sau deploy. Nginx đã trả đủ bốn header qua HTTP. Chạy lại bằng Edge headless xác nhận trang chủ, CSS, Swagger và ReDoc hiển thị qua proxy. Sửa CSP ReDoc để cho phép đúng URL logo mà trình duyệt báo bị chặn.
- Chạy `zap-baseline.py` 2.17.1 với `-c rules.tsv -m 1 -T 5` sau khi kiểm tra health của Nginx. Container ZAP dùng cùng namespace mạng với Nginx local, target `http://127.0.0.1`. Tạo HTML và JSON. Kết quả 8 URL, 65 PASS, 3 WARN, 0 FAIL, exit 2.
- Các WARN liên quan nội dung cache được, Permissions-Policy và Cross-Origin-Embedder-Policy. Giữ chính sách WARN và lưu báo cáo. Các kiểm tra CSP, chống clickjacking và X-Content-Type-Options qua.

## 8. Kiểm tra cấu hình workflow

- Ghim Actions theo SHA, chạy lint bằng actionlint 1.7.12. Kiểm tra YAML cho `needs`, runner, điều kiện push main, mã thoát Trivy và artifact `always()`. Docker Hub và GitHub Actions từ xa chưa thực thi.

## 9. Deployment và rollback

- Cập nhật `deploy/docker-compose.yml`, `deploy/scripts/deploy.sh`, `rollback.sh` và `health-check.sh`. Cả ứng dụng và Nginx có health check trong Compose. Script deploy kiểm tra phản hồi JSON từ Nginx và phiên bản dự kiến trước khi thành công.
- Chạy `bash -n` và thực thi deploy qua Git Bash với Docker Desktop. Push/pull thử chỉ trong registry local `127.0.0.1:18500`. Triển khai digest thử nghiệm thành công, health báo `rollback-candidate`.
- Ca sai phiên bản trả exit 1, tự phục hồi image trước và health xác nhận `local-check`. Ca deploy đầu tiên sai phiên bản trả exit 1 và dừng cả FastAPI lẫn Nginx. `docker compose ps --status running -q` không trả container cho project đó.
- Các lần thử đầu bộc lộ khoảng chờ readiness quá ngắn trên Docker Desktop. Bổ sung health check Nginx, tăng timeout có giới hạn và chờ registry local sẵn sàng trước khi chạy ca kiểm thử lại.

## 10. Tổng hợp và các mục cần xác nhận trên hạ tầng

- Tạo README.md, AGENTS.md, docs/TESTING.md và lưu báo cáo thực tế trong docs/reports/. Quét snapshot working tree bằng `gitleaks dir` cho 0 leak sau khi lược trường lịch sử build từ bản sao Trivy. Báo cáo Trivy gốc còn trong thư mục kiểm thử local.
- Lần kiểm thử cuối chạy `pytest -q`, actionlint và `git diff --check`. Kết quả 5 test qua, lint và diff check qua.
- Cần quyền và lần chạy riêng để xác minh artifact trên GitHub, quyền Docker Hub, runner group và environment production, cũng như deployment/DAST trên Ubuntu. Các kết quả rollout, rollback và ZAP ở trên đến từ Docker Desktop local.
