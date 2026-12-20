"""Unit and API tests for IntelliCareer Python authentication & role-based approval backend."""

from __future__ import annotations

from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.main import create_app
from app.models import (
    AccountStatus,
    ProvisionUserRequest,
    StaffAdvisorSummary,
    UserRole,
)


class FakeFirebaseService:
    """In-memory stub for FirebaseService used in unit/API tests."""

    def __init__(self) -> None:
        self.users: dict[str, dict[str, Any]] = {
            "admin-1": {
                "uid": "admin-1",
                "name": "System Admin",
                "email": "admin@intellicareer.edu",
                "role": UserRole.ADMINISTRATOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
            },
            "admin-pending": {
                "uid": "admin-pending",
                "name": "Pending Admin",
                "email": "pending.admin@intellicareer.edu",
                "role": UserRole.ADMINISTRATOR.value,
                "accountStatus": AccountStatus.PENDING.value,
                "approvalStatus": AccountStatus.PENDING.value,
                "approvedByUid": None,
                "approvedAt": None,
            },
            "placement-1": {
                "uid": "placement-1",
                "name": "Placement Lead",
                "email": "placement@intellicareer.edu",
                "role": UserRole.PLACEMENT_COORDINATOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
                "department": "Computer Science",
            },
            "advisor-1": {
                "uid": "advisor-1",
                "name": "Dr. Priya Nair",
                "email": "priya.nair@intellicareer.edu",
                "role": UserRole.STAFF_ADVISOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
                "phoneNumber": "+919876543210",
                "dateOfBirth": "1985-04-12",
                "department": "Robotics & Artificial Intelligence",
                "assignedClass": "RAI - Semester 6",
            },
            "advisor-pending": {
                "uid": "advisor-pending",
                "name": "Pending Advisor",
                "email": "pending.advisor@intellicareer.edu",
                "role": UserRole.STAFF_ADVISOR.value,
                "accountStatus": AccountStatus.PENDING.value,
                "approvalStatus": AccountStatus.PENDING.value,
                "phoneNumber": "+919876543211",
                "dateOfBirth": "1987-02-10",
                "department": "Information Technology",
                "assignedClass": "IT - Semester 4",
            },
            "student-pending": {
                "uid": "student-pending",
                "name": "Pending Student",
                "email": "student.pending@intellicareer.edu",
                "role": UserRole.STUDENT.value,
                "accountStatus": AccountStatus.PENDING.value,
                "approvalStatus": AccountStatus.PENDING.value,
                "assignedStaffAdvisorUid": "advisor-1",
                "department": "Robotics & Artificial Intelligence",
            },
        }
        self._counter = 100

    def verify_token(self, id_token: str) -> dict[str, Any]:
        token_map = {
            "valid-admin-token": "admin-1",
            "valid-pending-admin-token": "admin-pending",
            "valid-advisor-token": "advisor-1",
            "valid-placement-token": "placement-1",
            "valid-student-token": "student-pending",
        }
        if id_token in token_map:
            return {"uid": token_map[id_token]}
        raise ValueError("Invalid token")

    def require_approved_user(self, id_token: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        try:
            decoded = self.verify_token(id_token)
        except ValueError as exc:
            raise FirebaseServiceError("Invalid token.", 401) from exc
        user = self.users.get(decoded["uid"])
        if not user or user.get("accountStatus") != AccountStatus.APPROVED.value:
            raise FirebaseServiceError("Approved account status is required.", 403)
        return user

    def require_approved_admin(self, id_token: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        user = self.require_approved_user(id_token)
        if user.get("role") != UserRole.ADMINISTRATOR.value:
            raise FirebaseServiceError(
                "Administrator privileges and approved status are required.", 403
            )
        return user

    def get_user_profile(self, uid: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        if uid not in self.users:
            raise FirebaseServiceError("User profile not found.", 404)
        return self.users[uid]

    def list_approved_staff_advisors(self) -> list[StaffAdvisorSummary]:
        return [
            StaffAdvisorSummary(
                uid=u["uid"],
                name=u["name"],
                email=u["email"],
                department=u["department"],
                assignedClass=u.get("assignedClass"),
            )
            for u in self.users.values()
            if u.get("role") == UserRole.STAFF_ADVISOR.value
            and u.get("accountStatus") == AccountStatus.APPROVED.value
        ]

    def provision_user(
        self,
        payload: ProvisionUserRequest,
        account_status: AccountStatus = AccountStatus.APPROVED,
        approved_by_uid: str | None = None,
    ) -> dict[str, Any]:
        from app.firebase_service import (
            FirebaseServiceError,
            build_firestore_user_document,
        )

        if payload.role in (UserRole.STUDENT, UserRole.STUDENT_COORDINATOR):
            advisor = self.users.get(payload.assignedStaffAdvisorUid or "")
            if (
                not advisor
                or advisor.get("role") != UserRole.STAFF_ADVISOR.value
                or advisor.get("accountStatus") != AccountStatus.APPROVED.value
            ):
                raise FirebaseServiceError(
                    "Selected Staff Advisor must be an approved Staff Advisor account.",
                    400,
                )

        if any(
            u.get("email", "").lower() == str(payload.email).strip().lower()
            for u in self.users.values()
        ):
            raise FirebaseServiceError(
                "An account with this email address already exists.", 409
            )

        self._counter += 1
        uid = f"user-{self._counter}"
        profile = build_firestore_user_document(
            uid,
            payload,
            account_status,
            approved_by_uid=approved_by_uid,
        )
        self.users[uid] = profile
        return profile

    def list_pending_users_for_approver(self, approver: dict[str, Any]) -> list[dict[str, Any]]:
        role = approver.get("role")
        uid = approver.get("uid")
        if role == UserRole.STAFF_ADVISOR.value:
            return [
                u
                for u in self.users.values()
                if u.get("accountStatus") == AccountStatus.PENDING.value
                and u.get("assignedStaffAdvisorUid") == uid
                and u.get("role")
                in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value)
            ]
        if role == UserRole.PLACEMENT_COORDINATOR.value:
            return [
                u
                for u in self.users.values()
                if u.get("accountStatus") == AccountStatus.PENDING.value
                and u.get("role") == UserRole.STAFF_ADVISOR.value
            ]
        if role == UserRole.ADMINISTRATOR.value:
            return [
                u
                for u in self.users.values()
                if u.get("accountStatus") == AccountStatus.PENDING.value
                and u.get("role")
                in (
                    UserRole.PLACEMENT_COORDINATOR.value,
                    UserRole.ADMINISTRATOR.value,
                )
            ]
        return []

    def review_registration(
        self,
        approver: dict[str, Any],
        target_uid: str,
        approve: bool,
        rejection_reason: str | None = None,
    ) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        target = self.users.get(target_uid)
        if not target:
            raise FirebaseServiceError("User profile not found.", 404)
        if approver.get("uid") == target_uid:
            raise FirebaseServiceError(
                "A user cannot approve or reject their own registration.", 403
            )
        if target.get("accountStatus") != AccountStatus.PENDING.value:
            raise FirebaseServiceError("Only pending registrations can be reviewed.", 400)

        target_role = target.get("role")
        approver_role = approver.get("role")

        if target_role in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value):
            if (
                approver_role != UserRole.STAFF_ADVISOR.value
                or target.get("assignedStaffAdvisorUid") != approver.get("uid")
            ):
                raise FirebaseServiceError(
                    "Only the assigned Staff Advisor can review this request.", 403
                )
        elif target_role == UserRole.STAFF_ADVISOR.value:
            if approver_role != UserRole.PLACEMENT_COORDINATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Placement Coordinator can review Staff Advisors.",
                    403,
                )
        elif target_role == UserRole.PLACEMENT_COORDINATOR.value:
            if approver_role != UserRole.ADMINISTRATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Administrator can review Placement Coordinators.",
                    403,
                )
        elif target_role == UserRole.ADMINISTRATOR.value:
            if approver_role != UserRole.ADMINISTRATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Administrator can review Administrator registrations.",
                    403,
                )

        new_status = (
            AccountStatus.APPROVED.value if approve else AccountStatus.REJECTED.value
        )
        target["accountStatus"] = new_status
        target["approvalStatus"] = new_status
        target["approvedByUid"] = approver.get("uid")
        target["rejectionReason"] = None if approve else rejection_reason
        return target


