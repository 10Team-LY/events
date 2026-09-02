import json
import uuid

def create_postman_collection():
    collection_id = str(uuid.uuid4())
    
    # Base collection structure
    collection = {
        "info": {
            "_postman_id": collection_id,
            "name": "GuestFlow API",
            "description": "Single source of truth REST API collection for GuestFlow Backend.",
            "schema": "https://schema.getpostman.com/json/collection/v2.1.0/collection.json"
        },
        "item": [],
        "variable": [
            {
                "key": "baseUrl",
                "value": "http://localhost:8000",
                "type": "string"
            },
            {
                "key": "access_token",
                "value": "your_jwt_access_token_here",
                "type": "string"
            },
            {
                "key": "tenant_id",
                "value": "demo_tenant",
                "type": "string"
            }
        ]
    }

    # Helper function to generate postman request items
    def make_request(name, method, path, headers=None, body=None, query_params=None, auth=True):
        req_headers = [
            {"key": "Content-Type", "value": "application/json", "type": "text"}
        ]
        
        if headers:
            for k, v in headers.items():
                req_headers.append({"key": k, "value": v, "type": "text"})

        # Process URL path & path parameters
        raw_path = f"{{{{baseUrl}}}}{path}"
        url_segments = [seg for seg in path.split('/') if seg]
        
        path_variables = []
        clean_segments = []
        
        for seg in url_segments:
            if seg.startswith('{') and seg.endswith('}'):
                var_name = seg[1:-1]
                clean_segments.append(f":{var_name}")
                path_variables.append({
                    "key": var_name,
                    "value": "1" if var_name == "id" else f"sample_{var_name}",
                    "description": f"URL parameter for {var_name}"
                })
            elif seg.startswith('<') and seg.endswith('>'):
                var_name = seg[1:-1]
                clean_segments.append(f":{var_name}")
                path_variables.append({
                    "key": var_name,
                    "value": f"sample_{var_name}",
                    "description": f"URL parameter for {var_name}"
                })
            else:
                clean_segments.append(seg)

        url_object = {
            "raw": raw_path,
            "host": ["{{baseUrl}}"],
            "path": clean_segments
        }

        if path_variables:
            url_object["variable"] = path_variables

        if query_params:
            url_object["query"] = [
                {"key": k, "value": str(v), "description": ""} for k, v in query_params.items()
            ]

        item = {
            "name": name,
            "request": {
                "method": method,
                "header": req_headers,
                "url": url_object
            }
        }

        # Handle Auth
        if auth:
            item["request"]["auth"] = {
                "type": "bearer",
                "bearer": [
                    {"key": "token", "value": "{{access_token}}", "type": "string"}
                ]
            }
        else:
            item["request"]["auth"] = {"type": "noauth"}

        # Handle Body
        if body:
            item["request"]["body"] = {
                "mode": "raw",
                "raw": json.dumps(body, indent=2),
                "options": {
                    "raw": {
                        "language": "json"
                    }
                }
            }

        return item

    # ---------------------------------------------------------
    # 1. Authentication & Accounts API
    # ---------------------------------------------------------
    accounts_folder = {
        "name": "1. Authentication & Accounts",
        "item": [
            make_request(
                "Login (Platform Admin)",
                "POST",
                "/api/public/accounts/login/",
                body={"username": "organizer_user", "password": "secure_password"},
                auth=False
            ),
            make_request(
                "Login (Tenant Organizer/Staff)",
                "POST",
                "/api/accounts/login/",
                headers={"X-Tenant-ID": "{{tenant_id}}"},
                body={"username": "organizer_user", "password": "secure_password"},
                auth=False
            ),
            make_request(
                "Token Refresh (Platform Admin)",
                "POST",
                "/api/public/accounts/login/refresh/",
                body={"refresh": "<jwt_refresh_token>"},
                auth=False
            ),
            make_request(
                "Token Refresh (Tenant)",
                "POST",
                "/api/accounts/login/refresh/",
                headers={"X-Tenant-ID": "{{tenant_id}}"},
                body={"refresh": "<jwt_refresh_token>"},
                auth=False
            ),
            make_request(
                "User Profile (me)",
                "GET",
                "/api/accounts/users/me/",
                auth=True
            ),
            make_request(
                "List Users",
                "GET",
                "/api/accounts/users/",
                auth=True
            ),
            make_request(
                "Create Staff User",
                "POST",
                "/api/accounts/users/",
                body={
                    "username": "gate_staff_1",
                    "email": "staff1@example.com",
                    "first_name": "Alex",
                    "last_name": "Smith",
                    "phone_number": "+1987654321",
                    "role": "staff",
                    "password": "staff_secure_password"
                },
                auth=True
            ),
            make_request("Retrieve User", "GET", "/api/accounts/users/{id}/", auth=True),
            make_request(
                "Update User",
                "PUT",
                "/api/accounts/users/{id}/",
                body={
                    "first_name": "Alex",
                    "last_name": "Updated"
                },
                auth=True
            ),
            make_request("Delete User", "DELETE", "/api/accounts/users/{id}/", auth=True)
        ]
    }

    # ---------------------------------------------------------
    # 2. Events & Gate Check-in API
    # ---------------------------------------------------------
    events_folder = {
        "name": "2. Events & Management",
        "item": [
            make_request("List Events", "GET", "/api/events/events/", auth=True),
            make_request(
                "Create Event",
                "POST",
                "/api/events/events/",
                body={
                    "title": "Annual Gala Dinner 2026",
                    "description": "Exclusive celebration and awards gala.",
                    "date": "2026-10-15T19:00:00Z",
                    "venue_name": "Grand Palace Ballroom",
                    "venue_address": "123 Royal Ave, Metropolis",
                    "is_active": True
                },
                auth=True
            ),
            make_request("Retrieve Event", "GET", "/api/events/events/{id}/", auth=True),
            make_request(
                "Update Event",
                "PUT",
                "/api/events/events/{id}/",
                body={
                    "title": "Annual Gala Dinner 2026 (Updated)",
                    "is_active": True
                },
                auth=True
            ),
            make_request("Delete Event", "DELETE", "/api/events/events/{id}/", auth=True)
        ]
    }

    tables_folder = {
        "name": "3. Table Management",
        "item": [
            make_request("List Tables", "GET", "/api/events/tables/", query_params={"event": 1}, auth=True),
            make_request(
                "Create Table",
                "POST",
                "/api/events/tables/",
                body={"event": 1, "table_number": "VIP-1", "capacity": 8},
                auth=True
            ),
            make_request("Retrieve Table", "GET", "/api/events/tables/{id}/", auth=True),
            make_request("Update Table", "PUT", "/api/events/tables/{id}/", body={"capacity": 10}, auth=True),
            make_request("Delete Table", "DELETE", "/api/events/tables/{id}/", auth=True)
        ]
    }

    guests_folder = {
        "name": "4. Guest Management",
        "item": [
            make_request("List Guests", "GET", "/api/events/guests/", query_params={"event": 1}, auth=True),
            make_request(
                "Create Guest",
                "POST",
                "/api/events/guests/",
                body={
                    "event": 1,
                    "table": 1,
                    "name": "Sarah Connor",
                    "phone": "+1234567890",
                    "allowed_companions": 1
                },
                auth=True
            ),
            make_request("Retrieve Guest", "GET", "/api/events/guests/{id}/", auth=True),
            make_request("Update Guest", "PUT", "/api/events/guests/{id}/", body={"allowed_companions": 2}, auth=True),
            make_request("Delete Guest", "DELETE", "/api/events/guests/{id}/", auth=True)
        ]
    }

    rsvp_folder = {
        "name": "5. Public RSVP Flow",
        "item": [
            make_request("View RSVP Details", "GET", "/api/events/rsvp/{qr_token}/", auth=False),
            make_request("Confirm Attendance", "POST", "/api/events/rsvp/{qr_token}/confirm/", auth=False)
        ]
    }

    checkin_folder = {
        "name": "6. Gate Check-in & Logs",
        "item": [
            make_request(
                "Gate Check-in",
                "POST",
                "/api/events/check-in/",
                body={"qr_token": "aBcD1234EfGh5678", "companions_count": 1},
                auth=True
            ),
            make_request("List Check-In Logs", "GET", "/api/events/checkin-logs/", query_params={"event": 1}, auth=True),
            make_request("Retrieve Check-In Log", "GET", "/api/events/checkin-logs/{id}/", auth=True)
        ]
    }

    # ---------------------------------------------------------
    # 3. Tenants (Multi-tenant SaaS)
    # ---------------------------------------------------------
    tenants_folder = {
        "name": "7. Tenants Management",
        "item": [
            make_request(
                "Register Tenant",
                "POST",
                "/api/public/tenants/register/",
                body={
                    "first_name": "John",
                    "last_name": "Doe",
                    "contact_email": "admin@acme.com",
                    "contact_phone": "+123456789",
                    "organizer_username": "admin",
                    "organizer_password": "securePass123"
                },
                auth=False
            ),
            make_request(
                "Tenant Provisioning Status",
                "GET",
                "/api/public/tenants/status/{schema_name}/",
                auth=False
            ),
            make_request("List Tenants", "GET", "/api/public/tenants/", auth=True)
        ]
    }

    collection["item"].extend([
        accounts_folder,
        events_folder,
        tables_folder,
        guests_folder,
        rsvp_folder,
        checkin_folder,
        tenants_folder
    ])

    return collection

if __name__ == "__main__":
    postman_data = create_postman_collection()
    
    file_name = "guestflow_postman_collection.json"
    with open(file_name, "w", encoding="utf-8") as f:
        json.dump(postman_data, f, indent=2)

    print(f"Postman collection successfully generated and saved to '{file_name}'")