from dataclasses import dataclass
from typing import Dict, Optional, Callable, List
from django.db import models


class NotificationCategory(models.TextChoices):
    EVENTS = 'events', 'Events'
    GUESTS = 'guests', 'Guests'
    GATE = 'gate', 'Gate'
    SYSTEM = 'system', 'System'


class NotificationPriority(models.TextChoices):
    CRITICAL = 'critical', 'Critical'
    NORMAL = 'normal', 'Normal'
    LOW = 'low', 'Low'


@dataclass(frozen=True)
class NotificationTypeSpec:
    name: str
    category: str
    priority: str
    is_mutable: bool
    is_data_only: bool
    collapse_key_rule: Optional[Callable[[dict], str]]
    title_ar: str
    title_en: str
    body_template_ar: str
    body_template_en: str

    def get_collapse_key(self, params: dict) -> Optional[str]:
        if self.collapse_key_rule:
            try:
                return self.collapse_key_rule(params)
            except Exception:
                return self.name
        return self.name if self.priority == NotificationPriority.CRITICAL else None

    def render_title(self, *args, **kwargs) -> str:
        params = kwargs.get('params')
        locale = kwargs.get('locale', 'ar')

        if len(args) == 1:
            if isinstance(args[0], dict):
                params = args[0]
            elif isinstance(args[0], str):
                locale = args[0]
        elif len(args) >= 2:
            if isinstance(args[0], dict):
                params = args[0]
                locale = args[1]
            elif isinstance(args[0], str):
                locale = args[0]
                params = args[1]

        if params and (params.get('custom_title') or params.get('title')):
            return str(params.get('custom_title') or params.get('title'))
        if self.name == 'staff_declined' and params and (params.get('is_urgent') or params.get('urgent')):
            return 'عاجل: اعتذار عضو فريق عن الفعالية' if locale == 'ar' else 'Urgent: Staff Member Declined'
        return self.title_ar if locale == 'ar' else self.title_en

    def render_body(self, params: dict, locale: str = 'ar') -> str:
        if params and (params.get('custom_body') or params.get('body')):
            return str(params.get('custom_body') or params.get('body'))
        template = self.body_template_ar if locale == 'ar' else self.body_template_en
        try:
            return template.format(**params)
        except Exception:
            return template

    def get_refresh_scopes(self, params: Optional[dict] = None) -> List[str]:
        """
        Derive targeted LiveUpdate refresh scopes from notification type and payload parameters.
        Vocabulary: notifications, events, event:<id>, event_guests:<id>, tables:<id>, tasks, staff, venues, directory, dashboard.
        """
        p = params or {}
        if 'refresh' in p and p['refresh']:
            if isinstance(p['refresh'], list):
                return [str(s).strip() for s in p['refresh'] if str(s).strip()]
            return [s.strip() for s in str(p['refresh']).split(',') if s.strip()]

        event_id = p.get('event_id') or p.get('event')
        event_scope = f"event:{event_id}" if event_id else None
        guests_scope = f"event_guests:{event_id}" if event_id else None

        if self.name in ('staff_assigned', 'event_assigned'):
            scopes = ['notifications', 'events', 'staff']
            if event_scope:
                scopes.append(event_scope)
            return scopes
        elif self.name == 'event_unassigned':
            scopes = ['notifications', 'events', 'staff']
            if event_scope:
                scopes.append(event_scope)
            return scopes
        elif self.name in ('staff_declined', 'staff_accepted_again'):
            scopes = ['notifications', 'events', 'staff', 'dashboard']
            if event_scope:
                scopes.append(event_scope)
            return scopes
        elif self.name in ('event_reminder_day_before', 'event_reminder_2h'):
            scopes = ['notifications', 'events']
            if event_scope:
                scopes.append(event_scope)
            return scopes
        elif self.name in ('event_updated', 'event_cancelled'):
            scopes = ['notifications', 'events', 'dashboard']
            if event_scope:
                scopes.append(event_scope)
            return scopes
        elif self.name in ('rsvp_digest', 'invitation_campaign_completed', 'invitation_campaign_failed'):
            scopes = ['notifications', 'dashboard']
            if event_scope:
                scopes.append(event_scope)
            if guests_scope:
                scopes.append(guests_scope)
            return scopes
        elif self.name == 'system_alert':
            return ['notifications', 'dashboard']

        return ['notifications']