@pytest.fixture()
def client() -> TestClient:
    return TestClient(create_app(service=FakeFirebaseService()))  # type: ignore[arg-type]


def test_health_endpoint(client: TestClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_staff_advisors_returns_only_approved_advisors(client: TestClient) -> None:
    response = client.get("/api/staff-advisors")
    assert response.status_code == 200
    data = response.json()
    assert len(data) == 1
    assert data[0]["uid"] == "advisor-1"


def test_student_registration_requires_advisor_and_starts_pending(
    client: TestClient,
) -> None:
    response = client.post(
        "/api/auth/register-privileged-request",
        json={
            "name": "Ravi Kumar",
            "email": "ravi@example.com",
            "password": "Password@1",
            "role": "student",
            "phoneNumber": "+919876543210",
            "dateOfBirth": "2005-03-10",
            "department": "Robotics & Artificial Intelligence",
            "batch": "2023–2027",
            "currentSemester": 6,
            "cgpa": 8.8,
            "assignedStaffAdvisorUid": "advisor-1",
        },
    )
    assert response.status_code == 201
    body = response.json()
    assert body["accountStatus"] == "pending"
    assert body["approvalStatus"] == "pending"
    assert body["assignedStaffAdvisorUid"] == "advisor-1"
    assert "password" not in body


def test_public_admin_registration_creates_pending_and_blocks_duplicates(
    client: TestClient,
) -> None:
    payload = {
        "name": "Applicant Admin",
        "email": "applicant.admin@example.com",
        "password": "Password@1",
        "role": "administrator",
    }
    response = client.post("/api/auth/register-privileged-request", json=payload)
    assert response.status_code == 201
    body = response.json()
    assert body["role"] == "administrator"
    assert body["accountStatus"] == "pending"
    assert body["approvalStatus"] == "pending"
    assert body["approvedByUid"] is None
    assert "password" not in body

    duplicate = client.post("/api/auth/register-privileged-request", json=payload)
    assert duplicate.status_code == 409


def test_admin_pending_approval_rejection_and_security_guards(
    client: TestClient,
) -> None:
    # Pending admin cannot access admin endpoints
    pending_access = client.get(
        "/api/admin/pending-users",
        headers={"Authorization": "Bearer valid-pending-admin-token"},
    )
    assert pending_access.status_code == 403

    # Non-admin roles cannot approve pending admin
    for token in ("valid-advisor-token", "valid-placement-token"):
        denied = client.post(
            "/api/approvals/review",
            headers={"Authorization": f"Bearer {token}"},
            json={"uid": "admin-pending", "approve": True},
        )
        assert denied.status_code == 403

    # Approved admin cannot self-approve or alter already-approved admin
    self_approve = client.post(
        "/api/admin/approve-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "admin-1", "approve": False, "reason": "No"},
    )
    assert self_approve.status_code == 403

    # Approved admin sees pending admin in list
    listed = client.get(
        "/api/admin/pending-users",
        headers={"Authorization": "Bearer valid-admin-token"},
    )
    assert listed.status_code == 200
    assert any(u["uid"] == "admin-pending" for u in listed.json())

    # Approved admin approves pending admin
    approved = client.post(
        "/api/admin/approve-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "admin-pending", "approve": True},
    )
    assert approved.status_code == 200
    assert approved.json()["accountStatus"] == "approved"
    assert approved.json()["approvedByUid"] == "admin-1"

    # Re-reviewing already-approved admin fails
    re_review = client.post(
        "/api/admin/approve-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "admin-pending", "approve": False},
    )
    assert re_review.status_code == 400

    # Register another pending admin and reject it
    created = client.post(
        "/api/auth/register-privileged-request",
        json={
            "name": "Rejected Admin",
            "email": "rejected.admin@example.com",
            "password": "Password@1",
            "role": "administrator",
        },
    )
    assert created.status_code == 201
    rejected_uid = created.json()["uid"]
    rejected = client.post(
        "/api/admin/approve-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": rejected_uid, "approve": False, "reason": "Unverified"},
    )
    assert rejected.status_code == 200
    assert rejected.json()["accountStatus"] == "rejected"
    assert rejected.json()["rejectionReason"] == "Unverified"


