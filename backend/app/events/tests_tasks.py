from decimal import Decimal
from datetime import timedelta
from django_tenants.test.cases import TenantTestCase
from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Event, EventStatus, Task, TaskPriority, TaskStatus
from events.views import TaskViewSet
from events.dashboard_view import DashboardView
from sync.models import ChangeLog, SyncSequence
from accounts.models import User

UserModel = get_user_model()


class TaskAPITestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.task_list_view = TaskViewSet.as_view({'get': 'list', 'post': 'create'})
        self.task_detail_view = TaskViewSet.as_view({
            'get': 'retrieve',
            'patch': 'partial_update',
            'delete': 'destroy',
        })
        self.task_complete_view = TaskViewSet.as_view({'post': 'complete'})
        self.task_reopen_view = TaskViewSet.as_view({'post': 'reopen'})
        self.dashboard_view = DashboardView.as_view()

        # Users
        self.organizer = UserModel.objects.create_user(
            username='organizer1',
            email='organizer1@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.other_organizer = UserModel.objects.create_user(
            username='organizer2',
            email='organizer2@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff_assigned = UserModel.objects.create_user(
            username='staff_assigned',
            email='staff1@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )
        self.staff_unassigned = UserModel.objects.create_user(
            username='staff_unassigned',
            email='staff2@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        # Events
        self.event_upcoming = Event.objects.create(
            title="Tech Summit 2026",
            date=timezone.now() + timedelta(days=5),
            organizer=self.organizer,
            status=EventStatus.UPCOMING,
        )
        self.event_upcoming.assigned_staff.add(self.staff_assigned)

        self.event_finished = Event.objects.create(
            title="Gala Dinner 2025",
            date=timezone.now() - timedelta(days=5),
            organizer=self.organizer,
            status=EventStatus.FINISHED,
        )
        self.event_finished.assigned_staff.add(self.staff_assigned)

        self.other_event = Event.objects.create(
            title="Competitor Event",
            date=timezone.now() + timedelta(days=10),
            organizer=self.other_organizer,
            status=EventStatus.UPCOMING,
        )

    def test_assignee_validation_rules(self):
        # 1. Assigning to organizer himself -> OK
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_upcoming.id,
            'title': 'Setup Stage',
            'assigned_to': self.organizer.id,
            'priority': 'high',
        }, format='json')
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.assertEqual(resp.data['data']['title'], 'Setup Stage')

        # 2. Assigning to assigned staff -> OK
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_upcoming.id,
            'title': 'Brief Gate Guards',
            'assigned_to': self.staff_assigned.id,
            'priority': 'medium',
        }, format='json')
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)

        # 3. Assigning to unassigned staff -> Rejected with 400 invalid_assignee
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_upcoming.id,
            'title': 'VIP Escort',
            'assigned_to': self.staff_unassigned.id,
        }, format='json')
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('assigned_to', resp.data)

    def test_event_state_validation_rules(self):
        # Creating task for finished event -> 400 event_not_open
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_finished.id,
            'title': 'Post-Event Clean',
        }, format='json')
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('event', resp.data)

    def test_status_derivation(self):
        now = timezone.now()
        # Overdue task
        overdue_task = Task.objects.create(
            event=self.event_upcoming,
            title='Overdue Task',
            due_at=now - timedelta(days=2),
            is_completed=False,
        )
        self.assertEqual(overdue_task.status, TaskStatus.OVERDUE)

        # Done task
        done_task = Task.objects.create(
            event=self.event_upcoming,
            title='Done Task',
            due_at=now - timedelta(days=2),
            is_completed=True,
            completed_at=now,
        )
        self.assertEqual(done_task.status, TaskStatus.DONE)

        # Open task (future due)
        open_task = Task.objects.create(
            event=self.event_upcoming,
            title='Open Task',
            due_at=now + timedelta(days=2),
            is_completed=False,
        )
        self.assertEqual(open_task.status, TaskStatus.OPEN)

        # Open task (no date)
        nodate_task = Task.objects.create(
            event=self.event_upcoming,
            title='No Date Task',
            due_at=None,
            is_completed=False,
        )
        self.assertEqual(nodate_task.status, TaskStatus.OPEN)

    def test_role_permissions_and_scoping(self):
        task_assigned = Task.objects.create(
            event=self.event_upcoming,
            title='Staff Duty',
            assigned_to=self.staff_assigned,
        )
        task_organizer = Task.objects.create(
            event=self.event_upcoming,
            title='Organizer Budget Review',
            assigned_to=self.organizer,
        )

        # Staff can only list own tasks
        req = self.factory.get('/api/events/tasks/')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        task_ids = [t['id'] for t in resp.data['results']]
        self.assertIn(task_assigned.id, task_ids)
        self.assertNotIn(task_organizer.id, task_ids)

        # Staff cannot create tasks -> 403 Forbidden
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_upcoming.id,
            'title': 'Staff self created',
        }, format='json')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

        # Staff cannot delete tasks -> 403 Forbidden
        req = self.factory.delete(f'/api/events/tasks/{task_assigned.id}/')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.task_detail_view(req, pk=task_assigned.id)
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

        # Staff cannot edit title/description -> 403 Forbidden
        req = self.factory.patch(f'/api/events/tasks/{task_assigned.id}/', {'title': 'Modified title'}, format='json')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.task_detail_view(req, pk=task_assigned.id)
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

        # Staff CAN toggle is_completed -> 200 OK
        req = self.factory.patch(f'/api/events/tasks/{task_assigned.id}/', {'is_completed': True}, format='json')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.task_detail_view(req, pk=task_assigned.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        task_assigned.refresh_from_db()
        self.assertTrue(task_assigned.is_completed)
        self.assertEqual(task_assigned.completed_by, self.staff_assigned)

    def test_complete_and_reopen_idempotency(self):
        task = Task.objects.create(
            event=self.event_upcoming,
            title='Check Sound System',
            assigned_to=self.staff_assigned,
        )

        # 1. Complete
        req = self.factory.post(f'/api/events/tasks/{task.id}/complete/')
        force_authenticate(req, user=self.staff_assigned)
        resp1 = self.task_complete_view(req, pk=task.id)
        self.assertEqual(resp1.status_code, status.HTTP_200_OK)
        task.refresh_from_db()
        self.assertTrue(task.is_completed)
        self.assertIsNotNone(task.completed_at)
        completed_at_1 = task.completed_at

        # 2. Complete again (idempotent)
        req = self.factory.post(f'/api/events/tasks/{task.id}/complete/')
        force_authenticate(req, user=self.staff_assigned)
        resp2 = self.task_complete_view(req, pk=task.id)
        self.assertEqual(resp2.status_code, status.HTTP_200_OK)
        task.refresh_from_db()
        self.assertEqual(task.completed_at, completed_at_1)

        # 3. Reopen
        req = self.factory.post(f'/api/events/tasks/{task.id}/reopen/')
        force_authenticate(req, user=self.organizer)
        resp3 = self.task_reopen_view(req, pk=task.id)
        self.assertEqual(resp3.status_code, status.HTTP_200_OK)
        task.refresh_from_db()
        self.assertFalse(task.is_completed)
        self.assertIsNone(task.completed_at)

        # 4. Reopen again (idempotent)
        req = self.factory.post(f'/api/events/tasks/{task.id}/reopen/')
        force_authenticate(req, user=self.organizer)
        resp4 = self.task_reopen_view(req, pk=task.id)
        self.assertEqual(resp4.status_code, status.HTTP_200_OK)
        self.assertFalse(task.is_completed)

    def test_facet_counts_in_list(self):
        now = timezone.now()
        # 2 open, 1 overdue, 1 done
        Task.objects.create(event=self.event_upcoming, title='T1', due_at=now + timedelta(days=1))
        Task.objects.create(event=self.event_upcoming, title='T2', due_at=None)
        Task.objects.create(event=self.event_upcoming, title='T3', due_at=now - timedelta(days=1), is_completed=False)
        Task.objects.create(event=self.event_upcoming, title='T4', due_at=now - timedelta(days=1), is_completed=True)

        req = self.factory.get('/api/events/tasks/', {'event': self.event_upcoming.id})
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        facets = resp.data['facets']
        self.assertEqual(facets['open'], 2)
        self.assertEqual(facets['overdue'], 1)
        self.assertEqual(facets['done'], 1)

    def test_mutation_envelope_and_sync_changes(self):
        # Create task returns mutation envelope with parent event cascaded
        req = self.factory.post('/api/events/tasks/', {
            'event': self.event_upcoming.id,
            'title': 'Test Envelope Mutation',
        }, format='json')
        force_authenticate(req, user=self.organizer)
        resp = self.task_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.assertIn('data', resp.data)
        self.assertIn('changes', resp.data)
        self.assertIn('tasks', resp.data['changes'])
        self.assertIn('events', resp.data['changes'])
        self.assertIn('cursor', resp.data)

        task_id = resp.data['data']['id']

        # Delete task records tombstone and returns deleted dict
        req = self.factory.delete(f'/api/events/tasks/{task_id}/')
        force_authenticate(req, user=self.organizer)
        resp_del = self.task_detail_view(req, pk=task_id)
        self.assertEqual(resp_del.status_code, status.HTTP_200_OK)
        self.assertIn('deleted', resp_del.data)
        self.assertIn('tasks', resp_del.data['deleted'])
        self.assertIn(task_id, resp_del.data['deleted']['tasks'])

    def test_tenant_isolation(self):
        # Other organizer's task
        other_task = Task.objects.create(
            event=self.other_event,
            title='Secret Competitor Plan',
        )

        # Organizer 1 cannot retrieve it
        req = self.factory.get(f'/api/events/tasks/{other_task.id}/')
        force_authenticate(req, user=self.organizer)
        resp = self.task_detail_view(req, pk=other_task.id)
        self.assertEqual(resp.status_code, status.HTTP_404_NOT_FOUND)

    def test_dashboard_tasks_integration(self):
        now = timezone.now()
        Task.objects.create(
            event=self.event_upcoming,
            title='Urgent Task',
            due_at=now - timedelta(hours=2),
            assigned_to=self.staff_assigned,
        )

        # Staff dashboard
        req = self.factory.get('/api/events/dashboard/', {'event': self.event_upcoming.id})
        force_authenticate(req, user=self.staff_assigned)
        resp_staff = self.dashboard_view(req)
        self.assertEqual(resp_staff.status_code, status.HTTP_200_OK)
        self.assertIn('tasks', resp_staff.data['hub_summary'])
        self.assertEqual(resp_staff.data['hub_summary']['tasks']['my_overdue_count'], 1)

        # Organizer dashboard
        req = self.factory.get('/api/events/dashboard/', {'event': self.event_upcoming.id})
        force_authenticate(req, user=self.organizer)
        resp_org = self.dashboard_view(req)
        self.assertEqual(resp_org.status_code, status.HTTP_200_OK)
        self.assertEqual(resp_org.data['hub_summary']['tasks']['overdue_count'], 1)
        self.assertEqual(resp_org.data['hub_summary']['tasks']['team_total'], 1)
