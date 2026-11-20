'use client';

import React, { useEffect, useState, useMemo } from 'react';
import { 
  Calendar, 
  Search, 
  Filter, 
  RefreshCw, 
  Eye, 
  MapPin, 
  Users, 
  CheckCircle2, 
  AlertCircle,
  Building2,
  X
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { EventOverviewItem } from '@/lib/types';
import { formatDate } from '@/lib/utils';

export default function AdminEventsOverviewPage() {
  const [events, setEvents] = useState<EventOverviewItem[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'upcoming' | 'live' | 'finished' | 'cancelled'>('all');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selectedEvent, setSelectedEvent] = useState<EventOverviewItem | null>(null);

  const fetchEvents = async () => {
    try {
      setError(null);
      let endpoint = '/public/admin/events/';
      const params = new URLSearchParams();
      if (search) params.append('search', search);
      if (statusFilter !== 'all') params.append('status', statusFilter);
      const queryString = params.toString();
      if (queryString) endpoint += `?${queryString}`;

      const res = await apiFetch<{ results: EventOverviewItem[] } | EventOverviewItem[]>(endpoint);
      const list = Array.isArray(res) ? res : (res.results || []);
      setEvents(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch platform events.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      fetchEvents();
    }, 300);
    return () => clearTimeout(timer);
  }, [search, statusFilter]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchEvents();
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Events Overview
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Global view of all client events across all tenant schemas and venues
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Search & Filters */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex flex-col sm:flex-row items-center justify-between gap-4">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search event title or organizer..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>

        <div className="flex items-center gap-2 w-full sm:w-auto">
          <Filter className="w-4 h-4 text-gray-400 shrink-0" />
          <div className="flex items-center gap-1 bg-gray-100 dark:bg-charcoal-800 p-1 rounded-xl text-xs font-medium">
            {(['all', 'upcoming', 'live', 'finished', 'cancelled'] as const).map((filter) => (
              <button
                key={filter}
                onClick={() => setStatusFilter(filter)}
                className={`px-3 py-1 rounded-lg capitalize transition-colors ${
                  statusFilter === filter
                    ? 'bg-white dark:bg-charcoal-700 text-brand-600 dark:text-brand-300 font-semibold shadow-xs'
                    : 'text-gray-500 dark:text-charcoal-300 hover:text-gray-900 dark:hover:text-charcoal-100'
                }`}
              >
                {filter}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Events Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Event Title</th>
                <th className="py-3 px-6">Organizer & Schema</th>
                <th className="py-3 px-6">Venue</th>
                <th className="py-3 px-6">Event Date</th>
                <th className="py-3 px-6">Status</th>
                <th className="py-3 px-6">Guests / RSVPs</th>
                <th className="py-3 px-6">Check-ins</th>
                <th className="py-3 px-6 text-right">Inspect</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={8} className="py-12 text-center text-gray-400">
                    Loading cross-tenant events...
                  </td>
                </tr>
              ) : events.length === 0 ? (
                <tr>
                  <td colSpan={8} className="py-12 text-center text-gray-400">
                    No events found matching your filter criteria.
                  </td>
                </tr>
              ) : (
                events.map((ev) => (
                  <tr key={ev.id} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    {/* Event Title */}
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-bold text-gray-900 dark:text-charcoal-100 text-sm">
                          {ev.title}
                        </span>
                        <span className="text-[10px] text-gray-400 font-mono">
                          ID: #{ev.event_id}
                        </span>
                      </div>
                    </td>

                    {/* Organizer */}
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-semibold text-gray-900 dark:text-charcoal-100">
                          {ev.organizer_name}
                        </span>
                        <code className="text-[10px] font-mono text-brand-600 dark:text-brand-400">
                          {ev.schema_name}
                        </code>
                      </div>
                    </td>

                    {/* Venue */}
                    <td className="py-4 px-6">
                      <div className="flex items-center gap-1.5 text-gray-700 dark:text-charcoal-200">
                        <Building2 className="w-3.5 h-3.5 text-gray-400 shrink-0" />
                        <span>{ev.venue_name || 'No Venue'}</span>
                      </div>
                    </td>

                    {/* Date */}
                    <td className="py-4 px-6 text-gray-500 dark:text-charcoal-300">
                      {ev.date ? formatDate(ev.date) : 'TBD'}
                    </td>

                    {/* Status */}
                    <td className="py-4 px-6">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${
                          ev.status === 'live'
                            ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border border-rose-200 animate-pulse'
                            : ev.status === 'upcoming'
                            ? 'bg-blue-50 dark:bg-blue-950/40 text-blue-600 dark:text-blue-400 border border-blue-200/50'
                            : ev.status === 'finished'
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50'
                            : 'bg-gray-100 dark:bg-charcoal-800 text-gray-500'
                        }`}
                      >
                        {ev.status}
                      </span>
                    </td>

                    {/* Guests & RSVPs */}
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-mono font-bold text-gray-900 dark:text-charcoal-100">
                          {ev.confirmed_guests} / {ev.total_guests}
                        </span>
                        <span className="text-[10px] text-gray-400">
                          Confirmed RSVPs
                        </span>
                      </div>
                    </td>

                    {/* Checkins */}
                    <td className="py-4 px-6 font-mono font-semibold text-emerald-600 dark:text-emerald-400">
                      {ev.checkins_count} checked in
                    </td>

                    {/* Actions */}
                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => setSelectedEvent(ev)}
                        className="p-1.5 rounded-lg text-gray-500 hover:text-gray-900 dark:text-charcoal-300 dark:hover:text-charcoal-100 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
                        title="Inspect Event"
                      >
                        <Eye className="w-4 h-4" />
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Inspect Modal */}
      {selectedEvent && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-md bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-5">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Event Inspection
              </h3>
              <button
                onClick={() => setSelectedEvent(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="space-y-4 text-xs">
              <div className="p-3.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                <span className="text-gray-400 font-medium">Event Title</span>
                <p className="text-base font-bold text-gray-900 dark:text-charcoal-100 mt-0.5">
                  {selectedEvent.title}
                </p>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Organizer</span>
                  <p className="font-semibold text-gray-900 dark:text-charcoal-100 mt-1">
                    {selectedEvent.organizer_name}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Schema</span>
                  <p className="font-mono font-bold text-brand-600 dark:text-brand-400 mt-1">
                    {selectedEvent.schema_name}
                  </p>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700 text-center">
                  <span className="text-gray-400">Total Guests</span>
                  <p className="text-xl font-bold font-mono text-gray-900 dark:text-charcoal-100 mt-1">
                    {selectedEvent.total_guests}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700 text-center">
                  <span className="text-gray-400">RSVP Confirmed</span>
                  <p className="text-xl font-bold font-mono text-blue-600 dark:text-blue-400 mt-1">
                    {selectedEvent.confirmed_guests}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700 text-center">
                  <span className="text-gray-400">Check-ins</span>
                  <p className="text-xl font-bold font-mono text-emerald-600 dark:text-emerald-400 mt-1">
                    {selectedEvent.checkins_count}
                  </p>
                </div>
              </div>
            </div>

            <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex justify-end">
              <button
                type="button"
                onClick={() => setSelectedEvent(null)}
                className="px-4 py-2 rounded-xl bg-gray-900 dark:bg-charcoal-700 text-white text-xs font-semibold hover:bg-black transition-colors"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

