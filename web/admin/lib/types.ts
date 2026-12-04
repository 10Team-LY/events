export type ProvisioningStatus = 'pending' | 'provisioning' | 'ready' | 'failed';

export interface ClientTenant {
  id: number;
  slug: string;
  schema_name: string;
  name: string;
  first_name: string;
  last_name: string;
  contact_email: string;
  contact_phone: string;
  paid_until: string | null;
  on_trial: boolean;
  is_active: boolean;
  created_on: string;
  provisioning_status: ProvisioningStatus;
  provisioning_error: string;
  plan_name?: string;
  plan_price?: number;
  plan_cycle?: string;
  deletion_requested_at?: string | null;
  deletion_scheduled_for?: string | null;
  latest_deletion_request?: {
    id: string;
    status: 'pending' | 'cancelled' | 'completed' | 'failed';
    requested_at: string;
    scheduled_for: string;
    completed_at: string | null;
    attempts: number;
    last_step: string;
    error: string;
  } | null;
}

export interface AdminUser {
  user_id: number;
  username: string;
  full_name: string;
  role: 'admin';
  schema_name: string;
  permissions: string[];
}

export interface AuthLoginResponse {
  access: string;
  refresh: string;
  role: string;
  permissions: string[];
  user_id: number;
  username: string;
  full_name: string;
  schema_name: string;
  tenant_slug: string | null;
  tenant_name: string;
  organization_name: string;
  must_change_password?: boolean;
}

export interface SystemMonitoringData {
  status: string;
  server_time: string;
  tenants: {
    total: number;
    active: number;
    on_trial: number;
    provisioning: {
      ready: number;
      pending: number;
      provisioning: number;
      failed: number;
    };
  };
  database: {
    status: string;
    latency_ms: number;
    total_schemas: number;
    engine: string;
  };
  celery: {
    status: string;
    broker: string;
  };
}

export interface DashboardOverviewData {
  kpis: {
    total_organizers: number;
    active_organizers: number;
    suspended_organizers: number;
    on_trial_organizers: number;
    total_events: number;
    active_events: number;
    total_guests: number;
    confirmed_rsvps: number;
    total_checkins: number;
    active_subscriptions: number;
    pending_payments: number;
    monthly_revenue: number;
  };
  activity_feed: Array<{
    id: number;
    admin: string;
    action: string;
    target_type: string;
    target_id: string;
    timestamp: string;
    details: Record<string, any>;
  }>;
  recent_organizers: Array<{
    id: number;
    slug: string;
    name: string;
    schema_name: string;
    email: string;
    created_on: string;
    status: string;
    on_trial: boolean;
    provisioning_status: string;
  }>;
  date_range: string;
}

export interface RabbitMQQueue {
  name: string;
  vhost: string;
  state: string;
  messages: number;
  messages_ready: number;
  messages_unacknowledged: number;
  consumers: number;
  publish_rate: number;
  deliver_rate: number;
  memory_bytes: number;
}

export interface RabbitMQMonitoringData {
  status: 'online' | 'offline';
  version?: string;
  cluster_name?: string;
  node?: string;
  error?: string;
  object_totals?: {
    consumers?: number;
    exchanges?: number;
    queues?: number;
    connections?: number;
    channels?: number;
  };
  queue_totals?: {
    messages?: number;
    messages_ready?: number;
    messages_unacknowledged?: number;
  };
  message_stats?: {
    publish?: number;
    deliver?: number;
    publish_rate?: number;
    deliver_rate?: number;
  };
  queues: RabbitMQQueue[];
}

export interface CeleryWorker {
  name: string;
  status: string;
  pid?: number;
  uptime?: number;
  concurrency?: number;
  active_tasks_count: number;
  reserved_tasks_count: number;
  registered_tasks: string[];
  active_tasks: Array<{
    id: string;
    name: string;
    args: string;
    time_start: number;
  }>;
}

export interface CeleryMonitoringData {
  status: string;
  total_workers: number;
  workers: CeleryWorker[];
  error?: string;
}

export interface EventOverviewItem {
  id: string;
  event_id: number;
  title: string;
  organizer_name: string;
  tenant_slug: string;
  schema_name: string;
  venue_name: string;
  date: string | null;
  status: 'upcoming' | 'live' | 'finished' | 'cancelled';
  total_guests: number;
  confirmed_guests: number;
  checkins_count: number;
}

export interface VenueOverviewItem {
  id: string;
  venue_id: number;
  name: string;
  city: string;
  address: string;
  capacity: number;
  has_location: boolean;
  events_count: number;
  organizer_name: string;
  tenant_slug: string;
  schema_name: string;
}

export interface UserOverviewItem {
  id: number;
  username: string;
  email: string;
  phone: string;
  role: string;
  tenant_name: string;
  tenant_slug: string | null;
  schema_name: string;
  created_at: string | null;
}

export interface SubscriptionPlanItem {
  id: number;
  name: string;
  slug: string;
  description: string;
  price: number;
  currency: string;
  billing_cycle: 'weekly' | 'monthly' | 'yearly';
  max_events: number;
  max_guests_per_event: number;
  is_active: boolean;
  created_at: string;
}

