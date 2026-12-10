from fastapi import FastAPI, Request
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from app.routers import api
from app.services.security_service import get_system_status

app = FastAPI(title="DevSecOps CI/CD Demo")

app.mount("/static", StaticFiles(directory="app/static"), name="static")
templates = Jinja2Templates(directory="app/templates")

app.include_router(api.router)

@app.get("/", response_class=HTMLResponse)
def home(request: Request):
    status = get_system_status()
    return templates.TemplateResponse(
    request=request,
    name="index.html",
    context={"status": status}
)