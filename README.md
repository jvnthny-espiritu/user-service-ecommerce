# Scalable E-commerce Platform using Microservices: User Service

FastAPI service for user management: registration, login (JWT), profile

### Project Setup
```
├── app/
│ ├── auth.py
│ ├── crud.py
│ ├── database.py
│ ├── main.py
│ ├── models.py
│ └── schemas.py
├── tests/
│ └── test_auth.py
├── Dockerfile
├── docker-compose.dev.yml
├── requirements.txt
├── .env
└── README.md
```
### Environment Setup
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```
Dependencies included: 

- FastAPI (framework)
- SQLAlchemy (ORM)
- python-jose (JWT)
- passlib[bcrypt] (password hashing)
- python-multipart (OAuth2 forms)
- uvicorn (server)

### Database
```
sqlite:///./data/user.db
```
SQLite is used:
- for early development
- zero configuration

#### SQLAlchemy Models
##### User Model
```python
class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    full_name = Column(String, nullable=True)
```
#### Session Management
```python
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
```

### Authentication and Authorization using OAuth2/JWT
#### OAuth2 Token URL
```
POST /login
```
#### How JWT was generated
```python
create_access_token({"sub": user.email})
```
#### How JWT is structured
```json
{
  "sub": "user@example.com",
  "exp": 1735689600
}
```

<!--
### API Flow
```mermaid
flowchart TD

A[Client] ->|POST /register| B[User Service]
B ->|Create user| DB[(SQLite DB)]

A ->|POST /login| B
B ->|Validate & return JWT| A

A ->|GET /me + Bearer Token| B
B ->|Decode JWT| B
B ->|Fetch User| DB
B ->|Return user info| A
```
-->

### Testing
#### Locally
1. Run service
```bash
uvicorn app.main:app --reload --port 8001
```
2. Register user
```bash
curl -X POST http://127.0.0.1:8001/register \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "password": "secret123"}'
```
3. Login and extract token
```bash
TOKEN=$(curl -s -X POST http://127.0.0.1:8001/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=test@example.com&password=secret123" \
  | jq -r .access_token)
```
4. Using token to access protected endpoint
```bash
curl http://127.0.0.1:8001/me \
  -H "Authorization: Bearer $TOKEN"
```
#### Unit Testing with Pytest
```bash
pytest -q
```