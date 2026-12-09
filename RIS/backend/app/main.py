
import os
import logging
from pathlib import Path

from fastapi import FastAPI, HTTPException, Query
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse

from app.gnuhealth import search_patients

# Chemin vers le dossier frontend
FRONTEND_DIR = Path(__file__).resolve().parents[2] / "frontend"

app = FastAPI(
    title="BRIS API",
    description="Backend du système d'information radiologique BRIS",
    version="0.1.0"
)

# Accès aux fichiers CSS, JS et images
app.mount(
    "/static",
    StaticFiles(directory=FRONTEND_DIR),
    name="static"
)


@app.get("/")
def read_root():
    return {
        "message": "Bienvenue sur l'API BRIS !",
        "status": "running"
    }


@app.get("/homepage")
def get_homepage():
    return FileResponse(FRONTEND_DIR / "html" / "homepage.html")

@app.get("/calendar")
def calendar_page():
    return FileResponse(FRONTEND_DIR / "html" / "calendar.html")


@app.get("/profile")
def profile_page():
    return FileResponse(FRONTEND_DIR / "html" / "profile.html")


@app.get("/patient-search")
def patient_search_page():
    return FileResponse(FRONTEND_DIR / "html" / "patient_search.html")



@app.get("/api/patients/search")
def api_search_patients(name: str = Query(..., min_length=1)):
    """
    Recherche des patients dans GNU Health.
    """

    username = os.getenv("GNUHEALTH_USERNAME")
    password = os.getenv("GNUHEALTH_PASSWORD")

    if not username or not password:
        raise HTTPException(
            status_code=500,
            detail="Configuration GNU Health manquante."
        )

    try:
        patients = search_patients(name, username, password)
        return {"patients": patients}

    except Exception:
        logging.exception("Erreur lors de la recherche GNU Health")

        raise HTTPException(
            status_code=502,
            detail="Impossible de communiquer avec GNU Health."
        )
