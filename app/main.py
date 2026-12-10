from fastapi import FastAPI

from .config import settings

app = FastAPI(
    title=settings.APP_NAME,
    debug=settings.DEBUG
)


@app.get("/")
def root():
    return {"message": "Bonjour de Hiba - version 2"}


@app.get("/health")
def health():
    return {"ok": True}


MEDICINES = [
    {"id": 1, "name": "Paracetamol", "dosage": "500 mg"},
    {"id": 2, "name": "Ibuprofen", "dosage": "400 mg"},
    {"id": 3, "name": "Amoxicillin", "dosage": "1 g"},
]


@app.get("/medicine")
def list_medicines():
    return {"count": len(MEDICINES), "medicines": MEDICINES}
