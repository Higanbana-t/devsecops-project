import os
from datetime import datetime, timezone

def get_system_status() -> dict:
    return {
        "service": "DevSecOps Demo App",
        "version": os.getenv("APP_VERSION", "1.0.0"),
        "environment": os.getenv("APP_ENV", "production"),
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "status": "healthy",
    }