import re

path = r'c:\Users\mahmoud abu qamar\Documents\Projects\Events-App\doc\API_DOCUMENTS.md'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

replacement = """### 1.1 Login (Token Obtain)
- **Endpoints:**
  - `POST /api/public/accounts/login/` (Unified endpoint for Admin/Organizer/Staff - no `X-Tenant-ID` required)
- **Auth:** Public (`AllowAny`)
- **Description:** Authenticates user and returns JWT token pair along with basic user profile, role, and the tenant slug.
- **Request Body:**
  ```json
  {
    "username": "organizer_user",
    "password": "secure_password"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "access": "<jwt_access_token>",
    "refresh": "<jwt_refresh_token>",
    "role": "organizer",
    "user_id": 1,
    "username": "organizer_user",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000"
  }
  ```

---

### 1.2 Token Refresh"""

content = re.sub(r'### 1\.1 Login \(Token Obtain\).*?### 1\.2 Token Refresh', replacement, content, flags=re.DOTALL)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)
print("Done")
