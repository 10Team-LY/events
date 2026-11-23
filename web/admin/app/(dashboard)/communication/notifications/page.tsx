'use client';

import React, { useEffect, useState, useMemo } from 'react';
import {
  Bell,
  Search,
  RefreshCw,
  Send,
  Smartphone,
  CheckCircle2,
  AlertTriangle,
  XCircle,
  Clock,
  Sparkles,
  ShieldAlert,
  Calendar,
  Users,
  ChevronDown,
  Info,
  Code2,
  Check,
  Radio,
  ExternalLink,
  Laptop
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import {
  FCMRecipient,
  FCMRecipientsResponse,
  FCMSendRequest,
  FCMSendResponse,
  FCMDeliveryRecord,
  FCMDeliveriesListResponse,
} from '@/lib/types';

interface TemplateOption {
  id: 'staff_assigned' | 'event_updated' | 'event_cancelled' | 'rsvp_digest' | 'system_alert';
  labelEn: string;
  labelAr: string;
  category: string;
  priority: 'critical' | 'normal' | 'low';
  isDataOnly: boolean;
  defaultTitleEn: string;
  defaultTitleAr: string;
  defaultBodyEn: string;
  defaultBodyAr: string;
  description: string;
  badgeColor: string;
}

const TEMPLATES: TemplateOption[] = [
  {
    id: 'staff_assigned',
    labelEn: 'Staff Assigned',
    labelAr: 'تعيين عضو فريق',
    category: 'Gate Check-in',
    priority: 'critical',
    isDataOnly: false,
    defaultTitleEn: 'New Event Assignment',
    defaultTitleAr: 'تم تعيينك لفعالية جديدة',
    defaultBodyEn: 'You have been assigned to event: {event_title}',
    defaultBodyAr: 'تم تعيينك كعضو فريق في الفعالية: {event_title}',
    description: 'High-priority banner alerting gate staff of new shift assignment',
    badgeColor: 'bg-violet-50 text-violet-700 dark:bg-violet-950/50 dark:text-violet-300 border-violet-200 dark:border-violet-800/60',
  },
  {
    id: 'event_updated',
    labelEn: 'Silent Sync Wake-up',
    labelAr: 'مزامنة خلفية صامتة',
    category: 'Events & Sync',
    priority: 'critical',
    isDataOnly: true,
    defaultTitleEn: 'Event Updated (Silent)',
    defaultTitleAr: 'تحديث في الفعالية (صامت)',
    defaultBodyEn: 'Details updated for event: {event_title}',
    defaultBodyAr: 'تم تحديث تفاصيل الفعالية: {event_title}',
    description: 'Data-only push waking up the mobile app to trigger background delta sync',
    badgeColor: 'bg-blue-50 text-blue-700 dark:bg-blue-950/50 dark:text-blue-300 border-blue-200 dark:border-blue-800/60',
  },
  {
    id: 'event_cancelled',
    labelEn: 'Event Cancelled',
    labelAr: 'إلغاء فعالية',
    category: 'Events',
    priority: 'critical',
    isDataOnly: false,
    defaultTitleEn: 'Event Cancelled',
    defaultTitleAr: 'تم إلغاء الفعالية',
    defaultBodyEn: 'Event has been cancelled: {event_title}',
    defaultBodyAr: 'تم إلغاء الفعالية: {event_title}',
    description: 'Critical push notification informing staff and organizers of cancellation',
    badgeColor: 'bg-rose-50 text-rose-700 dark:bg-rose-950/50 dark:text-rose-300 border-rose-200 dark:border-rose-800/60',
  },
  {
    id: 'rsvp_digest',
    labelEn: 'RSVP Digest',
    labelAr: 'ملخص الحضور',
    category: 'Guests & RSVPs',
    priority: 'normal',
    isDataOnly: false,
    defaultTitleEn: 'RSVP Activity Digest',
    defaultTitleAr: 'ملخص تأكيدات الحضور (RSVP)',
    defaultBodyEn: '{confirmed_count} confirmed, {declined_count} declined for {event_title}',
    defaultBodyAr: 'تأكيد {confirmed_count} واعتذار {declined_count} لفعالية {event_title}',
    description: 'Periodic digest summarizing guest responses for the organizer',
    badgeColor: 'bg-amber-50 text-amber-700 dark:bg-amber-950/50 dark:text-amber-300 border-amber-200 dark:border-amber-800/60',
  },
  {
    id: 'system_alert',
    labelEn: 'System Alert',
    labelAr: 'تنبيه النظام',
    category: 'System Platform',
    priority: 'critical',
    isDataOnly: false,
    defaultTitleEn: 'Platform System Alert',
    defaultTitleAr: 'تنبيه من إدارة المنصة',
    defaultBodyEn: '{message}',
    defaultBodyAr: '{message}',
    description: 'Urgent platform-wide administrative message or maintenance announcement',
    badgeColor: 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/50 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800/60',
  },
];

interface SessionDispatchLog {
  id: string;
  timestamp: string;
  recipientUsername: string;
  recipientRole: string;
  tenantName: string;
  type: string;
  devicesCount: number;
  success: boolean;
  statusText: string;
  latencyMs: number;
  inboxId?: number | null;
}

export default function AdminFCMNotificationsPage() {
  // Recipients Data
  const [recipients, setRecipients] = useState<FCMRecipient[]>([]);
  const [providerName, setProviderName] = useState<string>('FCMNotificationProvider');
  const [isLoadingRecipients, setIsLoadingRecipients] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [fetchError, setFetchError] = useState<string | null>(null);

  // Filters & Selection
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState<'all' | 'organizer' | 'staff'>('all');
  const [devicesOnlyFilter, setDevicesOnlyFilter] = useState(false);
  const [selectedRecipientId, setSelectedRecipientId] = useState<number | null>(null);

  // Form State
  const [selectedTemplate, setSelectedTemplate] = useState<TemplateOption>(TEMPLATES[0]);
  const [eventTitle, setEventTitle] = useState('Grand Opening Gala 2026');
  const [eventId, setEventId] = useState('1');
  const [customMessage, setCustomMessage] = useState('Important platform update regarding your upcoming event.');
  const [confirmedCount, setConfirmedCount] = useState(14);
  const [declinedCount, setDeclinedCount] = useState(2);
  const [locale, setLocale] = useState<'ar' | 'en'>('ar');

  // Execution & Feedback
  const [isSending, setIsSending] = useState(false);
  const [lastResult, setLastResult] = useState<FCMSendResponse | null>(null);
  const [activeDeliveryStatus, setActiveDeliveryStatus] = useState<FCMDeliveryRecord | null>(null);
  const [isPollingStatus, setIsPollingStatus] = useState(false);
  const [sendError, setSendError] = useState<string | null>(null);
  const [showJsonDump, setShowJsonDump] = useState(false);
  const [sessionLogs, setSessionLogs] = useState<SessionDispatchLog[]>([]);

  // Persistent Outbox Deliveries
  const [outboxDeliveries, setOutboxDeliveries] = useState<FCMDeliveryRecord[]>([]);
  const [isLoadingOutbox, setIsLoadingOutbox] = useState(false);
  const [outboxStatusFilter, setOutboxStatusFilter] = useState<string>('all');
  const [retryingDeliveryId, setRetryingDeliveryId] = useState<string | null>(null);

  // Fetch recipients list from public admin API
  const fetchRecipients = async () => {
    try {
      setFetchError(null);
      const res = await apiFetch<FCMRecipientsResponse>('/public/admin/communication/fcm/recipients/');
      setRecipients(res.results || []);
      if (res.provider_name) {
        setProviderName(res.provider_name);
      }
      // Auto-select first recipient with devices if none selected
      if (!selectedRecipientId && res.results && res.results.length > 0) {
        const withDevices = res.results.find((r) => r.devices_count > 0);
        setSelectedRecipientId(withDevices ? withDevices.id : res.results[0].id);
      }
    } catch (err: any) {
      setFetchError(err.message || 'Failed to fetch recipients across tenant schemas.');
    } finally {
      setIsLoadingRecipients(false);
      setIsRefreshing(false);
    }
  };

  const fetchOutboxDeliveries = async (filter?: string) => {
    setIsLoadingOutbox(true);
    try {
      const activeFilter = filter ?? outboxStatusFilter;
      const query = activeFilter !== 'all' ? `?status=${activeFilter}&limit=25` : '?limit=25';
      const res = await apiFetch<FCMDeliveriesListResponse>(`/public/admin/communication/fcm/deliveries/${query}`);
      setOutboxDeliveries(res.deliveries || []);
    } catch (err) {
      // Non-blocking background fetch
    } finally {
      setIsLoadingOutbox(false);
    }
  };

  const pollDeliveryStatus = async (deliveryId: string, schemaName?: string) => {
    setIsPollingStatus(true);
    let attempts = 0;
    const maxAttempts = 15;

    const interval = setInterval(async () => {
      attempts++;
      try {
        const query = schemaName ? `?schema_name=${encodeURIComponent(schemaName)}` : '';
        const statusRes = await apiFetch<FCMDeliveryRecord>(`/public/admin/communication/fcm/deliveries/${deliveryId}/${query}`);
        setActiveDeliveryStatus(statusRes);

        if (
          statusRes.status === 'sent' ||
          statusRes.status === 'failed' ||
          statusRes.status === 'expired' ||
          statusRes.status === 'retrying' ||
          attempts >= maxAttempts
        ) {
          clearInterval(interval);
          setIsPollingStatus(false);
          fetchOutboxDeliveries();
        }
      } catch (e) {
        clearInterval(interval);
        setIsPollingStatus(false);
      }
    }, 1000);
  };

  const handleRetryDelivery = async (deliveryId: string, schemaName?: string) => {
    setRetryingDeliveryId(deliveryId);
    try {
      const query = schemaName ? `?schema_name=${encodeURIComponent(schemaName)}` : '';
      await apiFetch(`/public/admin/communication/fcm/deliveries/${deliveryId}/retry/${query}`, {
        method: 'POST',
      });
      await fetchOutboxDeliveries();
    } catch (err: any) {
      alert(`Retry failed: ${err.message || 'Unknown error'}`);
    } finally {
      setRetryingDeliveryId(null);
    }
  };

  useEffect(() => {
    fetchRecipients();
    fetchOutboxDeliveries();
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchRecipients();
    fetchOutboxDeliveries();
  };

  // Filtered recipients
  const filteredRecipients = useMemo(() => {
    return recipients.filter((r) => {
      if (roleFilter !== 'all' && r.role !== roleFilter) return false;
      if (devicesOnlyFilter && r.devices_count === 0) return false;
      if (search) {
        const q = search.toLowerCase();
        const matchesUsername = r.username.toLowerCase().includes(q);
        const matchesEmail = r.email.toLowerCase().includes(q);
        const matchesTenant = r.tenant_name.toLowerCase().includes(q);
        const matchesPhone = r.phone.toLowerCase().includes(q);
        if (!matchesUsername && !matchesEmail && !matchesTenant && !matchesPhone) return false;
      }
      return true;
    });
  }, [recipients, roleFilter, devicesOnlyFilter, search]);

  // Selected recipient object
  const selectedRecipient = useMemo(() => {
    return recipients.find((r) => r.id === selectedRecipientId) || null;
  }, [recipients, selectedRecipientId]);

  // Dynamic preview text resolution
  const previewText = useMemo(() => {
    const isAr = locale === 'ar';
    let title = isAr ? selectedTemplate.defaultTitleAr : selectedTemplate.defaultTitleEn;
    let body = isAr ? selectedTemplate.defaultBodyAr : selectedTemplate.defaultBodyEn;

    if (selectedTemplate.id === 'system_alert') {
      body = customMessage;
    } else {
      body = body
        .replace('{event_title}', eventTitle || 'Event')
        .replace('{confirmed_count}', String(confirmedCount))
        .replace('{declined_count}', String(declinedCount));
    }

    return { title, body };
  }, [selectedTemplate, locale, eventTitle, customMessage, confirmedCount, declinedCount]);

  // Send Notification Handler
  const handleSendNotification = async () => {
    if (!selectedRecipient) return;

    setIsSending(true);
    setSendError(null);
    setLastResult(null);

    const startTime = performance.now();

    try {
      const payload: FCMSendRequest = {
        user_directory_id: selectedRecipient.id,
        type: selectedTemplate.id,
        event_title: eventTitle,
        event_id: eventId ? Number(eventId) : undefined,
        locale: locale,
        title: previewText.title,
        body: previewText.body,
        confirmed_count: confirmedCount,
        declined_count: declinedCount,
        reason: 'Test dispatch from Admin Console',
      };

      const res = await apiFetch<FCMSendResponse>('/public/admin/communication/fcm/send/', {
        method: 'POST',
        body: JSON.stringify(payload),
      });

      const elapsed = Math.round(performance.now() - startTime);
      setLastResult(res);

      if (res.delivery_id && res.target_user.schema_name) {
        pollDeliveryStatus(res.delivery_id, res.target_user.schema_name);
      }

      // Record in session logs
      const logItem: SessionDispatchLog = {
        id: Math.random().toString(36).substring(2, 9),
        timestamp: new Date().toLocaleTimeString(),
        recipientUsername: selectedRecipient.username,
        recipientRole: selectedRecipient.role,
        tenantName: selectedRecipient.tenant_name,
        type: selectedTemplate.id,
        devicesCount: selectedRecipient.devices_count,
        success: res.success,
        statusText: selectedRecipient.devices_count === 0
          ? 'In-app saved (0 devices)'
          : res.status
          ? `Outbox (${res.status})`
          : 'Enqueued',
        latencyMs: elapsed,
        inboxId: res.inbox_notification_id,
      };

      setSessionLogs((prev) => [logItem, ...prev.slice(0, 19)]);
      fetchOutboxDeliveries();
    } catch (err: any) {
      setSendError(err.message || 'Failed to dispatch FCM push notification.');
    } finally {
      setIsSending(false);
    }
  };

  const totalRegisteredDevices = useMemo(() => {
    return recipients.reduce((acc, curr) => acc + curr.devices_count, 0);
  }, [recipients]);

  const reachableUsersCount = useMemo(() => {
    return recipients.filter((r) => r.devices_count > 0).length;
  }, [recipients]);

  return (
    <div className="space-y-6 pb-12">
      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-2.5">
            <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
              Push Notifications (FCM) Testbench
            </h1>
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-violet-50 text-violet-700 dark:bg-violet-950/50 dark:text-violet-300 border border-violet-200/60 dark:border-violet-800/60">
              <Sparkles className="w-3 h-3 text-violet-500" />
              Live Testing
            </span>
          </div>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Dispatch test push notifications directly to organizers and gate staff across all tenant workspaces.
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Refresh Recipient Devices</span>
          </button>
        </div>
      </div>

      {fetchError && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertTriangle className="w-4 h-4 shrink-0" />
          <span>{fetchError}</span>
        </div>
      )}

      {/* Telemetry KPI Bar */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-gray-500 dark:text-charcoal-300 mb-2">
            <span className="text-xs font-medium">Active FCM Provider</span>
            <Radio className="w-4 h-4 text-emerald-500 animate-pulse" />
          </div>
          <div className="text-base font-bold text-gray-900 dark:text-charcoal-100 truncate">
            {providerName}
          </div>
          <p className="text-[11px] text-emerald-600 dark:text-emerald-400 font-medium mt-1 flex items-center gap-1">
            <CheckCircle2 className="w-3 h-3" />
            HTTP v1 Multicast Ready
          </p>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-gray-500 dark:text-charcoal-300 mb-2">
            <span className="text-xs font-medium">Reachable Users</span>
            <Users className="w-4 h-4 text-brand-500" />
          </div>
          <div className="text-2xl font-black text-gray-900 dark:text-charcoal-100">
            {reachableUsersCount}
            <span className="text-xs font-normal text-gray-400 dark:text-charcoal-400 ml-1">
              / {recipients.length} accounts
            </span>
          </div>
          <p className="text-[11px] text-gray-500 dark:text-charcoal-400 mt-1">
            Users with registered push tokens
          </p>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-gray-500 dark:text-charcoal-300 mb-2">
            <span className="text-xs font-medium">Total Registered Devices</span>
            <Smartphone className="w-4 h-4 text-blue-500" />
          </div>
          <div className="text-2xl font-black text-gray-900 dark:text-charcoal-100">
            {totalRegisteredDevices}
          </div>
          <p className="text-[11px] text-gray-500 dark:text-charcoal-400 mt-1">
            Active tokens across tenant schemas
          </p>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-gray-500 dark:text-charcoal-300 mb-2">
            <span className="text-xs font-medium">Session Dispatches</span>
            <Send className="w-4 h-4 text-amber-500" />
          </div>
          <div className="text-2xl font-black text-gray-900 dark:text-charcoal-100">
            {sessionLogs.length}
          </div>
          <p className="text-[11px] text-gray-500 dark:text-charcoal-400 mt-1">
            Sent during current console session
          </p>
        </div>
      </div>

      {/* Main Two-Column Working Area */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* Left Column: Form Controls (7 cols) */}
        <div className="lg:col-span-7 space-y-6">
          {/* Section 1: User & Recipient Selector */}
          <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <span className="flex items-center justify-center w-6 h-6 rounded-full bg-brand-50 text-brand-600 dark:bg-brand-950/60 dark:text-brand-300 text-xs font-bold">
                  1
                </span>
                <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  Select Target Recipient
                </h2>
              </div>
              <span className="text-xs text-gray-500 dark:text-charcoal-400">
                {filteredRecipients.length} available
              </span>
            </div>

            {/* Search and Filters */}
            <div className="flex flex-col sm:flex-row gap-2">
              <div className="relative flex-1">
                <Search className="w-4 h-4 text-gray-400 absolute left-3 top-1/2 -translate-y-1/2" />
                <input
                  type="text"
                  placeholder="Search user, workspace, email or phone..."
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  className="w-full pl-9 pr-4 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-500"
                />
              </div>

              {/* Role filter chips */}
              <div className="flex items-center gap-1.5 self-start sm:self-auto">
                <button
                  type="button"
                  onClick={() => setRoleFilter('all')}
                  className={`px-2.5 py-1.5 rounded-lg text-xs font-semibold transition-colors ${
                    roleFilter === 'all'
                      ? 'bg-brand-600 text-white'
                      : 'bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-300 hover:bg-gray-200'
                  }`}
                >
                  All
                </button>
                <button
                  type="button"
                  onClick={() => setRoleFilter('organizer')}
                  className={`px-2.5 py-1.5 rounded-lg text-xs font-semibold transition-colors ${
                    roleFilter === 'organizer'
                      ? 'bg-brand-600 text-white'
                      : 'bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-300 hover:bg-gray-200'
                  }`}
                >
                  Organizers
                </button>
                <button
                  type="button"
                  onClick={() => setRoleFilter('staff')}
                  className={`px-2.5 py-1.5 rounded-lg text-xs font-semibold transition-colors ${
                    roleFilter === 'staff'
                      ? 'bg-brand-600 text-white'
                      : 'bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-300 hover:bg-gray-200'
                  }`}
                >
                  Staff
                </button>
                <button
                  type="button"
                  onClick={() => setDevicesOnlyFilter(!devicesOnlyFilter)}
                  className={`px-2.5 py-1.5 rounded-lg text-xs font-semibold flex items-center gap-1 transition-colors ${
                    devicesOnlyFilter
                      ? 'bg-emerald-600 text-white'
                      : 'bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-300 hover:bg-gray-200'
                  }`}
                >
                  <Smartphone className="w-3 h-3" />
                  <span>Devices Only</span>
                </button>
              </div>
            </div>

            {/* Recipient Cards Grid / List */}
            <div className="max-h-60 overflow-y-auto pr-1 space-y-2 border border-gray-100 dark:border-charcoal-800 rounded-xl p-2 bg-gray-50/50 dark:bg-charcoal-900/50">
              {isLoadingRecipients ? (
                <div className="py-8 text-center text-xs text-gray-400 dark:text-charcoal-400">
                  <RefreshCw className="w-5 h-5 mx-auto animate-spin mb-2 text-brand-500" />
                  Loading recipients and inspecting device registries...
                </div>
              ) : filteredRecipients.length === 0 ? (
                <div className="py-8 text-center text-xs text-gray-400 dark:text-charcoal-400">
                  No recipients found matching your filter criteria.
                </div>
              ) : (
                filteredRecipients.map((user) => {
                  const isSelected = selectedRecipientId === user.id;
                  const hasDevice = user.devices_count > 0;
                  return (
                    <div
                      key={user.id}
                      onClick={() => setSelectedRecipientId(user.id)}
                      className={`p-3 rounded-xl cursor-pointer transition-all border text-left flex items-center justify-between gap-3 ${
                        isSelected
                          ? 'bg-white dark:bg-charcoal-800 border-brand-500 dark:border-brand-500 shadow-sm ring-1 ring-brand-500/30'
                          : 'bg-white dark:bg-charcoal-850 border-gray-200 dark:border-charcoal-700 hover:border-gray-300 dark:hover:border-charcoal-600'
                      }`}
                    >
                      <div className="flex items-center gap-3 min-w-0">
                        {/* Avatar */}
                        <div
                          className={`w-9 h-9 rounded-xl flex items-center justify-center font-bold text-xs uppercase shrink-0 ${
                            user.role === 'organizer' || user.role === 'owner'
                              ? 'bg-violet-100 text-violet-700 dark:bg-violet-950/60 dark:text-violet-300'
                              : 'bg-blue-100 text-blue-700 dark:bg-blue-950/60 dark:text-blue-300'
                          }`}
                        >
                          {user.username.slice(0, 2)}
                        </div>

                        {/* Details */}
                        <div className="min-w-0">
                          <div className="flex items-center gap-2">
                            <span className="text-xs font-bold text-gray-900 dark:text-charcoal-100 truncate">
                              {user.username}
                            </span>
                            <span
                              className={`text-[10px] font-bold uppercase px-1.5 py-0.5 rounded ${
                                user.role === 'organizer' || user.role === 'owner'
                                  ? 'bg-violet-100 text-violet-700 dark:bg-violet-950/50 dark:text-violet-300'
                                  : 'bg-blue-100 text-blue-700 dark:bg-blue-950/50 dark:text-blue-300'
                              }`}
                            >
                              {user.role}
                            </span>
                          </div>
                          <div className="text-[11px] text-gray-500 dark:text-charcoal-400 truncate">
                            {user.tenant_name}
                            {user.email && user.email !== '—' && ` • ${user.email}`}
                          </div>
                        </div>
                      </div>

                      {/* Device Status Badge */}
                      <div className="shrink-0 flex items-center gap-2">
                        {hasDevice ? (
                          <div className="flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-emerald-50 dark:bg-emerald-950/50 border border-emerald-200 dark:border-emerald-800 text-emerald-700 dark:text-emerald-300 text-[11px] font-semibold">
                            <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-ping" />
                            <span>
                              {user.devices_count} {user.devices[0]?.platform || 'device'}
                            </span>
                          </div>
                        ) : (
                          <div className="flex items-center gap-1 px-2.5 py-1 rounded-full bg-gray-100 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-gray-500 dark:text-charcoal-400 text-[11px]">
                            <span>In-App Only</span>
                          </div>
                        )}

                        <div
                          className={`w-4 h-4 rounded-full border flex items-center justify-center shrink-0 ${
                            isSelected
                              ? 'border-brand-500 bg-brand-500 text-white'
                              : 'border-gray-300 dark:border-charcoal-600'
                          }`}
                        >
                          {isSelected && <Check className="w-3 h-3" />}
                        </div>
                      </div>
                    </div>
                  );
                })
              )}
            </div>

            {selectedRecipient && (
              <div className="p-3 bg-brand-50/50 dark:bg-brand-950/20 border border-brand-100 dark:border-brand-900/40 rounded-xl text-xs flex items-start gap-2.5">
                <Info className="w-4 h-4 text-brand-600 dark:text-brand-400 shrink-0 mt-0.5" />
                <div className="space-y-1 text-gray-700 dark:text-charcoal-200">
                  <div>
                    Selected:{' '}
                    <strong className="text-gray-900 dark:text-charcoal-100">
                      {selectedRecipient.username}
                    </strong>{' '}
                    in schema{' '}
                    <code className="px-1.5 py-0.5 rounded bg-white dark:bg-charcoal-800 font-mono text-[11px]">
                      {selectedRecipient.schema_name}
                    </code>
                  </div>
                  {selectedRecipient.devices_count > 0 ? (
                    <div className="text-[11px] text-emerald-600 dark:text-emerald-400 font-medium">
                      ✓ FCM Token Registered (Token preview:{' '}
                      <span className="font-mono">
                        {selectedRecipient.devices[0]?.token_preview}
                      </span>
                      )
                    </div>
                  ) : (
                    <div className="text-[11px] text-amber-600 dark:text-amber-400 font-medium">
                      ⚠️ No device token registered yet. The in-app inbox row will be stored and
                      synced automatically when the user signs in to the mobile app.
                    </div>
                  )}
                </div>
              </div>
            )}
          </div>

          {/* Section 2: Scenario / Notification Type Template */}
          <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <span className="flex items-center justify-center w-6 h-6 rounded-full bg-brand-50 text-brand-600 dark:bg-brand-950/60 dark:text-brand-300 text-xs font-bold">
                  2
                </span>
                <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  Select Notification Scenario
                </h2>
              </div>
              <div className="flex items-center gap-1.5 bg-gray-100 dark:bg-charcoal-800 p-1 rounded-xl">
                <button
                  type="button"
                  onClick={() => setLocale('ar')}
                  className={`px-2.5 py-1 rounded-lg text-xs font-bold transition-colors ${
                    locale === 'ar'
                      ? 'bg-white dark:bg-charcoal-700 text-brand-600 dark:text-brand-300 shadow-sm'
                      : 'text-gray-600 dark:text-charcoal-400'
                  }`}
                >
                  العربية (AR)
                </button>
                <button
                  type="button"
                  onClick={() => setLocale('en')}
                  className={`px-2.5 py-1 rounded-lg text-xs font-bold transition-colors ${
                    locale === 'en'
                      ? 'bg-white dark:bg-charcoal-700 text-brand-600 dark:text-brand-300 shadow-sm'
                      : 'text-gray-600 dark:text-charcoal-400'
                  }`}
                >
                  English (EN)
                </button>
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
              {TEMPLATES.map((tmpl) => {
                const isSelected = selectedTemplate.id === tmpl.id;
                return (
                  <div
                    key={tmpl.id}
                    onClick={() => setSelectedTemplate(tmpl)}
                    className={`p-3.5 rounded-xl cursor-pointer border text-left transition-all ${
                      isSelected
                        ? 'bg-white dark:bg-charcoal-800 border-brand-500 dark:border-brand-500 shadow-sm ring-1 ring-brand-500/30'
                        : 'bg-white dark:bg-charcoal-850 border-gray-200 dark:border-charcoal-700 hover:border-gray-300 dark:hover:border-charcoal-600'
                    }`}
                  >
                    <div className="flex items-center justify-between mb-1.5">
                      <span className="text-xs font-bold text-gray-900 dark:text-charcoal-100">
                        {locale === 'ar' ? tmpl.labelAr : tmpl.labelEn}
                      </span>
                      <span className={`text-[10px] font-bold px-2 py-0.5 rounded-full border ${tmpl.badgeColor}`}>
                        {tmpl.isDataOnly ? 'Data-only' : tmpl.priority}
                      </span>
                    </div>
                    <p className="text-[11px] text-gray-500 dark:text-charcoal-400 line-clamp-2">
                      {tmpl.description}
                    </p>
                  </div>
                );
              })}
            </div>

            {/* Customization Fields */}
            <div className="pt-2 border-t border-gray-100 dark:border-charcoal-800 space-y-3">
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div className="sm:col-span-2">
                  <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                    Event Title
                  </label>
                  <input
                    type="text"
                    value={eventTitle}
                    onChange={(e) => setEventTitle(e.target.value)}
                    className="w-full px-3 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500"
                    placeholder="e.g. Grand Opening Gala"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                    Event ID
                  </label>
                  <input
                    type="number"
                    value={eventId}
                    onChange={(e) => setEventId(e.target.value)}
                    className="w-full px-3 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500"
                    placeholder="1"
                  />
                </div>
              </div>

              {selectedTemplate.id === 'system_alert' && (
                <div>
                  <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                    System Message Body
                  </label>
                  <textarea
                    rows={2}
                    value={customMessage}
                    onChange={(e) => setCustomMessage(e.target.value)}
                    className="w-full px-3 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500 resize-none"
                    placeholder="Enter broadcast announcement message..."
                  />
                </div>
              )}

              {selectedTemplate.id === 'rsvp_digest' && (
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                      Confirmed Count
                    </label>
                    <input
                      type="number"
                      value={confirmedCount}
                      onChange={(e) => setConfirmedCount(Number(e.target.value))}
                      className="w-full px-3 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500"
                    />
                  </div>
                  <div>
                    <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                      Declined Count
                    </label>
                    <input
                      type="number"
                      value={declinedCount}
                      onChange={(e) => setDeclinedCount(Number(e.target.value))}
                      className="w-full px-3 py-2 bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 rounded-xl text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500"
                    />
                  </div>
                </div>
              )}
            </div>

            {/* Submit Action */}
            <div className="pt-2">
              <button
                type="button"
                onClick={handleSendNotification}
                disabled={!selectedRecipient || isSending}
                className="w-full py-3 px-4 rounded-xl bg-gradient-to-r from-brand-600 to-brand-500 hover:from-brand-700 hover:to-brand-600 text-white font-bold text-sm flex items-center justify-center gap-2 shadow-md shadow-brand-500/20 disabled:opacity-50 disabled:cursor-not-allowed transition-all"
              >
                {isSending ? (
                  <>
                    <RefreshCw className="w-4 h-4 animate-spin" />
                    <span>Transmitting Multicast Push via FCM...</span>
                  </>
                ) : (
                  <>
                    <Send className="w-4 h-4" />
                    <span>Send Test Notification (FCM)</span>
                  </>
                )}
              </button>
            </div>
          </div>
        </div>

        {/* Right Column: Live Mobile Mockup & Feedback (5 cols) */}
        <div className="lg:col-span-5 space-y-6">
          {/* Smartphone Push Mockup */}
          <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
            <div className="flex items-center justify-between">
              <h2 className="text-sm font-bold text-gray-900 dark:text-charcoal-100 flex items-center gap-2">
                <Smartphone className="w-4 h-4 text-brand-500" />
                <span>Live Smartphone Preview</span>
              </h2>
              <span className="text-[11px] font-medium text-gray-500 dark:text-charcoal-400 uppercase">
                {locale === 'ar' ? 'Arabic (RTL)' : 'English (LTR)'}
              </span>
            </div>

            {/* Phone Container */}
            <div className="mx-auto max-w-[320px] bg-slate-900 rounded-[36px] p-3 shadow-2xl border-4 border-slate-700/60 text-white select-none">
              {/* Phone Speaker Notch */}
              <div className="w-24 h-4 bg-slate-800 rounded-full mx-auto mb-3 flex items-center justify-center">
                <div className="w-3 h-3 rounded-full bg-slate-950/80 mr-2" />
                <div className="w-8 h-1 bg-slate-700 rounded-full" />
              </div>

              {/* Status Bar */}
              <div className="flex items-center justify-between px-3 text-[10px] text-slate-400 font-mono mb-6">
                <span>09:41</span>
                <div className="flex items-center gap-1.5">
                  <span className="w-2.5 h-2 bg-slate-400 rounded-sm" />
                  <span className="w-2.5 h-2 bg-slate-400 rounded-sm" />
                  <span className="w-3.5 h-2 bg-slate-400 rounded-sm" />
                </div>
              </div>

              {/* Lockscreen / Heads-up Notification Card */}
              <div
                dir={locale === 'ar' ? 'rtl' : 'ltr'}
                className="bg-slate-800/90 backdrop-blur-md rounded-2xl p-3.5 shadow-lg border border-slate-700/80 transition-all space-y-1.5"
              >
                {/* Header */}
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-1.5">
                    <div className="w-5 h-5 rounded-lg bg-brand-600 flex items-center justify-center text-white text-[10px] font-black">
                      G
                    </div>
                    <span className="text-[11px] font-bold tracking-wider text-slate-300">
                      GUESTFLOW
                    </span>
                  </div>
                  <span className="text-[10px] text-slate-400">
                    {locale === 'ar' ? 'الآن' : 'now'}
                  </span>
                </div>

                {/* Content */}
                <div className="pt-0.5">
                  <div className="text-xs font-bold text-white tracking-tight">
                    {previewText.title}
                  </div>
                  <div className="text-[11px] text-slate-300 leading-snug mt-0.5">
                    {previewText.body}
                  </div>
                </div>

                {/* Metadata Pill */}
                <div className="pt-1.5 flex items-center justify-between border-t border-slate-700/50 text-[9px] text-slate-400">
                  <span>Channel: High Importance</span>
                  <span>{selectedTemplate.priority.toUpperCase()}</span>
                </div>
              </div>

              {/* Home Indicator */}
              <div className="w-28 h-1 bg-slate-600 rounded-full mx-auto mt-16 mb-2" />
            </div>

            <p className="text-[11px] text-center text-gray-400 dark:text-charcoal-400">
              {selectedTemplate.isDataOnly
                ? '⚡ This is a silent data-only push. On real devices, it updates SQLite in the background without raising an audible banner.'
                : '🔔 On physical devices, this triggers sound, vibration, and an Android Heads-up notification.'}
            </p>
          </div>

          {/* Execution Result Feedback Card */}
          {sendError && (
            <div className="bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 rounded-2xl p-5 shadow-sm space-y-2">
              <div className="flex items-center gap-2 text-rose-700 dark:text-rose-400 text-xs font-bold">
                <XCircle className="w-4 h-4 shrink-0" />
                <span>Dispatch Failed</span>
              </div>
              <p className="text-xs text-rose-600 dark:text-rose-300">{sendError}</p>
            </div>
          )}

          {lastResult && (
            <div className="bg-white dark:bg-charcoal-850 border border-emerald-200 dark:border-emerald-800/60 rounded-2xl p-5 shadow-sm space-y-3">
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-2 text-emerald-700 dark:text-emerald-400 text-xs font-bold">
                  {isPollingStatus ? (
                    <RefreshCw className="w-4 h-4 text-brand-500 animate-spin" />
                  ) : activeDeliveryStatus?.status === 'sent' ? (
                    <CheckCircle2 className="w-4 h-4 text-emerald-500" />
                  ) : activeDeliveryStatus?.status === 'retrying' ? (
                    <AlertTriangle className="w-4 h-4 text-amber-500" />
                  ) : activeDeliveryStatus?.status === 'failed' ? (
                    <XCircle className="w-4 h-4 text-rose-500" />
                  ) : (
                    <Clock className="w-4 h-4 text-blue-500" />
                  )}
                  <span>
                    {isPollingStatus
                      ? 'Asynchronous Outbox Dispatch In Flight...'
                      : activeDeliveryStatus?.status === 'sent'
                      ? 'Push Delivered to Device via FCM HTTP v1'
                      : activeDeliveryStatus?.status === 'retrying'
                      ? 'Transient Error — Retrying with Backoff'
                      : activeDeliveryStatus?.status === 'failed'
                      ? 'Delivery Failed Permanently'
                      : 'Outbox Record Enqueued (RabbitMQ + Celery)'}
                  </span>
                </div>
                <button
                  type="button"
                  onClick={() => setShowJsonDump(!showJsonDump)}
                  className="flex items-center gap-1 text-[11px] font-semibold text-brand-600 dark:text-brand-400 hover:underline"
                >
                  <Code2 className="w-3.5 h-3.5" />
                  <span>{showJsonDump ? 'Hide JSON' : 'Inspect JSON'}</span>
                </button>
              </div>

              {/* Status Badge Strip */}
              {activeDeliveryStatus && (
                <div className="flex items-center gap-2 p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700 text-xs">
                  <span className="font-semibold text-gray-500 dark:text-charcoal-400">Outbox Status:</span>
                  <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold uppercase ${
                    activeDeliveryStatus.status === 'sent'
                      ? 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/50 dark:text-emerald-300 border border-emerald-200'
                      : activeDeliveryStatus.status === 'retrying'
                      ? 'bg-amber-50 text-amber-700 dark:bg-amber-950/50 dark:text-amber-300 border border-amber-200'
                      : activeDeliveryStatus.status === 'failed'
                      ? 'bg-rose-50 text-rose-700 dark:bg-rose-950/50 dark:text-rose-300 border border-rose-200'
                      : 'bg-blue-50 text-blue-700 dark:bg-blue-950/50 dark:text-blue-300 border border-blue-200'
                  }`}>
                    {activeDeliveryStatus.status}
                  </span>
                  <span className="text-gray-400">|</span>
                  <span className="text-gray-600 dark:text-charcoal-300 text-[11px]">
                    Attempts: <b>{activeDeliveryStatus.attempts}</b>
                  </span>
                  {activeDeliveryStatus.provider_message_id && (
                    <>
                      <span className="text-gray-400">|</span>
                      <span className="font-mono text-[10px] text-gray-500 dark:text-charcoal-400 truncate max-w-[180px]">
                        ID: {activeDeliveryStatus.provider_message_id}
                      </span>
                    </>
                  )}
                </div>
              )}

              <div className="grid grid-cols-2 gap-2 text-xs">
                <div className="p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <div className="text-[10px] text-gray-500 dark:text-charcoal-400">Target User</div>
                  <div className="font-bold text-gray-900 dark:text-charcoal-100 truncate">
                    {lastResult.target_user.username}
                  </div>
                </div>

                <div className="p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <div className="text-[10px] text-gray-500 dark:text-charcoal-400">In-App Row</div>
                  <div className="font-bold text-gray-900 dark:text-charcoal-100">
                    ID #{lastResult.inbox_notification_id || '—'}
                  </div>
                </div>

                <div className="p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <div className="text-[10px] text-gray-500 dark:text-charcoal-400">Tokens Targeted</div>
                  <div className="font-bold text-gray-900 dark:text-charcoal-100">
                    {lastResult.registered_devices_count}
                  </div>
                </div>

                <div className="p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <div className="text-[10px] text-gray-500 dark:text-charcoal-400">Delivery ID</div>
                  <div className="font-mono text-[10px] text-gray-900 dark:text-charcoal-100 truncate">
                    {lastResult.delivery_id ? `${lastResult.delivery_id.slice(0, 13)}...` : '0 devices (In-app only)'}
                  </div>
                </div>
              </div>

              {activeDeliveryStatus?.last_error_message && activeDeliveryStatus.last_error_message !== '—' && (
                <div className="p-2.5 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-800 text-[11px] text-rose-700 dark:text-rose-300">
                  <b>Error ({activeDeliveryStatus.last_error_code}):</b> {activeDeliveryStatus.last_error_message}
                </div>
              )}

              {lastResult.registered_devices_count === 0 && (
                <div className="p-2.5 rounded-xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 text-[11px] text-amber-700 dark:text-amber-300">
                  {lastResult.message}
                </div>
              )}

              {showJsonDump && (
                <div className="pt-2">
                  <div className="text-[10px] font-mono text-gray-400 mb-1">RAW API ENVELOPE</div>
                  <pre className="p-3 rounded-xl bg-slate-900 text-slate-100 text-[10px] font-mono overflow-x-auto max-h-48">
                    {JSON.stringify({ lastResult, activeDeliveryStatus }, null, 2)}
                  </pre>
                </div>
              )}
            </div>
          )}
        </div>
      </div>

      {/* Session Dispatch History Table */}
      {sessionLogs.length > 0 && (
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100 flex items-center gap-2">
              <Clock className="w-4 h-4 text-gray-500" />
              <span>Recent Dispatches (This Session)</span>
            </h2>
            <span className="text-xs text-gray-500 dark:text-charcoal-400">
              {sessionLogs.length} logged
            </span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-gray-50 dark:bg-charcoal-800 text-gray-500 dark:text-charcoal-300 font-semibold border-b border-gray-200 dark:border-charcoal-700">
                <tr>
                  <th className="py-2.5 px-3">Time</th>
                  <th className="py-2.5 px-3">Recipient</th>
                  <th className="py-2.5 px-3">Workspace</th>
                  <th className="py-2.5 px-3">Scenario</th>
                  <th className="py-2.5 px-3">Targeted</th>
                  <th className="py-2.5 px-3">Status</th>
                  <th className="py-2.5 px-3 text-right">Latency</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100 dark:divide-charcoal-800 text-gray-700 dark:text-charcoal-200">
                {sessionLogs.map((log) => (
                  <tr key={log.id} className="hover:bg-gray-50/50 dark:hover:bg-charcoal-800/50">
                    <td className="py-2.5 px-3 font-mono text-[11px] text-gray-500">
                      {log.timestamp}
                    </td>
                    <td className="py-2.5 px-3 font-bold text-gray-900 dark:text-charcoal-100">
                      {log.recipientUsername}
                      <span className="ml-1.5 text-[10px] uppercase font-normal text-gray-400">
                        ({log.recipientRole})
                      </span>
                    </td>
                    <td className="py-2.5 px-3 truncate max-w-[140px] text-gray-500 dark:text-charcoal-400">
                      {log.tenantName}
                    </td>
                    <td className="py-2.5 px-3 font-mono text-[11px]">
                      {log.type}
                    </td>
                    <td className="py-2.5 px-3">
                      {log.devicesCount > 0 ? (
                        <span className="text-emerald-600 dark:text-emerald-400 font-medium">
                          {log.devicesCount} device(s)
                        </span>
                      ) : (
                        <span className="text-gray-400">0 devices</span>
                      )}
                    </td>
                    <td className="py-2.5 px-3">
                      <span className="inline-flex items-center gap-1 text-[11px] text-emerald-600 dark:text-emerald-400 font-semibold">
                        <CheckCircle2 className="w-3 h-3" />
                        {log.statusText}
                      </span>
                    </td>
                    <td className="py-2.5 px-3 text-right font-mono text-[11px] text-gray-500">
                      {log.latencyMs}ms
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
      {/* Transactional Outbox Deliveries Monitor */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div>
            <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100 flex items-center gap-2">
              <Radio className="w-4 h-4 text-brand-500 animate-pulse" />
              <span>Transactional Outbox Deliveries (Persistent RabbitMQ/Celery Log)</span>
            </h2>
            <p className="text-xs text-gray-500 dark:text-charcoal-400 mt-0.5">
              Live status of asynchronous push deliveries across all tenant workspaces with exponential backoff and automatic retry.
            </p>
          </div>

          <div className="flex items-center gap-2">
            {/* Status Filter Tabs */}
            <div className="flex items-center bg-gray-100 dark:bg-charcoal-800 p-0.5 rounded-xl text-xs">
              {(['all', 'queued', 'retrying', 'sent', 'failed'] as const).map((st) => (
                <button
                  key={st}
                  type="button"
                  onClick={() => {
                    setOutboxStatusFilter(st);
                    fetchOutboxDeliveries(st);
                  }}
                  className={`px-2.5 py-1 rounded-lg font-medium capitalize transition-colors ${
                    outboxStatusFilter === st
                      ? 'bg-white dark:bg-charcoal-700 text-gray-900 dark:text-charcoal-100 shadow-sm'
                      : 'text-gray-500 dark:text-charcoal-400 hover:text-gray-900 dark:hover:text-charcoal-200'
                  }`}
                >
                  {st}
                </button>
              ))}
            </div>

            <button
              type="button"
              onClick={() => fetchOutboxDeliveries()}
              disabled={isLoadingOutbox}
              className="p-1.5 rounded-lg border border-gray-200 dark:border-charcoal-700 hover:bg-gray-50 dark:hover:bg-charcoal-800 text-gray-600 dark:text-charcoal-300 disabled:opacity-50"
              title="Refresh Outbox"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${isLoadingOutbox ? 'animate-spin' : ''}`} />
            </button>
          </div>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-gray-50 dark:bg-charcoal-800 text-gray-500 dark:text-charcoal-300 font-semibold border-b border-gray-200 dark:border-charcoal-700">
              <tr>
                <th className="py-2.5 px-3">Time</th>
                <th className="py-2.5 px-3">Recipient</th>
                <th className="py-2.5 px-3">Workspace</th>
                <th className="py-2.5 px-3">Type</th>
                <th className="py-2.5 px-3">Device Token</th>
                <th className="py-2.5 px-3">Status</th>
                <th className="py-2.5 px-3">Attempts</th>
                <th className="py-2.5 px-3">Last Error</th>
                <th className="py-2.5 px-3 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-800 text-gray-700 dark:text-charcoal-200">
              {outboxDeliveries.length === 0 ? (
                <tr>
                  <td colSpan={9} className="py-8 text-center text-gray-400 dark:text-charcoal-500 text-xs">
                    {isLoadingOutbox ? 'Loading persistent outbox deliveries...' : 'No notification deliveries found for this filter.'}
                  </td>
                </tr>
              ) : (
                outboxDeliveries.map((deliv) => (
                  <tr key={deliv.id} className="hover:bg-gray-50/50 dark:hover:bg-charcoal-800/50">
                    <td className="py-2.5 px-3 font-mono text-[11px] text-gray-500">
                      {new Date(deliv.created_at).toLocaleTimeString()}
                    </td>
                    <td className="py-2.5 px-3 font-bold text-gray-900 dark:text-charcoal-100">
                      {deliv.recipient_username || '—'}
                    </td>
                    <td className="py-2.5 px-3 truncate max-w-[120px] text-gray-500 dark:text-charcoal-400">
                      {deliv.tenant_name || deliv.schema_name}
                    </td>
                    <td className="py-2.5 px-3 font-mono text-[11px]">
                      {deliv.notification_type}
                    </td>
                    <td className="py-2.5 px-3 font-mono text-[10px] text-gray-500">
                      {deliv.device_token_preview}
                    </td>
                    <td className="py-2.5 px-3">
                      <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold uppercase ${
                        deliv.status === 'sent'
                          ? 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/50 dark:text-emerald-300 border border-emerald-200'
                          : deliv.status === 'retrying'
                          ? 'bg-amber-50 text-amber-700 dark:bg-amber-950/50 dark:text-amber-300 border border-amber-200'
                          : deliv.status === 'failed'
                          ? 'bg-rose-50 text-rose-700 dark:bg-rose-950/50 dark:text-rose-300 border border-rose-200'
                          : 'bg-blue-50 text-blue-700 dark:bg-blue-950/50 dark:text-blue-300 border border-blue-200'
                      }`}>
                        {deliv.status}
                      </span>
                    </td>
                    <td className="py-2.5 px-3 font-semibold text-gray-900 dark:text-charcoal-100">
                      {deliv.attempts}
                    </td>
                    <td className="py-2.5 px-3 max-w-[180px] truncate text-[11px] text-gray-500 dark:text-charcoal-400" title={deliv.last_error_message}>
                      {deliv.last_error_code !== '—' ? (
                        <span className="text-rose-600 dark:text-rose-400 font-mono text-[10px]">
                          {deliv.last_error_code}
                        </span>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td className="py-2.5 px-3 text-right">
                      {(deliv.status === 'failed' || deliv.status === 'retrying') && (
                        <button
                          type="button"
                          onClick={() => handleRetryDelivery(deliv.id, deliv.schema_name)}
                          disabled={retryingDeliveryId === deliv.id}
                          className="px-2.5 py-1 rounded-lg bg-gray-100 hover:bg-gray-200 dark:bg-charcoal-700 dark:hover:bg-charcoal-600 text-[11px] font-semibold text-gray-800 dark:text-charcoal-200 transition-colors disabled:opacity-50"
                        >
                          {retryingDeliveryId === deliv.id ? 'Retrying...' : 'Retry Now'}
                        </button>
                      )}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
