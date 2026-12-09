from fastapi import APIRouter
from app.services.security_service import get_system_status

router = APIRouter(prefix="/api", tags=["API"])

@router.get("/health")
def health_check():
    return get_system_status()