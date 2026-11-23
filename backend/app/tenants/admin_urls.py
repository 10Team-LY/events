from django.urls import re_path
from .admin_views import (
    AdminDashboardOverviewView,
    AdminRabbitMQMonitoringView,
    AdminCeleryMonitoringView,
    AdminEventsOverviewView,
    AdminVenuesOverviewView,
    AdminUsersOverviewView,
    AdminSubscriptionsView,
    AdminPaymentsView,
    AdminWhatsAppMonitoringView,
    AdminAuditLogsView,
    AdminPlatformSettingsView,
    AdminFCMRecipientsView,
    AdminFCMSendTestView,
    AdminFCMDeliveryStatusView,
    AdminFCMDeliveriesListView,
    AdminFCMDeliveryRetryView,
)

urlpatterns = [
    re_path(r'^dashboard/overview/?$', AdminDashboardOverviewView.as_view(), name='admin-dashboard-overview'),
    re_path(r'^monitoring/rabbitmq/?$', AdminRabbitMQMonitoringView.as_view(), name='admin-monitoring-rabbitmq'),
    re_path(r'^monitoring/celery/?$', AdminCeleryMonitoringView.as_view(), name='admin-monitoring-celery'),
    re_path(r'^events/?$', AdminEventsOverviewView.as_view(), name='admin-events-overview'),
    re_path(r'^venues/?$', AdminVenuesOverviewView.as_view(), name='admin-venues-overview'),
    re_path(r'^users/?$', AdminUsersOverviewView.as_view(), name='admin-users-overview'),
    re_path(r'^subscriptions/?$', AdminSubscriptionsView.as_view(), name='admin-subscriptions'),
    re_path(r'^payments/?$', AdminPaymentsView.as_view(), name='admin-payments'),
    re_path(r'^communication/whatsapp/?$', AdminWhatsAppMonitoringView.as_view(), name='admin-whatsapp-monitoring'),
    re_path(r'^communication/fcm/recipients/?$', AdminFCMRecipientsView.as_view(), name='admin-fcm-recipients'),
    re_path(r'^communication/fcm/send/?$', AdminFCMSendTestView.as_view(), name='admin-fcm-send'),
    re_path(r'^communication/fcm/deliveries/?$', AdminFCMDeliveriesListView.as_view(), name='admin-fcm-deliveries-list'),
    re_path(r'^communication/fcm/deliveries/(?P<delivery_id>[0-9a-f-]+)/?$', AdminFCMDeliveryStatusView.as_view(), name='admin-fcm-delivery-status'),
    re_path(r'^communication/fcm/deliveries/(?P<delivery_id>[0-9a-f-]+)/retry/?$', AdminFCMDeliveryRetryView.as_view(), name='admin-fcm-delivery-retry'),
    re_path(r'^audit-logs/?$', AdminAuditLogsView.as_view(), name='admin-audit-logs'),
    re_path(r'^settings/?$', AdminPlatformSettingsView.as_view(), name='admin-platform-settings'),
]