NOTIFICATION_TYPES: Dict[str, NotificationTypeSpec] = {
    'staff_assigned': NotificationTypeSpec(
        name='staff_assigned',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"staff_assign_{p.get('event_id', '')}",
        title_ar='تم تعيينك لفعالية جديدة',
        title_en='New Event Assignment',
        body_template_ar='تم تعيينك كعضو فريق في الفعالية: {event_title}',
        body_template_en='You have been assigned to event: {event_title}',
    ),
    'event_assigned': NotificationTypeSpec(
        name='event_assigned',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"event_assign_{p.get('event_id', '')}",
        title_ar='تم تعيينك لفعالية جديدة',
        title_en='New Event Assignment',
        body_template_ar='تم تعيينك في فعالية: {event_title} ({gate_name})',
        body_template_en='You have been assigned to: {event_title} ({gate_name})',
    ),
    'event_unassigned': NotificationTypeSpec(
        name='event_unassigned',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.NORMAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"event_unassign_{p.get('event_id', '')}",
        title_ar='إلغاء التعيين من الفعالية',
        title_en='Event Assignment Removed',
        body_template_ar='تم إلغاء تعيينك من فعالية: {event_title}',
        body_template_en='Your assignment to {event_title} has been removed',
    ),
    'event_updated': NotificationTypeSpec(
        name='event_updated',
        category=NotificationCategory.EVENTS,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=True,  # Silent sync wake-up push -> app runs delta sync
        collapse_key_rule=lambda p: f"event_update_{p.get('event_id', '')}",
        title_ar='تحديث في الفعالية',
        title_en='Event Updated',
        body_template_ar='تم تحديث تفاصيل الفعالية: {event_title}',
        body_template_en='Details updated for event: {event_title}',
    ),
    'event_cancelled': NotificationTypeSpec(
        name='event_cancelled',
        category=NotificationCategory.EVENTS,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"event_cancel_{p.get('event_id', '')}",
        title_ar='تم إلغاء الفعالية',
        title_en='Event Cancelled',
        body_template_ar='تم إلغاء الفعالية: {event_title}',
        body_template_en='Event has been cancelled: {event_title}',
    ),
    'event_reminder_day_before': NotificationTypeSpec(
        name='event_reminder_day_before',
        category=NotificationCategory.EVENTS,
        priority=NotificationPriority.NORMAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"event_remind_day_{p.get('event_id', '')}",
        title_ar='تذكير: الفعالية غداً',
        title_en='Reminder: Event Tomorrow',
        body_template_ar='تذكير: تبدأ فعالية {event_title} غداً. الرجاء مراجعة تفاصيل ورديتك.',
        body_template_en='Reminder: {event_title} starts tomorrow. Please check your shift details.',
    ),
    'event_reminder_2h': NotificationTypeSpec(
        name='event_reminder_2h',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"event_remind_2h_{p.get('event_id', '')}",
        title_ar='تذكير: الفعالية تبدأ بعد ساعتين',
        title_en='Reminder: Event Starts in 2 Hours',
        body_template_ar='تبدأ فعالية {event_title} خلال ساعتين. الرجاء التوجه إلى بوابتك والتحضير.',
        body_template_en='{event_title} starts in 2 hours. Please head to your assigned gate.',
    ),
    'staff_declined': NotificationTypeSpec(
        name='staff_declined',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"staff_decline_{p.get('event_id', '')}_{p.get('staff_id', '')}",
        title_ar='اعتذار عضو فريق عن الفعالية',
        title_en='Staff Member Declined Assignment',
        body_template_ar='اعتذر {staff_name} عن حضور فعالية {event_title}. السبب: {reason_display}',
        body_template_en='{staff_name} declined assignment for {event_title}. Reason: {reason_display}',
    ),
    'staff_accepted_again': NotificationTypeSpec(
        name='staff_accepted_again',
        category=NotificationCategory.GATE,
        priority=NotificationPriority.NORMAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"staff_reaccept_{p.get('event_id', '')}_{p.get('staff_id', '')}",
        title_ar='تراجع موظف عن الاعتذار',
        title_en='Staff Member Re-Accepted',
        body_template_ar='أكد {staff_name} قدرته على الحضور مجدداً في فعالية {event_title}.',
        body_template_en='{staff_name} confirmed they can work again for {event_title}.',
    ),
    'rsvp_digest': NotificationTypeSpec(
        name='rsvp_digest',
        category=NotificationCategory.GUESTS,
        priority=NotificationPriority.NORMAL,
        is_mutable=True,
        is_data_only=False,
        collapse_key_rule=lambda p: f"rsvp_digest_{p.get('event_id', '')}",
        title_ar='ملخص تأكيدات الحضور (RSVP)',
        title_en='RSVP Activity Digest',
        body_template_ar='تأكيد {confirmed_count} واعتذار {declined_count} لفعالية {event_title}',
        body_template_en='{confirmed_count} confirmed, {declined_count} declined for {event_title}',
    ),
    'system_alert': NotificationTypeSpec(
        name='system_alert',
        category=NotificationCategory.SYSTEM,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: 'system_alert',
        title_ar='تنبيه من إدارة المنصة',
        title_en='System Platform Alert',
        body_template_ar='{message}',
        body_template_en='{message}',
    ),
    'invitation_campaign_completed': NotificationTypeSpec(
        name='invitation_campaign_completed',
        category=NotificationCategory.GUESTS,
        priority=NotificationPriority.NORMAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"inv_camp_done_{p.get('campaign_id', '')}",
        title_ar='اكتمل إرسال الدعوات',
        title_en='Invitation Dispatch Completed',
        body_template_ar='تم إرسال {sent_count} دعوة لفعالية {event_title}.',
        body_template_en='Dispatched {sent_count} invitations for {event_title}.',
    ),
    'invitation_campaign_failed': NotificationTypeSpec(
        name='invitation_campaign_failed',
        category=NotificationCategory.GUESTS,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"inv_camp_fail_{p.get('campaign_id', '')}",
        title_ar='تعثر إرسال بعض الدعوات',
        title_en='Invitation Dispatch Had Failures',
        body_template_ar='فشل إرسال {failed_count} دعوة من أصل {total_targets} في {event_title}.',
        body_template_en='{failed_count} of {total_targets} invitations failed for {event_title}.',
    ),
    'whatsapp_error_spike': NotificationTypeSpec(
        name='whatsapp_error_spike',
        category=NotificationCategory.SYSTEM,
        priority=NotificationPriority.CRITICAL,
        is_mutable=False,
        is_data_only=False,
        collapse_key_rule=lambda p: f"wa_error_spike_{p.get('schema_name', 'tenant')}",
        title_ar='تنبيه: ارتفاع أخطاء إرسال واتساب',
        title_en='Alert: WhatsApp Delivery Error Spike',
        body_template_ar='ارتفعت نسبة أخطاء واتساب إلى {error_rate_pct}% ({failed_count}/{sample_size}).',
        body_template_en='WhatsApp error rate reached {error_rate_pct}% ({failed_count}/{sample_size} recent sends).',
    ),
}


def get_notification_spec(name: str) -> Optional[NotificationTypeSpec]:
    return NOTIFICATION_TYPES.get(name)