def test_firebase_service_admin_review_and_list_enforce_approval_rules(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from app.config import Settings
    from app.firebase_service import FirebaseService, FirebaseServiceError
    import app.firebase_service as fs_module

    docs: dict[str, dict[str, Any]] = {
        "admin-approved": {
            "uid": "admin-approved",
            "name": "System Admin",
            "email": "admin@intellicareer.edu",
            "role": "administrator",
            "accountStatus": "approved",
        },
        "admin-pending-1": {
            "uid": "admin-pending-1",
            "name": "New Admin",
            "email": "new@intellicareer.edu",
            "role": "administrator",
            "accountStatus": "pending",
            "approvalStatus": "pending",
            "approvedByUid": None,
            "approvedAt": None,
        },
    }
    claims_updated: list[tuple[str, dict[str, Any]]] = []

    class FakeDocSnap:
        def __init__(self, doc_id: str, data: dict[str, Any] | None) -> None:
            self.id = doc_id
            self._data = data
            self.exists = data is not None

        def to_dict(self) -> dict[str, Any] | None:
            return dict(self._data) if self._data is not None else None

    class FakeDocRef:
        def __init__(self, doc_id: str) -> None:
            self._doc_id = doc_id

        def get(self) -> FakeDocSnap:
            return FakeDocSnap(self._doc_id, docs.get(self._doc_id))

        def update(self, updates: dict[str, Any]) -> None:
            docs[self._doc_id].update(updates)

    class FakeQuery:
        def __init__(self, filters: list[tuple[str, Any]]) -> None:
            self._filters = filters

        def where(self, field: str, op: str, value: Any) -> "FakeQuery":
            return FakeQuery([*self._filters, (field, value)])

        def stream(self) -> list[FakeDocSnap]:
            return [
                FakeDocSnap(doc_id, data)
                for doc_id, data in docs.items()
                if all(data.get(field) == value for field, value in self._filters)
            ]

    class FakeCollection:
        def document(self, doc_id: str) -> FakeDocRef:
            return FakeDocRef(doc_id)

        def where(self, field: str, op: str, value: Any) -> FakeQuery:
            return FakeQuery([(field, value)])

    class FakeDB:
        def collection(self, name: str) -> FakeCollection:
            return FakeCollection()

    service = FirebaseService(
        Settings(
            firebase_credentials_path="",
            firebase_project_id="intellicareer-8fc5f",
            allowed_origins=["http://localhost:8080"],
        )
    )
    monkeypatch.setattr(service, "ensure_initialized", lambda: None)
    monkeypatch.setattr(service, "_db", lambda: FakeDB())
    monkeypatch.setattr(
        fs_module.auth,
        "set_custom_user_claims",
        lambda uid, claims: claims_updated.append((uid, dict(claims))),
    )

    # Pending admin receives empty pending list even if called directly.
    assert service.list_pending_users_for_approver(docs["admin-pending-1"]) == []

    # Approved admin sees pending admin.
    pending_list = service.list_pending_users_for_approver(docs["admin-approved"])
    assert [u["uid"] for u in pending_list] == ["admin-pending-1"]

    # Non-admin cannot approve pending admin.
    with pytest.raises(FirebaseServiceError):
        service.review_registration(
            approver={
                "uid": "pc-1",
                "role": "placement_coordinator",
                "accountStatus": "approved",
            },
            target_uid="admin-pending-1",
            approve=True,
        )

    # Approved admin approves pending admin and syncs custom claims.
    result = service.review_registration(
        approver=docs["admin-approved"],
        target_uid="admin-pending-1",
        approve=True,
    )
    assert result["accountStatus"] == "approved"
    assert docs["admin-pending-1"]["approvedByUid"] == "admin-approved"
    assert claims_updated == [
        ("admin-pending-1", {"role": "administrator", "accountStatus": "approved"})
    ]


def test_role_based_approval_matrix(client: TestClient) -> None:
    # Admin CANNOT approve Student or Staff Advisor
    admin_student = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "student-pending", "approve": True},
    )
    assert admin_student.status_code == 403

    admin_advisor = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "advisor-pending", "approve": True},
    )
    assert admin_advisor.status_code == 403

    # Assigned Staff Advisor CAN approve Student
    advisor_student = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-advisor-token"},
        json={"uid": "student-pending", "approve": True},
    )
    assert advisor_student.status_code == 200
    assert advisor_student.json()["accountStatus"] == "approved"
    assert advisor_student.json()["approvedByUid"] == "advisor-1"

    # Placement Coordinator CAN approve Staff Advisor
    placement_advisor = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-placement-token"},
        json={"uid": "advisor-pending", "approve": True},
    )
    assert placement_advisor.status_code == 200
    assert placement_advisor.json()["accountStatus"] == "approved"
    assert placement_advisor.json()["approvedByUid"] == "placement-1"


