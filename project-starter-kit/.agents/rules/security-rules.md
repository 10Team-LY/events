# GuestFlow Mobile — Security Rules

## Authentication

Use JWT authentication according to the backend API contract.

Access tokens must not be stored insecurely.

Refresh tokens must be stored using secure storage.

---

# Secrets

Never hardcode:

- API secrets
- private keys
- passwords
- production credentials
- tokens

---

# Logging

Never log:

- passwords
- access tokens
- refresh tokens
- sensitive personal information unnecessarily

Production logging must be safe.

---

# Authorization

UI role restrictions are not security.

The backend determines authorization.

The application must still hide unauthorized functionality
for a clean user experience.

---

# Tenant Isolation

The mobile application must never manually assume that a resource
belongs to the current user.

The backend remains authoritative.

---

# QR Security

Never trust QR data directly.

QR content must be treated as untrusted input.

Do not decode a QR payload and assume that it is valid.

Ticket validation must follow the backend/local validation contract.

---

# Local Database

Sensitive local information should be minimized.

Local storage must not expose unnecessary personal information.

If encryption is required by the product/security architecture,
use an approved secure storage/database approach.

---

# Network

Use HTTPS in production.

Do not disable certificate validation in production.

---

# File Uploads

Validate:

- file type
- file size
- upload status

Do not assume a filename is trustworthy.
