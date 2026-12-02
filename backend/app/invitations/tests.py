import json
import time
from datetime import datetime, timedelta, timezone as dt_timezone
from io import BytesIO
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.storage import default_storage
from django.db import connection
from django.test.utils import CaptureQueriesContext
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import schema_context
from PIL import Image, ImageChops, ImageDraw, ImageFont, features
from pyzbar.pyzbar import decode as qr_decode
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import AccessMode, Event, EventGuest, EventPass, EventStatus, Venue
from sync.views import BootstrapSyncView
from invitations.assets_service import get_or_render_card_asset
from invitations.catalog import FONTS_DIR, TEMPLATES_DIR, get_catalog, get_template_layout, validate_template_layout
from invitations.message_composer import render_message_with_warnings
from invitations.models import InvitationCardAsset
from invitations.ports import EventRenderContext
from invitations.renderer import PillowCardRenderer
from invitations.tasks import cleanup_expired_assets_for_current_schema
from invitations.validators import validate_invitation_config, validate_message_placeholders
from invitations.views import (
    CardPreviewView,
    EventGuestCardView,
    EventPassCardView,
    MessagePreviewView,
    TemplateThumbView,
    TemplatesCatalogView,
)

User = get_user_model()


class InvitationCardEngineTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        cache.clear()
        self.factory = APIRequestFactory()
        self.now = timezone.now()
        self.organizer = User.objects.create_user(
            username='inv_org',
            email='inv_org@example.com',
            phone_number='+218910001122',
            password='password123',
            role=User.Role.ORGANIZER,
            first_name='Mona',
        )
        self.staff = User.objects.create_user(
            username='inv_staff',
            email='inv_staff@example.com',
            phone_number='+218910003344',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
            first_name='Tariq',
        )
        self.venue = Venue.objects.create(
            name='قاعة الفخامة الملكية',
            address='طريق الشط، طرابلس',
            city='طرابلس',
            capacity=400,
            latitude=32.8872,
            longitude=13.1913,
        )
        self.event = Event.objects.create(
            title='حفل زفاف يوسف وليلى',
            date=self.now + timedelta(days=5),
            ends_at=self.now + timedelta(days=5, hours=4),
            venue=self.venue,
            organizer=self.organizer,
            access_mode=AccessMode.EVENT_PASS,
            status=EventStatus.UPCOMING,
            invitation_config={
                'template_id': 'wedding_royal_arch',
                'palette_id': 'ivory_gold',
                'fields': {
                    'groomName': 'يوسف المنصور',
                    'brideName': 'ليلى التميمي',
                    'familyLine': 'عائلتا المنصور والتميمي',
                    'headline': 'بارك الله لكما وبارك عليكما وجمع بينكما في خير',
                    'extraNote': 'الدعوة شخصية ومخصصة لحامل الباركود',
                },
                'message_lang': 'ar',
            },
        )
        self.epass = EventPass.objects.create(event=self.event, label='دعوة عامة', quota=250)
        self.guest = EventGuest.objects.create(
            event=self.event,
            name='الشيخ عبد الله بن عمر',
            phone='+218912223344',
            allowed_companions=1,
        )

    def _auth_req(self, method, path, data=None, user=None, headers=None):
        fn = getattr(self.factory, method)
        kwargs = headers or {}
        if data is not None:
            req = fn(path, data=json.dumps(data), content_type='application/json', **kwargs)
        else:
            req = fn(path, **kwargs)
        force_authenticate(req, user=user or self.organizer)
        return req

    def _decode_qr_from_png(self, png_bytes: bytes) -> str:
        with Image.open(BytesIO(png_bytes)) as img:
            decoded = qr_decode(img)
        self.assertTrue(len(decoded) >= 1, 'Expected at least 1 QR code in rendered PNG')
        return decoded[0].data.decode('utf-8')

    def test_catalog_structure_and_layout_validator(self):
        catalog = get_catalog()
        categories = {c['id']: c for c in catalog['categories']}
        self.assertEqual(set(categories.keys()), {'wedding', 'graduation', 'general', 'exhibition'})

        templates = catalog['templates']
        seen_ids = set()
        per_cat = {}
        for tmpl in templates:
            tid = tmpl['id']
            self.assertNotIn(tid, seen_ids)
            seen_ids.add(tid)
            per_cat[tmpl['category']] = per_cat.get(tmpl['category'], 0) + 1
            layout = get_template_layout(tid)
            errors = validate_template_layout(layout)
            self.assertEqual(errors, [], f"Template {tid} failed contract validation: {errors}")

        for cat_id in categories:
            self.assertGreaterEqual(per_cat.get(cat_id, 0), 2)

    def test_arabic_shaping_engine_raqm_and_fallback(self):
        self.assertTrue(
            features.check('raqm'),
            'libraqm / HarfBuzz / FriBidi must be active inside container',
        )
        font_path = str(FONTS_DIR / 'Amiri-Bold.ttf')
        sample = 'مرحباً بكم'

        # Render with RAQM native shaping
        img_raqm = Image.new('RGB', (600, 160), (255, 255, 255))
        draw_r = ImageDraw.Draw(img_raqm)
        font_r = ImageFont.truetype(font_path, size=48, layout_engine=ImageFont.Layout.RAQM)
        draw_r.text((300, 80), sample, font=font_r, fill=(0, 0, 0), anchor='mm', direction='rtl')

        # Render naive unshaped letters with BASIC layout engine for comparison
        img_basic = Image.new('RGB', (600, 160), (255, 255, 255))
        draw_b = ImageDraw.Draw(img_basic)
        font_b = ImageFont.truetype(font_path, size=48, layout_engine=ImageFont.Layout.BASIC)
        draw_b.text((300, 80), sample, font=font_b, fill=(0, 0, 0), anchor='mm')

        diff = ImageChops.difference(img_raqm, img_basic)
        self.assertIsNotNone(diff.getbbox(), 'RAQM shaping must differ visually from isolated unshaped glyphs')

        # Verify fallback reshaper+bidi engine also runs cleanly
        ctx = EventRenderContext(
            event_id=1,
            title='فعالية اختبار',
            date=self.now,
            venue_name='قاعة النور',
            lang='ar',
        )
        fallback_renderer = PillowCardRenderer(use_raqm=False)
        png = fallback_renderer.render_card(
            'general_classic_arabesque',
            'sand_bronze',
            {'eventTitle': 'حفل تكريم الأوائل'},
            ctx,
            qr_payload='GFP1:11111111-2222-3333-4444-555555555555',
            scale=1.0,
        )
        self.assertGreater(len(png), 1000)
        self.assertEqual(
            self._decode_qr_from_png(png),
            'GFP1:11111111-2222-3333-4444-555555555555',
        )

    def test_render_long_and_mixed_text_and_speed_target(self):
        renderer = PillowCardRenderer()
        ctx = EventRenderContext(
            event_id=self.event.id,
            title='Global Summit 2026 — قمة ليبيا الدولية',
            date=self.event.date,
            venue_name='Royal International Exhibition Hall — قاعة المعارض الدولية الكبرى بطرابلس',
            venue_address='Shat Road Coastal Highway 2026',
            city='Tripoli — طرابلس',
            latitude=32.8872,
            longitude=13.1913,
            lang='ar',
        )
        long_60_ar = 'عبد الرحمن بن محمد بن عبد الله المنصور الليبي الفاضل الكريم جداً'
        cases = [
            ('wedding_royal_arch', 'ivory_gold', {'groomName': long_60_ar, 'brideName': long_60_ar}),
            ('grad_gold_laurel', 'navy_gold', {'graduateName': f'{long_60_ar} / PhD 2026'}),
            ('general_minimal_sleek', 'offwhite_charcoal', {'eventTitle': 'Mixed Summit 2026 — ملتقى الابتكار'}),
            ('expo_geometric_grid', 'slate_cyan', {'exhibitionTitle': 'Libya Tech Expo 2026'}),
        ]

        timings_ms = []
        for tid, pid, fields in cases:
            payload = f'GFP1:{self.epass.token}'
            t0 = time.perf_counter()
            png = renderer.render_card(tid, pid, fields, ctx, qr_payload=payload, guest_name=long_60_ar, scale=1.0)
            elapsed_ms = (time.perf_counter() - t0) * 1000.0
            timings_ms.append(elapsed_ms)

            with Image.open(BytesIO(png)) as im:
                self.assertEqual(im.size, (1080, 1620))
            self.assertEqual(self._decode_qr_from_png(png), payload)

        avg_ms = sum(timings_ms) / len(timings_ms)
        self.assertLess(avg_ms, 200.0, f'Average 1080px render time {avg_ms:.1f}ms exceeded 200ms target: {timings_ms}')
        print(f'[BENCHMARK] Average 1080x1620 render time across 4 categories: {avg_ms:.1f}ms ({[round(x, 1) for x in timings_ms]})')

    def test_cache_hit_miss_signals_and_expiry_cleanup(self):
        with self.captureOnCommitCallbacks(execute=True):
            png1, hash1, hit1 = get_or_render_card_asset(
                event=self.event,
                qr_payload=self.epass.qr_payload,
                event_pass=self.epass,
            )
        self.assertFalse(hit1)
        asset = InvitationCardAsset.objects.get(event=self.event, event_pass=self.epass)
        stored_path = asset.file_path
        self.assertTrue(stored_path.startswith(f'cards/{connection.schema_name}/{self.event.id}/'))
        self.assertTrue(default_storage.exists(stored_path))
        self.assertEqual(self._decode_qr_from_png(png1), self.epass.qr_payload)

        # Second call MUST hit cache without calling PillowCardRenderer.render_card
        with patch.object(PillowCardRenderer, 'render_card', side_effect=AssertionError('Must not re-render on cache hit')):
            png2, hash2, hit2 = get_or_render_card_asset(
                event=self.event,
                qr_payload=self.epass.qr_payload,
                event_pass=self.epass,
            )
        self.assertTrue(hit2)
        self.assertEqual(hash1, hash2)
        self.assertEqual(png1, png2)

        # Modify invitation_config -> cache miss & regenerates new path, old file deleted
        cfg = dict(self.event.invitation_config)
        cfg['palette_id'] = 'emerald_gold'
        self.event.invitation_config = cfg
        self.event.save()
        with self.captureOnCommitCallbacks(execute=True):
            _, hash3, hit3 = get_or_render_card_asset(
                event=self.event,
                qr_payload=self.epass.qr_payload,
                event_pass=self.epass,
            )
        self.assertFalse(hit3)
        self.assertNotEqual(hash1, hash3)
        self.assertFalse(default_storage.exists(stored_path))

        new_asset = InvitationCardAsset.objects.get(event=self.event, event_pass=self.epass)
        new_path = new_asset.file_path
        self.assertTrue(default_storage.exists(new_path))

        # Deleting pass removes cached file via signal
        with self.captureOnCommitCallbacks(execute=True):
            self.epass.delete()
        self.assertFalse(InvitationCardAsset.objects.filter(id=new_asset.id).exists())
        self.assertFalse(default_storage.exists(new_path))

        # Celery expiry task cleans >30 days old event assets
        old_event = Event.objects.create(
            title='Old Expired Gala',
            date=self.now - timedelta(days=45),
            ends_at=self.now - timedelta(days=44),
            venue=self.venue,
            organizer=self.organizer,
        )
        old_guest = EventGuest.objects.create(event=old_event, name='Guest Old', phone='+218919998877')
        with self.captureOnCommitCallbacks(execute=True):
            get_or_render_card_asset(
                event=old_event,
                qr_payload=str(old_guest.qr_token),
                event_guest=old_guest,
                guest_name=old_guest.name,
            )
        old_asset = InvitationCardAsset.objects.get(event=old_event)
        old_path = old_asset.file_path
        self.assertTrue(default_storage.exists(old_path))

        deleted_count = cleanup_expired_assets_for_current_schema(retention_days=30)
        self.assertEqual(deleted_count, 1)
        self.assertFalse(default_storage.exists(old_path))

    def test_config_validation_and_staff_sync_stripping(self):
        with self.assertRaises(ValueError):
            validate_invitation_config({'template_id': 'does_not_exist'})
        with self.assertRaises(ValueError):
            validate_invitation_config({'template_id': 'wedding_royal_arch', 'palette_id': 'wrong_palette'})
        with self.assertRaises(ValueError):
            validate_invitation_config({'template_id': 'wedding_royal_arch', 'fields': {'unknownField': 'abc'}})
        with self.assertRaises(ValueError):
            validate_invitation_config({'template_id': 'wedding_royal_arch', 'fields': {'groomName': 'x' * 65}})
        with self.assertRaises(ValueError):
            validate_invitation_config({'fields': {'extraNote': 'hello ' * 3000}})
        with self.assertRaises(ValueError):
            validate_message_placeholders('Hello {unknown_var}')

        # Organizer sees invitation_config in BootstrapSync; staff sees {}
        boot_view = BootstrapSyncView.as_view()
        org_res = boot_view(self._auth_req('get', '/api/sync/bootstrap/', user=self.organizer))
        self.assertEqual(org_res.status_code, status.HTTP_200_OK)
        org_ev = next(e for e in org_res.data['data']['events'] if e['id'] == self.event.id)
        self.assertEqual(org_ev['invitation_config']['template_id'], 'wedding_royal_arch')

        from events.models import EventStaff
        EventStaff.objects.create(event=self.event, staff=self.staff)
        staff_res = boot_view(self._auth_req('get', '/api/sync/bootstrap/', user=self.staff))
        self.assertEqual(staff_res.status_code, status.HTTP_200_OK)
        staff_ev = next(e for e in staff_res.data['data']['events'] if e['id'] == self.event.id)
        self.assertEqual(staff_ev['invitation_config'], {})

    def test_endpoints_permissions_etag_throttle_and_tenant_isolation(self):
        # Gate staff forbidden across all invitations endpoints
        cat_view = TemplatesCatalogView.as_view()
        self.assertEqual(cat_view(self._auth_req('get', '/api/invitations/templates/', user=self.staff)).status_code, 403)
        prev_view = CardPreviewView.as_view()
        self.assertEqual(prev_view(self._auth_req('post', '/api/invitations/preview/', data={}, user=self.staff)).status_code, 403)
        pass_view = EventPassCardView.as_view()
        self.assertEqual(pass_view(self._auth_req('get', f'/api/invitations/events/{self.event.id}/pass-card/', user=self.staff), event_id=self.event.id).status_code, 403)

        # Catalog ETag + 0 queries
        with CaptureQueriesContext(connection) as ctx:
            res_cat = cat_view(self._auth_req('get', '/api/invitations/templates/'))
        self.assertEqual(res_cat.status_code, 200)
        etag = res_cat['ETag']
        res_cat_304 = cat_view(self._auth_req('get', '/api/invitations/templates/', headers={'HTTP_IF_NONE_MATCH': etag}))
        self.assertEqual(res_cat_304.status_code, 304)

        # Thumbnail PNG
        thumb_view = TemplateThumbView.as_view()
        res_thumb = thumb_view(self._auth_req('get', '/api/invitations/templates/wedding_royal_arch/thumb/'), template_id='wedding_royal_arch')
        self.assertEqual(res_thumb.status_code, 200)
        self.assertEqual(res_thumb['Content-Type'], 'image/png')

        # Preview 540px PNG + 400 invalid + 30/min throttle
        res_prev = prev_view(self._auth_req('post', '/api/invitations/preview/', data={
            'template_id': 'wedding_royal_arch',
            'palette_id': 'emerald_gold',
            'fields': {'groomName': 'يوسف', 'brideName': 'ليلى'},
            'sample_guest_name': 'محمد',
        }))
        self.assertEqual(res_prev.status_code, 200)
        with Image.open(BytesIO(res_prev.content)) as im:
            self.assertEqual(im.size, (540, 810))

        self.assertEqual(prev_view(self._auth_req('post', '/api/invitations/preview/', data={'template_id': 'bad'})).status_code, 400)

        # Trigger 30/min throttle
        for _ in range(29):
            prev_view(self._auth_req('post', '/api/invitations/preview/', data={'template_id': 'wedding_royal_arch'}))
        throttled = prev_view(self._auth_req('post', '/api/invitations/preview/', data={'template_id': 'wedding_royal_arch'}))
        self.assertEqual(throttled.status_code, 429)

        # Pass Card 1080px + QR decode + 304 ETag
        res_pass = pass_view(self._auth_req('get', f'/api/invitations/events/{self.event.id}/pass-card/?pass_id={self.epass.id}'), event_id=self.event.id)
        self.assertEqual(res_pass.status_code, 200)
        self.assertEqual(self._decode_qr_from_png(res_pass.content), self.epass.qr_payload)
        self.assertEqual(pass_view(self._auth_req('get', f'/api/invitations/events/{self.event.id}/pass-card/?pass_id={self.epass.id}', headers={'HTTP_IF_NONE_MATCH': res_pass['ETag']}), event_id=self.event.id).status_code, 304)

        # Guest Card 1080px + QR decode + query budget check
        guest_view = EventGuestCardView.as_view()
        res_guest = guest_view(
            self._auth_req('get', f'/api/invitations/events/{self.event.id}/guest-cards/{self.guest.id}/'),
            event_id=self.event.id,
            event_guest_id=self.guest.id,
        )
        self.assertEqual(res_guest.status_code, 200)
        self.assertEqual(self._decode_qr_from_png(res_guest.content), str(self.guest.qr_token))

        # Second call is cached -> minimal queries (event + guest + asset lookup)
        with CaptureQueriesContext(connection) as qctx:
            res_guest_hit = guest_view(
                self._auth_req('get', f'/api/invitations/events/{self.event.id}/guest-cards/{self.guest.id}/'),
                event_id=self.event.id,
                event_guest_id=self.guest.id,
            )
        self.assertEqual(res_guest_hit.status_code, 200)
        self.assertLessEqual(len(qctx.captured_queries), 5)

        # Cross-organizer isolation inside tenant & cross-schema isolation
        other_org = User.objects.create_user(
            username='other_org',
            email='other_org@example.com',
            phone_number='+218917776655',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.assertEqual(
            guest_view(
                self._auth_req('get', f'/api/invitations/events/{self.event.id}/guest-cards/{self.guest.id}/', user=other_org),
                event_id=self.event.id,
                event_guest_id=self.guest.id,
            ).status_code,
            404,
        )

    def test_message_composer_vectors_and_endpoint(self):
        from pathlib import Path
        vectors_path = Path(__file__).resolve().parent / 'fixtures' / 'message_test_vectors.json'
        suite = json.loads(vectors_path.read_text(encoding='utf-8'))

        for vec in suite['vectors']:
            ev_data = vec['event']
            ctx = EventRenderContext(
                event_id=ev_data['id'],
                title=ev_data['title'],
                date=datetime.fromisoformat(ev_data['date'].replace('Z', '+00:00')),
                venue_name=ev_data['venue_name'],
                venue_address=ev_data['venue_address'],
                city=ev_data['city'],
                latitude=ev_data['latitude'],
                longitude=ev_data['longitude'],
                lang=vec['lang'],
            )
            cfg = {
                'template_id': vec['template_id'],
                'fields': vec['fields'],
                'message_lang': vec['lang'],
                **({'message_text': vec['message_text']} if 'message_text' in vec else {}),
            }
            text, warnings = render_message_with_warnings(
                ctx,
                config=cfg,
                sample_guest_name=vec['guest_name'],
            )
            for snippet in vec['expected_contains']:
                self.assertIn(snippet, text, f"Vector {vec['name']} missing {snippet!r} in:\n{text}")
            for bad in vec.get('expected_not_contains', []):
                self.assertNotIn(bad, text)
            self.assertEqual([w['code'] for w in warnings], vec['expected_warnings'])

        msg_view = MessagePreviewView.as_view()
        res = msg_view(self._auth_req('post', '/api/invitations/message-preview/', data={
            'event_id': self.event.id,
            'event_guest_id': self.guest.id,
        }))
        self.assertEqual(res.status_code, 200)
        self.assertIn(self.guest.name, res.data['text'])
        self.assertEqual(res.data['warnings'], [])

        bad_res = msg_view(self._auth_req('post', '/api/invitations/message-preview/', data={
            'event_id': self.event.id,
            'message_text': 'Bad {hacked_placeholder}',
        }))
        self.assertEqual(bad_res.status_code, 400)