def test_admin_cannot_bypass_approval_via_provision_endpoint(
    client: TestClient,
) -> None:
    bypass = client.post(
        "/api/admin/provision-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={
            "name": "Coord",
            "email": "coord@example.com",
            "password": "Password@1",
            "role": "student_coordinator",
            "phoneNumber": "+919876543210",
            "dateOfBirth": "2004-05-15",
            "department": "Robotics & Artificial Intelligence",
            "currentSemester": 6,
            "assignedStaffAdvisorUid": "advisor-1",
        },
    )
    assert bypass.status_code == 403

    allowed_admin = client.post(
        "/api/admin/provision-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={
            "name": "New Admin",
            "email": "newadmin@example.com",
            "password": "Password@1",
            "role": "administrator",
        },
    )
    assert allowed_admin.status_code == 201
    assert allowed_admin.json()["accountStatus"] == "approved"


def test_validation_rejects_bad_password_phone_and_cgpa() -> None:
    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="password@1",
            role=UserRole.STUDENT,
            phoneNumber="+919876543210",
            dateOfBirth="2005-01-01",
            department="Robotics & Artificial Intelligence",
            batch="2023–2027",
            currentSemester=5,
            cgpa=8.5,
            assignedStaffAdvisorUid="advisor-1",
        )

    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="Password@1",
            role=UserRole.STUDENT,
            phoneNumber="+9112345",
            dateOfBirth="2005-01-01",
            department="Information Technology",
            batch="2023–2027",
            currentSemester=5,
            cgpa=8.5,
            assignedStaffAdvisorUid="advisor-1",
        )

    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="Password@1",
            role=UserRole.STUDENT,
            phoneNumber="+919876543210",
            dateOfBirth="2005-01-01",
            department="Information Technology",
            batch="2023–2027",
            currentSemester=5,
            cgpa=10.5,
            assignedStaffAdvisorUid="advisor-1",
        )


