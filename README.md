# AI-Based Rockfall Prediction - Starter Repo

This is a starter implementation for the **AI-Based Rockfall Prediction and Alert System**.
It contains a minimal backend (FastAPI) with a synthetic-data trainer and a small frontend scaffold
(React + Leaflet) to visualize risk GeoJSON.

## Structure
- backend/: FastAPI app, ML training script, requirements
- frontend/: Minimal React app scaffold (you can `npm install` and `npm start`)
- docker-compose.yml: quick stack (backend, frontend, redis, postgres-postgis)
- .vscode/: launch and tasks helpers

## Quick start (backend)
1. Open terminal -> `cd backend`
2. Create virtualenv:
   ```bash
   python -m venv .venv
   source .venv/bin/activate   # on Windows: .venv\Scripts\activate
   pip install -r app/requirements.txt
   ```
3. Train model:
   ```bash
   python app/ml/train.py
   ```
4. Run backend:
   ```bash
   python app/main.py
   ```
5. Frontend: `cd frontend && npm install && npm start`

Enjoy — modify and iterate!