export interface TenantSubscriptionItem {
  tenant_id: number;
  slug: string;
  organizer_name: string;
  schema_name: string;
  contact_email: string;
  is_active: boolean;
  on_trial: boolean;
  paid_until: string | null;
  plan_name: string;
  plan_price: number;
  plan_cycle: string;
  created_on: string | null;
}

export interface PaymentItem {
  id: number;
  tenant_name: string;
  tenant_slug: string;
  plan_name: string;
  amount: number;
  currency: string;
  payment_method: string;
  reference_number: string;
  receipt_url: string;
  status: 'pending' | 'approved' | 'rejected';
  admin_notes: string;
  submitted_by: string;
  submitted_at: string | null;
  reviewed_at: string | null;
}

export interface WhatsAppTenantSummary {
  schema_name: string;
  name: string;
  provider: string;
  messaging_tier: string;
  daily_cap: number;
  used_today: number;
  quality_rating: 'GREEN' | 'YELLOW' | 'RED' | string;
  queued: number;
  sent: number;
  delivered: number;
  read: number;
  failed: number;
  opted_out: number;
  last_spike_alert_at: string | null;
}

export interface WhatsAppAlertItem {
  id: number;
  tenant_schema: string;
  details: Record<string, any>;
  created_at: string;
}

export interface WhatsAppMonitoringData {
  summary: {
    queued: number;
    sent: number;
    delivered: number;
    read?: number;
    failed: number;
    opted_out?: number;
    total_attempted: number;
    success_rate: number;
  };
  provider: {
    name: string;
    is_placeholder?: boolean;
    status: string;
    avg_latency_ms: number;
  };
  tier_limits?: {
    quality_rating: 'GREEN' | 'YELLOW' | 'RED' | string;
    messaging_tier: string;
    used_today: number;
    daily_cap: number;
  };
  per_tenant?: WhatsAppTenantSummary[];
  recent_alerts?: WhatsAppAlertItem[];
}

export interface AuditLogItem {
  id: number;
  admin_username: string;
  action: string;
  target_type: string;
  target_id: string;
  details: Record<string, any>;
  ip_address: string;
  created_at: string;
}

export interface PlatformSettingsData {
  maintenance_mode: boolean;
  allow_signups: boolean;
  default_trial_days: number;
  announcement_banner: string;
  support_email: string;
  updated_at: string;
}

export interface FCMRecipientDevice {
  id: number;
  platform: 'android' | 'ios' | 'web';
  locale: string;
  token_preview: string;
  last_seen_at: string | null;
  app_version: string;
}

export interface FCMRecipient {
  id: number;
  username: string;
  email: string;
  phone: string;
  role: 'organizer' | 'owner' | 'staff' | 'admin';
  tenant_name: string;
  tenant_slug: string | null;
  schema_name: string;
  devices_count: number;
  devices: FCMRecipientDevice[];
  created_at: string | null;
}

export interface FCMRecipientsResponse {
  count: number;
  total_active_devices: number;
  provider_name: string;
  results: FCMRecipient[];
}

export interface FCMSendRequest {
  user_directory_id: number;
  type: 'staff_assigned' | 'event_updated' | 'event_cancelled' | 'rsvp_digest' | 'system_alert';
  title?: string;
  body?: string;
  event_title?: string;
  event_id?: number | string;
  locale?: 'ar' | 'en';
  confirmed_count?: number;
  declined_count?: number;
  reason?: string;
}

export interface FCMSendResponse {
  success: boolean;
  status?: 'queued' | 'sending' | 'retrying' | 'sent' | 'failed' | 'expired' | 'no_devices';
  delivery_id?: string | null;
  message: string;
  target_user: {
    id: number;
    username: string;
    role: string;
    tenant_name?: string;
    tenant_slug?: string;
    schema_name?: string;
  };
  registered_devices_count: number;
  fcm_provider?: string;
  fcm_delivery?: {
    success_count?: number;
    failure_count?: number;
    unregistered_tokens_pruned?: number;
    transient_error_tokens?: number;
    tokens_targeted?: number;
    notice?: string;
  };
  inbox_notification_id?: number | null;
  type: string;
  params?: Record<string, any>;
  dispatched_at?: string;
  enqueued_at?: string;
}

export interface FCMDeliveryRecord {
  id: string;
  tenant_slug?: string;
  schema_name?: string;
  tenant_name?: string;
  recipient_username?: string;
  device_token_preview: string;
  notification_type: string;
  title?: string;
  body?: string;
  status: 'queued' | 'sending' | 'retrying' | 'sent' | 'failed' | 'expired' | 'no_devices';
  attempts: number;
  last_error_code?: string;
  last_error_message?: string;
  provider_message_id?: string;
  created_at: string;
  sent_at?: string | null;
  next_retry_at?: string | null;
  expires_at?: string;
}

export interface FCMDeliveriesListResponse {
  count: number;
  deliveries: FCMDeliveryRecord[];
}