def test_config_handles_wildcard_allowed_origins(monkeypatch: pytest.MonkeyPatch) -> None:
    from app.config import DEFAULT_ALLOWED_ORIGINS, get_settings

    monkeypatch.setenv("ALLOWED_ORIGINS", "*")
    settings = get_settings()
    assert settings.allowed_origins == list(DEFAULT_ALLOWED_ORIGINS)


def test_ensure_initialized_rejects_missing_credentials_file(
    tmp_path: Any, monkeypatch: pytest.MonkeyPatch
) -> None:
    from app.config import Settings
    from app.firebase_service import FirebaseService, FirebaseServiceError
    import firebase_admin

    monkeypatch.setattr(firebase_admin, "_apps", {})
    missing = tmp_path / "does-not-exist.json"
    service = FirebaseService(
        Settings(
            firebase_credentials_path=str(missing),
            firebase_project_id="intellicareer-8fc5f",
            allowed_origins=["http://localhost:8080"],
        )
    )
    with pytest.raises(FirebaseServiceError, match="does not exist"):
        service.ensure_initialized()


def _make_fake_firestore(docs: dict[str, dict[str, Any]]) -> Any:
    class FakeDocSnap:
        def __init__(self, doc_id: str, data: dict[str, Any] | None) -> None:
            self.id = doc_id
            self._data = data
            self.exists = data is not None

        def to_dict(self) -> dict[str, Any] | None:
            return dict(self._data) if self._data is not None else None

    class FakeDocRef:
        def __init__(self, doc_id: str) -> None:
            self._doc_id = doc_id

        def get(self) -> FakeDocSnap:
            return FakeDocSnap(self._doc_id, docs.get(self._doc_id))

        def set(self, data: dict[str, Any]) -> None:
            docs[self._doc_id] = dict(data)

    class FakeQuery:
        def __init__(self, filters: list[tuple[str, Any]]) -> None:
            self._filters = filters

        def where(self, field: str, op: str, value: Any) -> "FakeQuery":
            assert op == "=="
            return FakeQuery([*self._filters, (field, value)])

        def stream(self) -> list[FakeDocSnap]:
            out: list[FakeDocSnap] = []
            for doc_id, data in docs.items():
                if all(data.get(field) == value for field, value in self._filters):
                    out.append(FakeDocSnap(doc_id, data))
            return out

    class FakeCollection:
        def document(self, doc_id: str) -> FakeDocRef:
            return FakeDocRef(doc_id)

        def where(self, field: str, op: str, value: Any) -> FakeQuery:
            assert op == "=="
            return FakeQuery([(field, value)])

    class FakeDB:
        def collection(self, name: str) -> FakeCollection:
            assert name == "users"
            return FakeCollection()

    return FakeDB()


