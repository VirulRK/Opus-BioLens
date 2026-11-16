# Opus-BioLens Backend API

FastAPI backend service for the **Opus-BioLens** Flutter application, integrated with MongoDB Atlas.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Tech Stack](#tech-stack)
- [Directory Structure](#directory-structure)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
  - [1. Navigate to Backend Directory](#1-navigate-to-backend-directory)
  - [2. Set Up Virtual Environment](#2-set-up-virtual-environment)
  - [3. Install Dependencies](#3-install-dependencies)
  - [4. Configure Environment Variables](#4-configure-environment-variables)
- [MongoDB Atlas Setup](#mongodb-atlas-setup)
- [Running the Server](#running-the-server)
- [API Endpoints](#api-endpoints)
- [Git Workflow & Collaboration](#git-workflow--collaboration)
- [Security Guidelines](#security-guidelines)

---

## 🔍 Overview

The `biolens-backend` provides RESTful API services for the Opus-BioLens mobile application. It is designed to be lightweight, asynchronous, and securely integrated with MongoDB Atlas for cloud document storage.

---

## 🛠 Tech Stack

- **Language:** Python 3.11+
- **Framework:** [FastAPI](https://fastapi.tiangolo.com/)
- **ASGI Server:** [Uvicorn](https://www.uvicorn.org/)
- **Database Driver:** [PyMongo](https://pymongo.readthedocs.io/) (with SRV support)
- **Environment Management:** [python-dotenv](https://github.com/theskumar/python-dotenv)

---

## 📁 Directory Structure

```text
Opus-BioLens/
├── android/               # Flutter Android project
├── ios/                   # Flutter iOS project
├── lib/                   # Flutter application Dart code
├── test/                  # Flutter tests
├── biolens-backend/       # Python FastAPI backend
│   ├── .env.example       # Template for environment variables (tracked)
│   ├── .gitignore         # Backend-specific ignore rules (tracked)
│   ├── database.py        # MongoDB connection management & ping checks
│   ├── main.py            # FastAPI application routes & lifecycle
│   ├── README.md          # Backend setup and documentation
│   └── requirements.txt   # Python package dependencies
```

---

## ⚙ Prerequisites

- **Python:** 3.11 or higher
- **pip:** Python package manager
- **MongoDB Atlas:** Free M0 cluster or higher

---

## 🚀 Quick Start

### 1. Navigate to Backend Directory

From the repository root:

```bash
cd biolens-backend
```

### 2. Set Up Virtual Environment

Create and activate an isolated Python virtual environment:

#### Windows (PowerShell):
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

#### Windows (Command Prompt):
```cmd
python -m venv .venv
.\.venv\Scripts\activate.bat
```

#### macOS / Linux:
```bash
python3 -m venv .venv
source .venv/bin/activate
```

### 3. Install Dependencies

```bash
pip install -r requirements.txt
```

### 4. Configure Environment Variables

Copy the example environment file:

#### Windows (PowerShell):
```powershell
Copy-Item .env.example .env
```

#### Linux / macOS / Git Bash:
```bash
cp .env.example .env
```

Edit `.env` to include your MongoDB Atlas URI (see [MongoDB Atlas Setup](#mongodb-atlas-setup)).

---

## 🍃 MongoDB Atlas Setup

Follow these steps to connect your cloud MongoDB Atlas database:

1. **Sign in to MongoDB Atlas:** Go to [mongodb.com/cloud/atlas](https://www.mongodb.com/cloud/atlas).
2. **Create / Select Cluster:** Use a free M0 tier cluster (or your team's existing cluster).
3. **Create Database User:**
   - Go to **Security > Database Access**.
   - Click **Add New Database User**.
   - Choose **Password** authentication, choose a username and secure password, and select **Read and write to any database**.
4. **Configure Network Access:**
   - Go to **Security > Network Access**.
   - Click **Add IP Address**.
   - Add your current IP address (or `0.0.0.0/0` with caution for development if testing across multiple networks).
5. **Obtain Connection String:**
   - Go to **Deployment > Database**.
   - Click **Connect** next to your cluster.
   - Choose **Drivers** (Driver: `Python`, Version: `3.11 or later`).
   - Copy the connection URI:
     ```
     mongodb+srv://<username>:<password>@<cluster-address>/?retryWrites=true&w=majority
     ```
6. **Update `.env`:**
   Paste your connection URI into `MONGODB_URI` inside `biolens-backend/.env`:
   ```ini
   MONGODB_URI=mongodb+srv://<username>:<password>@<cluster-address>/?retryWrites=true&w=majority
   DATABASE_NAME=biolens
   ```
   *(Replace `<username>` and `<password>` with your actual Atlas database credentials)*.

---

## 🏃 Running the Server

Start the development server with automatic reloading:

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API will now be listening at:
- **Root URL:** `http://localhost:8000/`
- **Health Check:** `http://localhost:8000/health`
- **Interactive Documentation (Swagger):** `http://localhost:8000/docs`
- **Alternative Documentation (ReDoc):** `http://localhost:8000/redoc`

---

## 📡 API Endpoints

### 1. `GET /`
Returns service metadata and status.

**Sample Response:**
```json
{
  "message": "Welcome to Opus-BioLens Backend API",
  "status": "online",
  "version": "1.0.0",
  "docs_url": "/docs",
  "health_url": "/health"
}
```

### 2. `GET /health`
Returns system health and MongoDB connection status without exposing sensitive credentials.

**Sample Response (MongoDB Connected):**
```json
{
  "status": "healthy",
  "timestamp": "2026-11-16T08:45:00.000000+00:00",
  "services": {
    "api": "up",
    "database": {
      "name": "biolens",
      "status": "connected",
      "message": "connected"
    }
  }
}
```

**Sample Response (Before MongoDB URI is set):**
```json
{
  "status": "ready",
  "timestamp": "2026-11-16T08:45:00.000000+00:00",
  "services": {
    "api": "up",
    "database": {
      "name": "biolens",
      "status": "not_configured",
      "message": "MONGODB_URI not configured"
    }
  }
}
```

---

## 🤝 Git Workflow & Collaboration

To keep development orderly and prevent conflicts between frontend and backend teams:

1. **`main`**: Production-ready code only. Direct commits are restricted.
2. **`dev`**: Main integration branch for active collaboration.
3. **`feature/*`**: Feature branches branched from `dev`.
   - Backend setup branch: `feature/backend-setup`
   - Create new feature branches with: `git switch -c feature/<feature-name> dev`
4. **Pull Requests**:
   - Merge `feature/<name>` into `dev` via a reviewed GitHub Pull Request.
   - Once tested on `dev`, create a PR from `dev` into `main`.

---

## 🔒 Security Guidelines

- **Never commit `.env` files**: Ensure `.env` is listed in `.gitignore`.
- **Never hardcode credentials**: Always read connection strings and secrets from environment variables.
- **Connection timeouts**: MongoDB client timeouts are enforced to prevent request hanging when network connectivity issues occur.
- **Sanitized logs**: Error logs only output error types, never raw connection strings or passwords.
