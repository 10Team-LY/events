from django.urls import path

from .views import (
    CardPreviewView,
    EventCampaignActionView,
    EventCampaignDetailView,
    EventCampaignListCreateView,
    EventDeliveryStatsView,
    EventGuestCardView,
    EventPassCardView,
    MessagePreviewView,
    MessagingReadinessView,
    ResendGuestInvitationView,
    SendEventInvitationsView,
    SimulateWebhookView,
    TemplatesCatalogView,
    TemplateThumbView,
    TenantMessagingConfigView,
)

urlpatterns = [
    path('templates/', TemplatesCatalogView.as_view(), name='invitations-templates'),
    path('templates/<str:template_id>/thumb/', TemplateThumbView.as_view(), name='invitations-template-thumb'),
    path('preview/', CardPreviewView.as_view(), name='invitations-preview'),
    path('message-preview/', MessagePreviewView.as_view(), name='invitations-message-preview'),
    path('messaging-config/', TenantMessagingConfigView.as_view(), name='invitations-messaging-config'),
    path('messaging/readiness/', MessagingReadinessView.as_view(), name='invitations-messaging-readiness'),
    path('events/<int:event_id>/pass-card/', EventPassCardView.as_view(), name='invitations-pass-card'),
    path(
        'events/<int:event_id>/guest-cards/<int:event_guest_id>/',
        EventGuestCardView.as_view(),
        name='invitations-guest-card',
    ),
    path('events/<int:event_id>/send/', SendEventInvitationsView.as_view(), name='invitations-send'),
    path(
        'events/<int:event_id>/guests/<int:event_guest_id>/resend/',
        ResendGuestInvitationView.as_view(),
        name='invitations-guest-resend',
    ),
    path(
        'events/<int:event_id>/delivery-stats/',
        EventDeliveryStatsView.as_view(),
        name='invitations-delivery-stats',
    ),
    path(
        'events/<int:event_id>/campaigns/',
        EventCampaignListCreateView.as_view(),
        name='invitations-campaigns',
    ),
    path(
        'events/<int:event_id>/campaigns/<uuid:campaign_id>/',
        EventCampaignDetailView.as_view(),
        name='invitations-campaign-detail',
    ),
    path(
        'events/<int:event_id>/campaigns/<uuid:campaign_id>/pause/',
        EventCampaignActionView.as_view(action_type='pause'),
        name='invitations-campaign-pause',
    ),
    path(
        'events/<int:event_id>/campaigns/<uuid:campaign_id>/resume/',
        EventCampaignActionView.as_view(action_type='resume'),
        name='invitations-campaign-resume',
    ),
    path(
        'events/<int:event_id>/campaigns/<uuid:campaign_id>/cancel/',
        EventCampaignActionView.as_view(action_type='cancel'),
        name='invitations-campaign-cancel',
    ),
    path(
        'events/<int:event_id>/simulate-webhook/',
        SimulateWebhookView.as_view(),
        name='invitations-simulate-webhook',
    ),
]