def test_bootstrap_initial_admin_creates_prevents_duplicates_and_handles_existing(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from types import SimpleNamespace
    from app.config import Settings
    from app.firebase_service import FirebaseService, FirebaseServiceError
    import app.firebase_service as fs_module

    auth_users: dict[str, Any] = {}
    firestore_docs: dict[str, dict[str, Any]] = {}
    claims_calls: list[tuple[str, dict[str, Any]]] = []
    deleted_uids: list[str] = []

    class FakeUserNotFoundError(Exception):
        pass

    class FakeEmailAlreadyExistsError(Exception):
        pass

    def fake_get_user_by_email(email: str) -> Any:
        for user in auth_users.values():
            if user.email == email:
                return user
        raise FakeUserNotFoundError(email)

    def fake_create_user(email: str, password: str, display_name: str) -> Any:
        if any(u.email == email for u in auth_users.values()):
            raise FakeEmailAlreadyExistsError(email)
        uid = f"uid-{len(auth_users) + 1}"
        user = SimpleNamespace(
            uid=uid, email=email, display_name=display_name, custom_claims={}
        )
        auth_users[uid] = user
        return user

    def fake_set_custom_user_claims(uid: str, claims: dict[str, Any]) -> None:
        auth_users[uid].custom_claims = dict(claims)
        claims_calls.append((uid, dict(claims)))

    def fake_delete_user(uid: str) -> None:
        deleted_uids.append(uid)
        auth_users.pop(uid, None)

    monkeypatch.setattr(fs_module.auth, "UserNotFoundError", FakeUserNotFoundError)
    monkeypatch.setattr(
        fs_module.auth, "EmailAlreadyExistsError", FakeEmailAlreadyExistsError
    )
    monkeypatch.setattr(fs_module.auth, "get_user_by_email", fake_get_user_by_email)
    monkeypatch.setattr(fs_module.auth, "create_user", fake_create_user)
    monkeypatch.setattr(
        fs_module.auth, "set_custom_user_claims", fake_set_custom_user_claims
    )
    monkeypatch.setattr(fs_module.auth, "delete_user", fake_delete_user)

    service = FirebaseService(
        Settings(
            firebase_credentials_path="",
            firebase_project_id="intellicareer-8fc5f",
            allowed_origins=["http://localhost:8080"],
        )
    )
    monkeypatch.setattr(service, "ensure_initialized", lambda: None)
    monkeypatch.setattr(service, "_db", lambda: _make_fake_firestore(firestore_docs))

    payload = ProvisionUserRequest(
        name="Initial Admin",
        email="admin@intellicareer.edu",
        password="Admin@1234",
        role=UserRole.ADMINISTRATOR,
    )

    # 1. First bootstrap creates Auth user, claims, and approved Firestore record.
    profile, created = service.bootstrap_initial_admin(payload)
    assert created is True
    assert profile["role"] == "administrator"
    assert profile["accountStatus"] == "approved"
    assert profile["approvalStatus"] == "approved"
    assert auth_users[profile["uid"]].custom_claims == {
        "role": "administrator",
        "accountStatus": "approved",
    }

    # 2. Re-running with same email is safe/idempotent and does not duplicate.
    profile_again, created_again = service.bootstrap_initial_admin(payload)
    assert created_again is False
    assert profile_again["uid"] == profile["uid"]
    assert len(auth_users) == 1

    # 3. Attempting to bootstrap a second admin with a different email is blocked.
    second_admin = ProvisionUserRequest(
        name="Second Admin",
        email="second@intellicareer.edu",
        password="Admin@1234",
        role=UserRole.ADMINISTRATOR,
    )
    with pytest.raises(FirebaseServiceError, match="already exists"):
        service.bootstrap_initial_admin(second_admin)
    assert len(auth_users) == 1

    # 4. Existing non-administrator account is never elevated.
    student_uid = "stu-existing"
    auth_users[student_uid] = SimpleNamespace(
        uid=student_uid,
        email="student@intellicareer.edu",
        display_name="Student",
        custom_claims={"role": "student", "accountStatus": "approved"},
    )
    firestore_docs[student_uid] = {
        "uid": student_uid,
        "name": "Student",
        "email": "student@intellicareer.edu",
        "role": "student",
        "accountStatus": "approved",
    }
    with pytest.raises(FirebaseServiceError, match="Refusing to elevate"):
        service.bootstrap_initial_admin(
            ProvisionUserRequest(
                name="Attempt Elevate",
                email="student@intellicareer.edu",
                password="Admin@1234",
                role=UserRole.ADMINISTRATOR,
            )
        )
    assert firestore_docs[student_uid]["role"] == "student"

    # 5. Orphaned Auth user (no Firestore profile) is refused safely.
    orphan_uid = "orphan-1"
    auth_users[orphan_uid] = SimpleNamespace(
        uid=orphan_uid,
        email="orphan@intellicareer.edu",
        display_name="Orphan",
        custom_claims={},
    )
    with pytest.raises(FirebaseServiceError, match="no Firestore profile"):
        service.bootstrap_initial_admin(
            ProvisionUserRequest(
                name="Orphan Admin",
                email="orphan@intellicareer.edu",
                password="Admin@1234",
                role=UserRole.ADMINISTRATOR,
            )
        )
    assert deleted_uids == []


def test_provision_user_rolls_back_auth_user_on_firestore_failure(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from types import SimpleNamespace
    from app.config import Settings
    from app.firebase_service import FirebaseService, FirebaseServiceError
    import app.firebase_service as fs_module

    deleted: list[str] = []

    class FakeEmailAlreadyExistsError(Exception):
        pass

    monkeypatch.setattr(
        fs_module.auth, "EmailAlreadyExistsError", FakeEmailAlreadyExistsError
    )
    monkeypatch.setattr(
        fs_module.auth,
        "create_user",
        lambda **kwargs: SimpleNamespace(uid="rollback-uid"),
    )
    monkeypatch.setattr(
        fs_module.auth, "set_custom_user_claims", lambda uid, claims: None
    )
    monkeypatch.setattr(
        fs_module.auth, "delete_user", lambda uid: deleted.append(uid)
    )

    class FailingDB:
        def collection(self, name: str) -> Any:
            class FailingDoc:
                def set(self, data: dict[str, Any]) -> None:
                    raise RuntimeError("Firestore unavailable")

            class FailingCol:
                def document(self, doc_id: str) -> FailingDoc:
                    return FailingDoc()

            return FailingCol()

    service = FirebaseService(
        Settings(
            firebase_credentials_path="",
            firebase_project_id="intellicareer-8fc5f",
            allowed_origins=["http://localhost:8080"],
        )
    )
    monkeypatch.setattr(service, "ensure_initialized", lambda: None)
    monkeypatch.setattr(service, "_db", lambda: FailingDB())

    with pytest.raises(FirebaseServiceError, match="rolled back Auth user"):
        service.provision_user(
            ProvisionUserRequest(
                name="Rollback Admin",
                email="rollback@intellicareer.edu",
                password="Admin@1234",
                role=UserRole.ADMINISTRATOR,
            )
        )
    assert deleted == ["rollback-uid"]


def test_bootstrap_script_exits_cleanly_when_credentials_missing(
    monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str]
) -> None:
    from scripts import bootstrap_admin

    monkeypatch.delenv("FIREBASE_CREDENTIALS_PATH", raising=False)
    monkeypatch.delenv("GOOGLE_APPLICATION_CREDENTIALS", raising=False)
    monkeypatch.setattr(
        "sys.argv",
        [
            "bootstrap_admin.py",
            "--name",
            "Admin User",
            "--email",
            "admin@intellicareer.edu",
            "--password",
            "Admin@1234",
        ],
    )
    rc = bootstrap_admin.main()
    assert rc == 1
    captured = capsys.readouterr()
    assert "FIREBASE_CREDENTIALS_PATH" in captured.err
