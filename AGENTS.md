# DevSecOps Project

- Giữ FastAPI, HTML/CSS, Docker Compose, Nginx, Docker Hub và GitHub Actions.
- TV1 phụ trách ứng dụng, nền tảng và CI/CD lõi. TV2 phụ trách Gitleaks. TV3 phụ trách Semgrep. TV4 phụ trách Trivy và Security Gate. TV5 phụ trách ZAP và báo cáo.
- Build phụ thuộc Gitleaks, Semgrep và pytest. Trivy quét image vừa build trước khi đăng Docker Hub. Publish, deploy và ZAP chỉ chạy khi push vào `main` được bảo vệ. Deploy theo digest, ZAP Baseline chạy sau health check đúng SHA.
- Kiểm thử qua điểm vào thực tế khi môi trường hỗ trợ. Ghi lệnh, kết quả và các mục chưa xác minh trong `docs/PROJECT_STATUS.md`. Phân biệt kiểm thử local, mô phỏng, rà soát tĩnh và lần chạy GitHub Actions thực tế.
- Giữ secrets ngoài mã nguồn và log. Các fixture kiểm thử scanner dùng vùng cách ly. Không push, merge, thay đổi credentials, triển khai thật hoặc quét ngoài phạm vi khi chưa được phép.
- Trao đổi và viết tài liệu bằng tiếng Việt. Dùng tiếng Anh cho định danh kỹ thuật.
