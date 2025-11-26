# Frontend Demo for User Service

### Important Notes:
- Dev Server: ```http://localhost:5173```
- API proxy: requests to ```/api/*``` are forwarded to the backend (configured in ```vite.config.ts```)
- Pages: ```/login``` → ```/register``` → ```/profile``` (PROTECTED, NEED TO LOGIN)

### Prerequisites
- Node.js (v18+) and npm
- Backend User Service running locally at```http://localhost:8001``` (env file: VITE_API_BASE)

### 1. Install
```
cd frontend
npm install
```
### 2. Environment
Create (optional) ```.env``` in ```frontend/```:
```
VITE_API_BASE=/api
```
- ```VITE_API_BASE``` is the base path used by the app to call the API.
### 3. Run
```bash
npm run dev
```
Open: ```http://localhost:5173```