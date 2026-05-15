# 🌌 Pipeline Matrix & DB Migration Pipeline

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-316192?style=for-the-badge&logo=postgresql&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-005571?style=for-the-badge&logo=fastapi)
![Next JS](https://img.shields.io/badge/Next-black?style=for-the-badge&logo=next.js&logoColor=white)
![Grafana](https://img.shields.io/badge/grafana-%23F46800.svg?style=for-the-badge&logo=grafana&logoColor=white)
![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)

Welcome to the **Pipeline Matrix**! This repository contains a full-stack, local DevOps environment featuring an automated database migration pipeline and a stunning real-time Next.js monitoring dashboard. 

---

## 🏗️ System Architecture

```mermaid
graph TD;
    A[Next.js Dashboard] <-->|Polls every 3s| B(FastAPI Health API)
    B <-->|Queries| C[(PostgreSQL 16)]
    D[Flyway] -->|Applies Migrations| C
    E[pg_exporter] -->|Scrapes Metrics| C
    E --> F[Prometheus]
    F --> G[Grafana]
    G -->|Iframed| A
```

### 📦 What's inside?
1. **`db-migration-pipeline/`**: The backend infrastructure. Runs PostgreSQL, Flyway (for migrations), Prometheus & Grafana (for metrics), Jenkins (for CI/CD), and a FastAPI service to interact with the database. All containerized via Docker.
2. **`migration-dashboard/`**: The frontend application. A Next.js dashboard featuring a high-tech particle background, live migration timelines, database table telemetry, and an embedded real-time Grafana dashboard.

---

## 🚀 The Ultimate Noob Guide: How to Run This on a New PC

Don't worry if you're new to this! Follow these steps exactly, and you'll have the entire matrix running on your machine in minutes.

### Step 1: Prerequisites (What you need installed)
Before you do anything, ensure you have these three programs installed on your computer:
1. **Git**: To download this code. ([Download Git here](https://git-scm.com/downloads))
2. **Docker Desktop**: The engine that runs our backend services. ([Download Docker here](https://www.docker.com/products/docker-desktop/)) - *Make sure Docker Desktop is open and running in the background!*
3. **Node.js**: To run the frontend dashboard. ([Download Node.js here](https://nodejs.org/) - Get the "LTS" version).

### Step 2: Download the Code
1. Open your computer's terminal (Command Prompt or PowerShell on Windows, Terminal on Mac/Linux).
2. Type the following command and hit Enter:
   ```bash
   git clone <YOUR_GITHUB_REPO_URL_HERE>
   ```
   *(Note: Replace `<YOUR_GITHUB_REPO_URL_HERE>` with the actual URL of your GitHub repository).*
3. Navigate into the downloaded folder:
   ```bash
   cd <NAME_OF_THE_CLONED_FOLDER>
   ```

### Step 3: Start the Backend (The Database & APIs)
1. In your terminal, go into the backend folder:
   ```bash
   cd db-migration-pipeline
   ```
2. Tell Docker to build and start everything in the background:
   ```bash
   docker compose up -d --build
   ```
3. *Wait about 1-2 minutes.* Docker is downloading the database and setting up all the monitoring tools. You can verify it's working by opening `http://localhost:8000/health` in your browser. You should see a JSON message saying `"status": "ok"`.

### Step 4: Start the Frontend Dashboard
1. Open a **new, second terminal window** (keep the first one open or let Docker run in the background).
2. Navigate to the frontend folder. If you are at the root of the project, type:
   ```bash
   cd migration-dashboard
   ```
3. Install all the necessary packages for the frontend:
   ```bash
   npm install
   ```
4. Start the dashboard server:
   ```bash
   npm run dev
   ```

### Step 5: Enter the Matrix 🕶️
- Open your web browser and go to: **[http://localhost:3000](http://localhost:3000)**
- You will see the **Pipeline Matrix**! Scroll down to see the real-time Grafana telemetry.
- **Try it out!** Click the "Inject Users", "Inject Products", or "Simulate Orders" buttons on the dashboard. Watch the numbers go up and the Grafana charts spike in real-time!

---

## 🛑 How to Stop Everything
When you're done looking like a hacker, you can safely turn everything off:
1. In the terminal running the dashboard (`npm run dev`), press `Ctrl + C` to stop it.
2. In another terminal, navigate to the `db-migration-pipeline` folder and run:
   ```bash
   docker compose down
   ```
This safely stops and removes the running containers without deleting your data.